using Test
using Random
using GameTCPopulationRD
using GameTCPopulationRD: DirichletSource

if !isdefined(Main, :TEST_GAME)
    invokelatest(Main.include, joinpath(@__DIR__, "common.jl"))
end

function _random_game(rng::AbstractRNG, n_A::Int, n_B::Int)
    labels_A = ["A$i" for i in 1:n_A]
    labels_B = ["B$i" for i in 1:n_B]
    return TwoPopulationGame(
        labels_A, labels_B,
        rand(rng, n_A, n_A) .* 5,
        rand(rng, n_A, n_B) .* 5,
        rand(rng, n_B, n_B) .* 5,
        rand(rng, n_B, n_A) .* 5,
    )
end

function _frequencies_at_initialization(cfg, init_index::Int)
    bucket = Any[]
    run_simulation(
        cfg; step_callback = (i, t, frequencies_A, frequencies_B) -> begin
            if i == init_index && t == 0
                push!(bucket, (copy(frequencies_A), copy(frequencies_B)))
            end
        end
    )
    return only(bucket)
end

@testset "polymorphism_threshold boundary" begin
    # Single-strategy populations: final frequency is always 1.0.
    game = TwoPopulationGame(["A"], ["B"], [1.0;;], [1.0;;], [1.0;;], [1.0;;])
    at_threshold = run_simulation(
        sim_cfg(
            game = game, num_initializations = 1, num_time_steps = 0, random_seed = 1,
            polymorphism_threshold = 1.0,
        )
    )
    below_threshold = run_simulation(
        sim_cfg(
            game = game, num_initializations = 1, num_time_steps = 0, random_seed = 1,
            polymorphism_threshold = 0.99,
        )
    )
    @test at_threshold.outcomes == Dict{Outcome, Int}(((), ()) => 1)
    @test below_threshold.outcomes == Dict{Outcome, Int}(((1,), (1,)) => 1)
end

@testset "zero expected payoff freezes frequencies at zero" begin
    game = TwoPopulationGame(
        ["A", "B"], ["X"],
        zeros(2, 2), zeros(2, 1), zeros(1, 1), zeros(1, 2),
    )
    result = run_simulation(
        sim_cfg(
            game = game, num_initializations = 2, num_time_steps = 5, random_seed = 3,
        )
    )
    @test result.outcomes == Dict{Outcome, Int}(((), ()) => 2)
end

@testset "run_simulation small" begin
    sim = sim_cfg(
        num_initializations = 8, num_time_steps = 30,
        populationA_ratio = 0.5, random_seed = 42
    )
    res = run_simulation(sim)
    @test res isa SimulationResult
    @test length(res.strategies_A) == 3
    @test length(res.strategies_B) == 3
    @test res.strategies_A == [1, 2, 3]
    @test res.strategies_B == [1, 2, 3]
    @test sum(values(res.outcomes)) == 8
    for (idxA, idxB) in keys(res.outcomes)
        @test issorted(idxA) && issorted(idxB)
        @test all(i -> 1 <= i <= length(res.strategies_A), idxA)
        @test all(i -> 1 <= i <= length(res.strategies_B), idxB)
    end
end

@testset "run_simulation reproducible with a fixed seed" begin
    cfg = sim_cfg(num_initializations = 6, num_time_steps = 25, random_seed = 12345)
    a = run_simulation(cfg)
    b = run_simulation(cfg)
    @test a.outcomes == b.outcomes
end

@testset "run_simulation assortment zero matches default" begin
    cfg_kwargs = (
        game = INGROUP_OUTGROUP_GAME,
        num_initializations = 6,
        num_time_steps = 25,
        populationA_ratio = 0.01,
        random_seed = 12_345,
    )
    default = run_simulation(sim_cfg(; cfg_kwargs...))
    explicit = run_simulation(sim_cfg(; cfg_kwargs..., assortment = 0.0))
    @test default.outcomes == explicit.outcomes
    @test default.config.assortment == 0.0
    @test explicit.config.assortment == 0.0
end

@testset "each initialization has a deterministic seed independent of num_initializations" begin
    base_seed = 999
    captured = _frequencies_at_initialization(
        sim_cfg(num_initializations = 5, num_time_steps = 0, random_seed = base_seed), 2
    )
    replayed = _frequencies_at_initialization(
        sim_cfg(num_initializations = 100, num_time_steps = 0, random_seed = base_seed), 2
    )
    @test captured == replayed
end

@testset "run_simulation keeps below-threshold outcomes unclassified" begin
    cfg = sim_cfg(
        num_initializations = 3,
        num_time_steps = 5,
        random_seed = 5,
        polymorphism_threshold = 1.0,
    )
    result = run_simulation(cfg)
    @test result.outcomes == Dict{Outcome, Int}(((), ()) => 3)
end

@testset "run_simulation records effective seed when random_seed is nothing" begin
    cfg = sim_cfg(num_initializations = 4, num_time_steps = 10, random_seed = nothing)
    result = run_simulation(cfg)
    @test result.config.initial_state.random_seed isa Int
    replay = run_simulation(
        sim_cfg(
            num_initializations = cfg.initial_state.num_initializations,
            num_time_steps = cfg.num_time_steps,
            random_seed = result.config.initial_state.random_seed,
        )
    )
    @test replay.outcomes == result.outcomes
end

@testset "run_simulation game variants" begin
    for (game, nA, nB) in (
            (OUTGROUP_ONLY_GAME, 3, 3),
            (SINGLE_POP_GAME, 3, 1),
            (INGROUP_OUTGROUP_GAME, 3, 3),
        )
        result = run_simulation(
            sim_cfg(
                game = game,
                num_initializations = 6,
                num_time_steps = 20,
                random_seed = 7,
            )
        )
        @test length(result.strategies_A) == nA
        @test length(result.strategies_B) == nB
        @test sum(values(result.outcomes)) == 6
    end
end

@testset "run_simulation populationA_ratio changes outcomes" begin
    cfg_kwargs = (
        game = INGROUP_OUTGROUP_GAME,
        num_initializations = 8,
        num_time_steps = 25,
        random_seed = 99,
    )
    only_outgroup = run_simulation(sim_cfg(; cfg_kwargs..., populationA_ratio = 0.0))
    only_ingroup = run_simulation(sim_cfg(; cfg_kwargs..., populationA_ratio = 1.0))
    @test only_outgroup.outcomes != only_ingroup.outcomes
end

@testset "run_simulation progress_callback" begin
    calls = Ref(0)
    run_simulation(
        sim_cfg(num_initializations = 5, num_time_steps = 10, random_seed = 1);
        progress_callback = (_, _) -> (calls[] += 1),
    )
    @test calls[] == 5
end

@testset "run_simulation edge cases" begin
    @test_throws UndefKeywordError SimulationConfig(
        num_time_steps = 1,
        populationA_ratio = 0.5,
        polymorphism_threshold = 0.05,
        game = TEST_GAME,
    )
    @test_throws UndefKeywordError SimulationConfig(
        num_time_steps = 1,
        populationA_ratio = 0.5,
        polymorphism_threshold = 0.05,
        initial_state = DirichletSource(TEST_GAME; num_initializations = 1, random_seed = 1),
    )

    empty_inits = run_simulation(sim_cfg(num_initializations = 0, random_seed = 1))
    @test empty_inits.outcomes == Dict{Outcome, Int}()
    @test sum(values(empty_inits.outcomes)) == 0

    cfg = sim_cfg(num_initializations = 5, num_time_steps = 0, random_seed = 77)
    no_steps_a = run_simulation(cfg)
    no_steps_b = run_simulation(cfg)
    @test no_steps_a.outcomes == no_steps_b.outcomes
    @test sum(values(no_steps_a.outcomes)) == 5
end

@testset "run_simulation properties" begin
    rng = Random.Xoshiro(0x00C0FFEE)

    for _ in 1:50
        seed = rand(rng, 1:10_000)
        cfg = sim_cfg(num_initializations = 4, num_time_steps = 8, random_seed = seed)
        @test run_simulation(cfg).outcomes == run_simulation(cfg).outcomes
    end

    for _ in 1:50
        n = rand(rng, 2:4)
        num_inits = rand(rng, 1:5)
        num_steps = rand(rng, 0:10)
        seed = rand(rng, 1:10_000)
        pop_ratio = rand(rng, 0:1_000) / 1_000
        game = _random_game(Random.Xoshiro(seed), n, n)
        cfg = sim_cfg(
            game = game,
            num_initializations = num_inits,
            num_time_steps = num_steps,
            populationA_ratio = pop_ratio,
            random_seed = seed + 1,
        )
        result = run_simulation(cfg)
        @test sum(values(result.outcomes)) == num_inits
        @test length(result.strategies_A) == n
        @test length(result.strategies_B) == n
        for (idxA, idxB) in keys(result.outcomes)
            @test issorted(idxA) && issorted(idxB)
            @test all(i -> 1 <= i <= n, idxA)
            @test all(i -> 1 <= i <= n, idxB)
        end
    end

    for _ in 1:50
        n = rand(rng, 2:4)
        num_steps = rand(rng, 1:8)
        seed = rand(rng, 1:10_000)
        game = _random_game(Random.Xoshiro(seed), n, n)
        valid = Ref(true)
        run_simulation(
            sim_cfg(
                game = game,
                num_initializations = 2,
                num_time_steps = num_steps,
                random_seed = seed + 1,
            ); step_callback = (_, _, fa, fb) -> begin
                valid[] &= frequencies_on_simplex(fa) && frequencies_on_simplex(fb)
            end
        )
        @test valid[]
    end
end

@testset "run_simulation 9x9 demo-shaped game" begin
    result = run_simulation(
        sim_cfg(
            game = TILED_9X9_GAME,
            num_initializations = 6,
            num_time_steps = 15,
            populationA_ratio = 0.3,
            random_seed = 11,
        )
    )
    @test length(result.strategies_A) == 9
    @test length(result.strategies_B) == 9
    @test sum(values(result.outcomes)) == 6
end
