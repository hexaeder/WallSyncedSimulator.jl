using WallSyncedSimulator
using WallSyncedSimulator: WallSyncedAction, WallSyncCallback
using Test
using GLMakie
using OrdinaryDiffEqRosenbrock

@testset "WallSyncedSimulator.jl" begin
    # Write your tests here.
    now()
    time()
    nanoseconds()
    typeof(time_ns())

    function test_wsa()
        wsa = WallSyncedAction(0.01;skiplate=true) do
            println("Hello")
        end
        @time for i in 1:500
            wsa()
        end
    end
end

function pt1(du, u, p, _)
    in, T = p
    du[1] = (in - u[1])/T
    nothing
end

let
    tick = 0.05
    u0 = [0.0]
    p = Float64[1, 1]

    fig = Figure()
    ax = Axis(fig[1,1])
    ylims!(ax, -1, 1)
    sl = Slider(fig[1,2], range=-1:0.01:1, horizontal=false)
    ts = -10:tick:0
    hlines!(ax, sl.value; color=:black, linestyle=:dash)
    u_obs = Observable([first(u0) for _ in ts])
    lines!(ax, ts, u_obs)

    stopflag = Observable(false)
    btn = Button(fig[2, 1:2]; label="stop")
    on(btn.clicks) do n
        stopflag[] = true
    end

    synccb = WallSyncCallback(tick) do integrator
        if stopflag[]
            terminate!(integrator)
            return
        end

        _newin = sl.value[]
        if _newin != integrator.p[1]
            integrator.p[1] = _newin
            auto_dt_reset!(integrator)
        end

        _u = integrator.u[1]
        popfirst!(u_obs[])
        push!(u_obs[], _u)
        notify(u_obs)
    end
    prob = ODEProblem(pt1, u0, (0, Inf), p; callback=synccb)
    display(fig)

    sol = solve(prob, Rodas5P());
    GLMakie.closeall()
end
