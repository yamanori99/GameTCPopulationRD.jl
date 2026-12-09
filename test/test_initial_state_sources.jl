using Test
using Random
using GameTCPopulationRD

if !isdefined(Main, :TEST_GAME)
    invokelatest(Main.include, joinpath(@__DIR__, "common.jl"))
end

@testset "DirichletSource" begin
    source = DirichletSource(TEST_GAME; num_initializations = 10, random_seed = 42)
    @test source isa DirichletSource <: InitialStateSource
    @test source.alpha == 1.0
    @test source.num_initializations == 10
    @test source.random_seed == 42

    fa, fb = initial_state(source, 1)
    @test length(fa) == 3 && length(fb) == 3
    @test all(>=(0), fa) && all(>=(0), fb)
    @test isapprox(sum(fa), 1.0) && isapprox(sum(fb), 1.0)
    @test initial_state(source, 1) == (fa, fb)
    @test initial_state(source, 2) != (fa, fb)

    recorded = record_initial_state(DirichletSource(TEST_GAME; num_initializations = 3))
    @test recorded.random_seed isa Int

    unrecorded = DirichletSource(TEST_GAME; num_initializations = 1)
    @test_throws ArgumentError initial_state(unrecorded, 1)

    rng = Random.Xoshiro(0xD172C41E)
    for _ in 1:50
        n = rand(rng, 2:5)
        seed = rand(rng, 1:10_000)
        alpha = rand(rng, 1:200) / 100
        labels = string.(1:n)
        game = TwoPopulationGame(
            labels, labels,
            ones(n, n), ones(n, n), ones(n, n), ones(n, n),
        )
        source = DirichletSource(game; num_initializations = 5, random_seed = seed, alpha = alpha)
        for i in 1:5
            fa, fb = initial_state(source, i)
            @test frequencies_on_simplex(fa) && frequencies_on_simplex(fb)
            @test length(fa) == n && length(fb) == n
        end
    end

end

@testset "ExponentialSource" begin
    source = ExponentialSource(TEST_GAME; num_initializations = 10, random_seed = 42)
    @test source isa ExponentialSource <: InitialStateSource
    @test source.n_A == 3 && source.n_B == 3
    @test source.num_initializations == 10
    @test source.random_seed == 42

    fa, fb = initial_state(source, 1)
    @test length(fa) == 3 && length(fb) == 3
    @test all(>=(0), fa) && all(>=(0), fb)
    @test isapprox(sum(fa), 1.0) && isapprox(sum(fb), 1.0)
    @test initial_state(source, 1) == (fa, fb)
    @test initial_state(source, 2) != (fa, fb)

    recorded = record_initial_state(ExponentialSource(TEST_GAME; num_initializations = 3))
    @test recorded.random_seed isa Int

    unrecorded = ExponentialSource(TEST_GAME; num_initializations = 1)
    @test_throws ArgumentError initial_state(unrecorded, 1)

    rng = Random.Xoshiro(0xE2E0E471)
    for _ in 1:50
        n = rand(rng, 2:5)
        seed = rand(rng, 1:10_000)
        labels = string.(1:n)
        game = TwoPopulationGame(
            labels, labels,
            ones(n, n), ones(n, n), ones(n, n), ones(n, n),
        )
        source = ExponentialSource(game; num_initializations = 5, random_seed = seed)
        for i in 1:5
            fa, fb = initial_state(source, i)
            @test frequencies_on_simplex(fa) && frequencies_on_simplex(fb)
            @test length(fa) == n && length(fb) == n
        end
    end
end

@testset "SimplexLatticeSweep" begin
    @test_throws ArgumentError SimplexLatticeSweep(TEST_GAME, 0)

    sweep = SimplexLatticeSweep(TEST_GAME, 1)
    @test sweep isa SimplexLatticeSource <: InitialStateSource
    @test sweep.mode == :sweep
    @test sweep.num_initializations == 9
    @test sweep.random_seed === nothing
    @test sweep.k == 1
    @test sweep.lattice_A == [[0.0, 0.0, 1.0], [0.0, 1.0, 0.0], [1.0, 0.0, 0.0]]
    @test sweep.lattice_B == sweep.lattice_A

    for i in 1:sweep.num_initializations
        row, col = divrem(i - 1, length(sweep.lattice_B))
        fa, fb = initial_state(sweep, i)
        @test fa == sweep.lattice_A[row + 1] && fb == sweep.lattice_B[col + 1]
    end

    @test initial_state(sweep, 1)[1] == [0.0, 0.0, 1.0]
    @test record_initial_state(sweep) === sweep

    for n in 2:4, k in 1:2
        labels = string.(1:n)
        game = TwoPopulationGame(
            labels, labels,
            ones(n, n), ones(n, n), ones(n, n), ones(n, n),
        )
        sweep = SimplexLatticeSweep(game, k)
        for i in 1:sweep.num_initializations
            fa, fb = initial_state(sweep, i)
            @test frequencies_on_simplex(fa) && frequencies_on_simplex(fb)
        end
    end
end

@testset "SimplexLatticeSample" begin
    @test_throws ArgumentError SimplexLatticeSample(TEST_GAME, 0; num_initializations = 1)

    sample = SimplexLatticeSample(TEST_GAME, 2; num_initializations = 50, random_seed = 99)
    @test sample isa SimplexLatticeSource <: InitialStateSource
    @test sample.mode == :sample
    @test sample.k == 2
    @test sample.num_initializations == 50
    sweep = SimplexLatticeSweep(TEST_GAME, 2)
    lattice_set_A = Set(sweep.lattice_A)
    lattice_set_B = Set(sweep.lattice_B)
    on_lattice(f, k) = all(x -> isapprox(x * k, round(x * k); atol = 1.0e-10), f)

    for i in 1:50
        fa, fb = initial_state(sample, i)
        @test fa in lattice_set_A && fb in lattice_set_B
        @test on_lattice(fa, sample.k) && on_lattice(fb, sample.k)
        @test frequencies_on_simplex(fa) && frequencies_on_simplex(fb)
    end
    @test initial_state(sample, 1) == initial_state(sample, 1)
    @test initial_state(sample, 1) != initial_state(sample, 2)

    recorded = record_initial_state(
        SimplexLatticeSample(TEST_GAME, 1; num_initializations = 3),
    )
    @test recorded.random_seed isa Int

    unrecorded = SimplexLatticeSample(TEST_GAME, 1; num_initializations = 1)
    @test_throws ArgumentError initial_state(unrecorded, 1)

    @test simplex_lattice_size(9, 140) == binomial(148, 8)
    @test @allocated(SimplexLatticeSample(TEST_GAME, 140; num_initializations = 10_000)) < 1_000

    # Sequential allocation is biased; stars-and-bars must match sweep frequencies.
    let n = 3, k = 4, trials = 600_000
        sweep = SimplexLatticeSweep(TEST_GAME, k)
        hist = Dict{Tuple{Vararg{Int}}, Int}()
        rng = Random.MersenneTwister(0x5A4D504C)
        for _ in 1:trials
            f = GameTCPopulationRD.random_simplex_lattice_point(n, k, rng)
            key = Tuple(round.(Int, f .* k))
            hist[key] = get(hist, key, 0) + 1
        end
        expected = trials / length(sweep.lattice_A)
        for pt in sweep.lattice_A
            key = Tuple(round.(Int, pt .* k))
            @test isapprox(hist[key], expected; rtol = 0.02)
        end
    end
end

@testset "RejectionSource" begin
    always_true(_fa, _fb) = true
    inner = DirichletSource(TEST_GAME; num_initializations = 10, random_seed = 42)
    source = RejectionSource(inner; predicate = always_true, max_tries = 1000)
    @test source isa RejectionSource <: InitialStateSource
    @test source.max_tries == 1000
    @test source.num_initializations == 10  # delegated to inner
    @test source.random_seed == 42          # delegated to inner

    @test_throws ArgumentError RejectionSource(inner; predicate = always_true, max_tries = 0)
    @test_throws UndefKeywordError RejectionSource(inner; predicate = always_true)

    # Rejection advances the inner index by num_initializations per attempt.
    offset_inner = DirichletSource(TEST_GAME; num_initializations = 2, random_seed = 7)
    target = initial_state(offset_inner, 4)  # init 2, attempt 1 -> inner(2 + 2)
    matches_target(fa, fb) = (fa, fb) == target
    offset_source = RejectionSource(
        offset_inner;
        predicate = matches_target,
        max_tries = 5,
    )
    @test initial_state(offset_source, 2) == target

    # Predicate that is always satisfied reproduces the inner draws exactly.
    for i in 1:10
        @test initial_state(source, i) == initial_state(inner, i)
    end

    recorded = record_initial_state(
        RejectionSource(
            DirichletSource(TEST_GAME; num_initializations = 3);
            predicate = always_true,
            max_tries = 1000,
        ),
    )
    @test recorded.random_seed isa Int

    # A satisfiable predicate on strategy 1 (of 3): draws are exact conditional
    # samples of the wrapped Dirichlet, so every accepted draw must satisfy it.
    below_half(fa, fb) = fa[1] < 0.5 && fb[1] < 0.5
    constrained = RejectionSource(
        DirichletSource(TEST_GAME; num_initializations = 2_000, random_seed = 7);
        predicate = below_half,
        max_tries = 1000,
    )
    for i in 1:2_000
        fa, fb = initial_state(constrained, i)
        @test fa[1] < 0.5 && fb[1] < 0.5
        @test frequencies_on_simplex(fa) && frequencies_on_simplex(fb)
    end

    max_bounds = [0.5, 1.0, 1.0]
    below_bounds(fa, fb) = all(fa .< max_bounds) && all(fb .< max_bounds)
    bounded = RejectionSource(
        DirichletSource(TEST_GAME; num_initializations = 500, random_seed = 11);
        predicate = below_bounds,
        max_tries = 1000,
    )
    for i in 1:500
        fa, fb = initial_state(bounded, i)
        @test all(fa .< max_bounds) && all(fb .< max_bounds)
    end

    min_bounds = [0.5, 0.0, 0.0]
    above_bounds(fa, fb) = all(fa .> min_bounds) && all(fb .> min_bounds)
    floored = RejectionSource(
        DirichletSource(TEST_GAME; num_initializations = 500, random_seed = 13);
        predicate = above_bounds,
        max_tries = 1000,
    )
    for i in 1:500
        fa, fb = initial_state(floored, i)
        @test all(fa .> min_bounds) && all(fb .> min_bounds)
    end

    # An impossible predicate must fail loudly rather than loop forever.
    never(_fa, _fb) = false
    impossible = RejectionSource(
        DirichletSource(TEST_GAME; num_initializations = 1, random_seed = 1);
        predicate = never, max_tries = 5,
    )
    @test_throws ErrorException initial_state(impossible, 1)
end

@testset "with_constraint" begin
    always_true(_fa, _fb) = true
    inner = DirichletSource(TEST_GAME; num_initializations = 10, random_seed = 42)
    source = with_constraint(inner, always_true, 1000)
    @test source isa RejectionSource <: InitialStateSource
    @test initial_state(source, 1) == initial_state(inner, 1)

    below_half(fa, fb) = fa[1] < 0.5 && fb[1] < 0.5
    constrained = with_constraint(
        DirichletSource(TEST_GAME; num_initializations = 200, random_seed = 7),
        below_half,
        1000,
    )
    for i in 1:200
        fa, fb = initial_state(constrained, i)
        @test fa[1] < 0.5 && fb[1] < 0.5
    end

    do_source = with_constraint(inner; max_tries = 1000) do _fa, _fb
        true
    end
    @test do_source isa RejectionSource
end

@testset "initial states do not overlap across (seed, index) pairs" begin
    # With the old `Xoshiro(seed + i)`, (s, i + 1) and (s + 1, i) shared a
    # stream, so neighbouring conditions/seeds reused initial states.
    for make in (
            s -> DirichletSource(TEST_GAME; num_initializations = 20, random_seed = s),
            s -> ExponentialSource(TEST_GAME; num_initializations = 20, random_seed = s),
        )
        states = [initial_state(make(s), i) for s in 1:20 for i in 1:20]
        @test allunique(states)
        @test initial_state(make(1), 2) != initial_state(make(2), 1)
    end
end

@testset "initial state source validation" begin
    @test_throws ArgumentError DirichletSource(TEST_GAME; num_initializations = -1)
    @test_throws ArgumentError ExponentialSource(TEST_GAME; num_initializations = -1)
    @test_throws ArgumentError SimplexLatticeSample(TEST_GAME, 1; num_initializations = -1)

    inner = DirichletSource(TEST_GAME; num_initializations = 1, random_seed = 42)
    @test_throws MethodError with_constraint(inner, (_fa, _fb) -> true)
    @test_throws UndefKeywordError with_constraint(inner; predicate = (_fa, _fb) -> true)
end
