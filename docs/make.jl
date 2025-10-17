using WallSyncedSimulator
using Documenter

DocMeta.setdocmeta!(WallSyncedSimulator, :DocTestSetup, :(using WallSyncedSimulator); recursive=true)

makedocs(;
    modules=[WallSyncedSimulator],
    authors="Hans Würfel <git@wuerfel.io> and contributors",
    sitename="WallSyncedSimulator.jl",
    format=Documenter.HTML(;
        canonical="https://hexaeder.github.io/WallSyncedSimulator.jl",
        edit_link="main",
        assets=String[],
    ),
    pages=[
        "Home" => "index.md",
    ],
)

deploydocs(;
    repo="github.com/hexaeder/WallSyncedSimulator.jl",
    devbranch="main",
)
