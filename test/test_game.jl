using Test
using GameTCPopulationRD

if !isdefined(Main, :TEST_GAME)
    invokelatest(Main.include, joinpath(@__DIR__, "common.jl"))
end

@testset "TwoPopulationGame" begin
    game = TEST_GAME
    @test game.strategy_labels_A == ["L", "M", "H"]
    @test game.strategy_labels_B == ["L", "M", "H"]
    @test size(game.payoff_AA) == (3, 3)
    @test game.payoff_AA == game.payoff_AB == game.payoff_BB == game.payoff_BA

    @test_throws ArgumentError TwoPopulationGame(
        ["X"], ["Y"],
        [-1.0;;], [0.0;;], [0.0;;], [0.0;;],
    )
    @test_throws ArgumentError TwoPopulationGame(
        ["X", "Y"], ["Z"],
        [1.0;;], [0.0;;], [0.0;;], [0.0;;],
    )

    buf = IOBuffer()
    show(buf, game)
    @test String(take!(buf)) == "TwoPopulationGame(3 × 3 strategies)"
end
