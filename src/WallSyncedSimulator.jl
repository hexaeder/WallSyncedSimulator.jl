module WallSyncedSimulator

using DiffEqCallbacks

"""
    WallSyncedAction(action, tick_s; skiplate=false)

Execute an action synchronously with wall-clock time at regular intervals.

There might be lots of jiter, since the user action starts after
an unknonwn process time (for example the integration of the next time step).
Doing it like this, we have the best chance of ensuren the user action is
run *within* every tick, but we do not control where.

Another appraoch whould be to put the delay between the unknonwn process and
the action, implementing some PID to estimate the duration of the user action.
However not sure if that even makes sense.
```
    tick                          tick
    ╻                             ╻
    ┃╶───────╴                    ┃
    ┃        ╺═════╸              ┃
    ┃╷       ╷     ╶ ─ ─ ─ ─ ─ ─ ╴┃
    ╹│       │     ╷              ╹
     │       │     ╵ start delay
     │       ╵ start action
     ╵ unknown process
```
"""
struct WallSyncedAction{A}
    action::A
    tick::UInt64
    nexttick::Ref{UInt64}
    misscount::Ref{Int}
    skiplate::Bool
    function WallSyncedAction(action, tick_s; skiplate=false)
        new{typeof(action)}(action, tick_s*1e9, Ref{UInt64}(0), Ref{Int}(0), skiplate)
    end
end
reset!(wsa::WallSyncedAction) = (wsa.nexttick[] = 0; wsa.misscount[] = 0)
function (wsa::WallSyncedAction)(args...; kwargs...)
    starttime = time_ns()
    target = wsa.nexttick[]
    if target != 0 && starttime > target + 100*wsa.tick
        @warn "WallSyncedAction is too far behind wall-clock time, resetting timer."
        target = 0
    end
    # execut user action
    if !wsa.skiplate || target==0 || starttime < target
        wsa.action(args...; kwargs...)
    else
        println("Skip late action")
    end

    if target == 0
        target = starttime + wsa.tick
    end

    time = time_ns()

    if time < target
        wsa.misscount[] = 0
        sleep((target - time) / 1e9)
    else # don't warn on first call
        misscount = wsa.misscount[] + 1
        # warn at max every second
        if misscount % ceil(Int, 1e9/wsa.tick) == 0
            @warn "WallSyncedAction is lagging behind wall-clock for $misscount iterations: Δt = $(time - target) ns"
        end

        wsa.misscount[] = misscount
    end

    wsa.nexttick[] = target + wsa.tick
    nothing
end


function WallSyncCallback(affect, tick_s)
    wsa = WallSyncedAction(affect, tick_s)
    affect = (integrator) -> begin
        wsa(integrator)
    end
    init = (c, u, t, integrator) -> begin
        reset!(wsa)
    end
    cb = PeriodicCallback(affect, tick_s;
        initial_affect=true,
        final_affect=true,
        initialize=init)
end

end
