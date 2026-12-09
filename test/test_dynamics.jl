using Test
using GameTCPopulationRD

if !isdefined(Main, :TEST_GAME)
    invokelatest(Main.include, joinpath(@__DIR__, "common.jl"))
end

function _replicator_step_state(
        game::TwoPopulationGame,
        frequencies_A::AbstractVector{<:Real},
        frequencies_B::AbstractVector{<:Real};
        populationA_ratio::Real = 0.5,
        assortment::Real = 0.0
    )
    expected_payoff_A = zeros(length(frequencies_A))
    expected_payoff_B = zeros(length(frequencies_B))
    populationB_ratio = 1.0 - populationA_ratio
    replicator_step!(
        frequencies_A, frequencies_B, expected_payoff_A, expected_payoff_B,
        game.payoff_AA, game.payoff_AB, game.payoff_BB, game.payoff_BA,
        populationA_ratio, populationB_ratio;
        assortment = assortment,
    )
    return frequencies_A, frequencies_B, expected_payoff_A, expected_payoff_B
end

@testset "replicator step expected payoffs" begin
    game = TwoPopulationGame(
        ["A1", "A2"], ["B1", "B2"],
        [2.0 0.0; 0.0 1.0],
        [1.0 0.0; 0.0 1.0],
        [2.0 0.0; 0.0 1.0],
        [1.0 0.0; 0.0 1.0],
    )
    frequencies_A = [0.75, 0.25]
    frequencies_B = [0.5, 0.5]
    _, _, expected_payoff_A, expected_payoff_B = _replicator_step_state(
        game, frequencies_A, frequencies_B,
    )
    @test expected_payoff_A ≈ [1.0, 0.375]
    @test expected_payoff_B ≈ [0.875, 0.375]
    @test frequencies_A ≈ [0.75 * 1.0, 0.25 * 0.375] ./ 0.84375
    @test frequencies_B ≈ [0.5, 0.5] .* [0.875, 0.375] ./ 0.625
end

@testset "replicator step uniform expected payoff preserves frequencies" begin
    game = TwoPopulationGame(
        ["A"], ["B"],
        [2.0;;],
        [2.0;;],
        [2.0;;],
        [2.0;;],
    )
    frequencies_A = [1.0]
    frequencies_B = [1.0]
    _, _, expected_payoff_A, expected_payoff_B = _replicator_step_state(
        game, frequencies_A, frequencies_B,
    )
    @test expected_payoff_A ≈ [2.0]
    @test expected_payoff_B ≈ [2.0]
    @test frequencies_A ≈ [1.0]
    @test frequencies_B ≈ [1.0]
end

@testset "replicator step zero payoff freezes frequencies at zero" begin
    game = TwoPopulationGame(
        ["A", "B"], ["X"],
        zeros(2, 2), zeros(2, 1), zeros(1, 1), zeros(1, 2),
    )
    frequencies_A = [0.3, 0.7]
    frequencies_B = [1.0]
    _, _, expected_payoff_A, expected_payoff_B = _replicator_step_state(
        game, frequencies_A, frequencies_B,
    )
    @test expected_payoff_A == [0.0, 0.0]
    @test expected_payoff_B == [0.0]
    @test frequencies_A == [0.0, 0.0]
    @test frequencies_B == [0.0]
end

@testset "replicator step negative or NaN total throws DomainError" begin
    # replicator_step! takes raw matrices, so it can see inputs that
    # TwoPopulationGame would reject. Negative payoffs give a negative total.
    function step!(fa, fb, AA, AB, BB, BA)
        return replicator_step!(
            fa, fb, zeros(length(fa)), zeros(length(fb)),
            AA, AB, BB, BA, 0.5, 0.5,
        )
    end
    one = [1.0;;]
    @test_throws DomainError step!([1.0], [1.0], -one, -one, one, one)
    # Population A is fine; B alone is negative.
    @test_throws DomainError step!([1.0], [1.0], one, one, -one, -one)
    # NaN frequencies give a NaN total.
    @test_throws DomainError step!([NaN], [1.0], one, one, one, one)

    # Exactly zero is still allowed and freezes at zero (see the test above).
    fa, fb = [1.0], [1.0]
    step!(fa, fb, zeros(1, 1), zeros(1, 1), one, one)
    @test fa == [0.0]
    @test fb == [1.0]
end

@testset "replicator step population ratio changes update" begin
    game = TwoPopulationGame(
        ["A1", "A2"], ["B1", "B2"],
        [2.0 0.0; 0.0 1.0],
        [0.0 1.0; 1.0 0.0],
        [2.0 0.0; 0.0 1.0],
        [0.0 1.0; 1.0 0.0],
    )
    base_A = [0.6, 0.4]
    base_B = [0.4, 0.6]
    minority = _replicator_step_state(
        game, copy(base_A), copy(base_B); populationA_ratio = 0.2,
    )[1:2]
    majority = _replicator_step_state(
        game, copy(base_A), copy(base_B); populationA_ratio = 0.8,
    )[1:2]
    @test minority[1] != majority[1]
    @test frequencies_on_simplex(minority[1]) && frequencies_on_simplex(minority[2])
    @test frequencies_on_simplex(majority[1]) && frequencies_on_simplex(majority[2])
end

@testset "replicator step keeps frequencies on simplex" begin
    game = TEST_GAME
    frequencies_A = [0.2, 0.3, 0.5]
    frequencies_B = [0.1, 0.4, 0.5]
    for populationA_ratio in (0.0, 0.25, 0.5, 0.75, 1.0)
        next_A, next_B = _replicator_step_state(
            game, copy(frequencies_A), copy(frequencies_B);
            populationA_ratio = populationA_ratio,
        )[1:2]
        @test frequencies_on_simplex(next_A)
        @test frequencies_on_simplex(next_B)
    end
end

@testset "replicator step assortment zero matches omitted keyword" begin
    game = TEST_GAME
    base_A = [0.75, 0.25, 0.0]
    base_B = [0.1, 0.4, 0.5]
    populationA_ratio = 0.25
    populationB_ratio = 1.0 - populationA_ratio

    explicit_A = copy(base_A)
    explicit_B = copy(base_B)
    expected_payoff_A = zeros(3)
    expected_payoff_B = zeros(3)
    replicator_step!(
        explicit_A, explicit_B, expected_payoff_A, expected_payoff_B,
        game.payoff_AA, game.payoff_AB, game.payoff_BB, game.payoff_BA,
        populationA_ratio, populationB_ratio;
        assortment = 0.0,
    )

    omitted_A = copy(base_A)
    omitted_B = copy(base_B)
    expected_payoff_A_omitted = zeros(3)
    expected_payoff_B_omitted = zeros(3)
    replicator_step!(
        omitted_A, omitted_B, expected_payoff_A_omitted, expected_payoff_B_omitted,
        game.payoff_AA, game.payoff_AB, game.payoff_BB, game.payoff_BA,
        populationA_ratio, populationB_ratio,
    )

    @test explicit_A ≈ omitted_A
    @test explicit_B ≈ omitted_B
    @test expected_payoff_A ≈ expected_payoff_A_omitted
    @test expected_payoff_B ≈ expected_payoff_B_omitted
end

@testset "replicator step positive assortment changes expected payoffs" begin
    game = TwoPopulationGame(
        ["A1", "A2"], ["B1", "B2"],
        [2.0 0.0; 0.0 1.0],
        [1.0 0.0; 0.0 1.0],
        [2.0 0.0; 0.0 1.0],
        [1.0 0.0; 0.0 1.0],
    )
    frequencies_A = [0.75, 0.25]
    frequencies_B = [0.5, 0.5]
    _, _, expected_random, _ = _replicator_step_state(
        game, copy(frequencies_A), copy(frequencies_B);
        assortment = 0.0,
    )
    _, _, expected_assorted, _ = _replicator_step_state(
        game, copy(frequencies_A), copy(frequencies_B);
        assortment = 0.2,
    )
    @test expected_random ≈ [1.0, 0.375]
    @test expected_assorted ≈ [1.1, 0.35]
    @test expected_assorted != expected_random
end
