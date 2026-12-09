using Test
using GameTCPopulationRD

include("common.jl")

@testset "GameTCPopulationRD" begin
    include("test_initial_state_sources.jl")
    include("test_game.jl")
    include("test_dynamics.jl")
    include("test_simulation.jl")
    include("test_demo.jl")
end
