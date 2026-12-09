using Test
using GameTCPopulationRD
using GameTCPopulationRD: DirichletSource, RejectionSource, SimplexLatticeSample, SimplexLatticeSource,
    SimplexLatticeSweep

if !isdefined(Main, :_parse_demo_case)
    invokelatest(Main.include, joinpath(@__DIR__, "..", "demo.jl"))
end

const _DEMO_CLI_CASES = [
    (String[], :ingroup_outgroup_dirichlet),
    (["single_population", "dirichlet"], :single_population_dirichlet),
    (["single_population", "lattice"], :single_population_lattice),
    (["single_population", "lattice_sample"], :single_population_lattice_sample),
    (["outgroup_only", "dirichlet"], :outgroup_only_dirichlet),
    (["outgroup_only", "lattice"], :outgroup_only_lattice),
    (["outgroup_only", "lattice_sample"], :outgroup_only_lattice_sample),
    (["ingroup_outgroup", "dirichlet"], :ingroup_outgroup_dirichlet),
    (["ingroup_outgroup", "assortment_dirichlet"], :ingroup_outgroup_assortment_dirichlet),
    (["ingroup_outgroup", "noisy_dirichlet"], :ingroup_outgroup_noisy_dirichlet),
    (["ingroup_outgroup", "noisy_assortment_dirichlet"], :ingroup_outgroup_noisy_assortment_dirichlet),
    (["ingroup_outgroup", "lattice_sample"], :ingroup_outgroup_lattice_sample),
    (["ingroup_outgroup", "dirichlet_l2"], :ingroup_outgroup_dirichlet_l2),
    (["ingroup_outgroup", "dirichlet_constrained"], :ingroup_outgroup_dirichlet_constrained),
    (["ingroup_outgroup", "dirichlet_constrained_lh"], :ingroup_outgroup_dirichlet_constrained_lh),
]

const _DEMO_DIRICHLET_CASES = (
    :single_population_dirichlet,
    :outgroup_only_dirichlet,
    :ingroup_outgroup_dirichlet,
    :ingroup_outgroup_assortment_dirichlet,
    :ingroup_outgroup_noisy_dirichlet,
    :ingroup_outgroup_noisy_assortment_dirichlet,
    :ingroup_outgroup_dirichlet_l2,
    :ingroup_outgroup_dirichlet_constrained,
    :ingroup_outgroup_dirichlet_constrained_lh,
)

const _DEMO_LATTICE_CASES = (
    :single_population_lattice,
    :single_population_lattice_sample,
    :outgroup_only_lattice,
    :outgroup_only_lattice_sample,
    :ingroup_outgroup_lattice_sample,
)

function _test_shrink_source(
        source::RejectionSource{<:DirichletSource}, game::TwoPopulationGame,
        num_initializations::Int, random_seed::Int
    )
    inner = _test_shrink_source(source.inner, game, num_initializations, random_seed)
    return RejectionSource(inner; predicate = source.predicate, max_tries = source.max_tries)
end

function _test_shrink_source(
        source::DirichletSource, game::TwoPopulationGame,
        num_initializations::Int, random_seed::Int
    )
    return DirichletSource(
        game;
        num_initializations = num_initializations,
        random_seed = random_seed,
        alpha = source.alpha,
    )
end

function _test_shrink_source(
        source::SimplexLatticeSource, game::TwoPopulationGame,
        num_initializations::Int, random_seed::Int
    )
    if source.mode == :sweep
        return SimplexLatticeSweep(game, 1)
    end
    return SimplexLatticeSample(
        game, 1;
        num_initializations = num_initializations,
        random_seed = random_seed,
    )
end

function _test_fast_cfg(
        cfg::SimulationConfig;
        num_initializations::Int = 2,
        num_time_steps::Int = 5,
        random_seed::Int = 1
    )::SimulationConfig
    source = cfg.initial_state
    shrunk = if source isa DirichletSource
        _test_shrink_source(source, cfg.game, num_initializations, random_seed)
    elseif source isa RejectionSource{<:DirichletSource}
        _test_shrink_source(source, cfg.game, num_initializations, random_seed)
    elseif source isa SimplexLatticeSource
        _test_shrink_source(source, cfg.game, num_initializations, random_seed)
    else
        error("test shrink unsupported for $(typeof(source))")
    end
    return SimulationConfig(;
        num_time_steps = num_time_steps,
        populationA_ratio = cfg.populationA_ratio,
        polymorphism_threshold = cfg.polymorphism_threshold,
        game = cfg.game,
        initial_state = shrunk,
        assortment = cfg.assortment,
    )
end

@testset "demo CLI" begin
    @test _demo_token("--foo") == "foo"
    @test _demo_token("bar") == "bar"

    for (args, expected) in _DEMO_CLI_CASES
        @test _parse_demo_case(args) == expected
    end
    @test _parse_demo_case(["--", "ingroup_outgroup", "dirichlet"]) ==
        :ingroup_outgroup_dirichlet

    @test_throws ErrorException _parse_demo_case(["bad", "case"])
    @test_throws ErrorException _parse_demo_case(["a", "b", "c"])
    @test_throws ErrorException _parse_demo_case(["ingroup_outgroup", "lattice"])
end

@testset "demo Bruner basin labels" begin
    @test _demo_bruner_basin(String[], ["M/M"]) == :extinction
    @test _demo_bruner_basin(["M/M"], ["M/M"]) == :equal
    @test _demo_bruner_basin(["L/L"], ["H/H"]) == :minority_disadvantage
    @test _demo_bruner_basin(["H/H"], ["L/L"]) == :minority_advantage
    @test _demo_bruner_basin(["L/H", "H/L"], ["M/M"]) == :mixed
    @test _demo_bruner_basin(["M/M"], ["L/M", "M/H"]) == :mixed
    @test _demo_basin_label(:minority_disadvantage) == "Majority High"
    @test _demo_basin_label(:mixed) == "Other"
    @test _demo_basin_label(:extinction) == "Other"
    @test _demo_intergroup_category(:mixed) == :other
    @test _demo_intergroup_category(:extinction) == :other
    @test _demo_surviving_labels(["L", "M"], (1, 2)) == ["L", "M"]
    @test _demo_surviving_labels(["L", "M"], ()) == String[]
end

@testset "demo setup" begin
    for (_, case) in _DEMO_CLI_CASES
        title, cfg = _demo_setup(case)
        @test !isempty(title)
        @test cfg.num_time_steps > 0
        @test 0.0 < cfg.populationA_ratio <= 1.0
        @test cfg.initial_state.num_initializations > 0
        game = cfg.game
        @test length(game.strategy_labels_A) == size(game.payoff_AA, 1)
        @test length(game.strategy_labels_B) == size(game.payoff_BB, 1)
    end

    _, cfg = _demo_setup(:ingroup_outgroup_dirichlet_constrained)
    @test cfg.initial_state isa RejectionSource

    _, cfg = _demo_setup(:outgroup_only_lattice)
    @test all(==(0.0), cfg.game.payoff_AA)
    @test all(==(0.0), cfg.game.payoff_BB)

    _, cfg = _demo_setup(:single_population_dirichlet)
    @test cfg.game.strategy_labels_B == ["_"]
    @test cfg.populationA_ratio == 1.0
end

@testset "demo noisy signals" begin
    _, cfg = _demo_setup(:ingroup_outgroup_noisy_dirichlet)
    game = cfg.game
    @test length(game.strategy_labels_A) == 9
    @test game.payoff_AA == game.payoff_BB
    @test game.payoff_AB == game.payoff_BA
    @test cfg.assortment == 0.0
    _, cfg_clean = _demo_setup(:ingroup_outgroup_dirichlet)
    @test game.payoff_AB != cfg_clean.game.payoff_AB
end

@testset "demo positive assortment" begin
    _, cfg = _demo_setup(:ingroup_outgroup_assortment_dirichlet)
    @test cfg.assortment == 0.2
    @test cfg.populationA_ratio == 0.01
    @test cfg.num_time_steps == 5_000
    _, cfg_clean = _demo_setup(:ingroup_outgroup_dirichlet)
    @test cfg.game.payoff_AA == cfg_clean.game.payoff_AA
    fast = _test_fast_cfg(cfg; num_initializations = 2, num_time_steps = 5, random_seed = 1)
    result = run_simulation(fast)
    @test sum(values(result.outcomes); init = 0) == 2
    @test result.config.assortment == 0.2
end

@testset "demo noisy signals with positive assortment" begin
    _, cfg = _demo_setup(:ingroup_outgroup_noisy_assortment_dirichlet)
    @test cfg.assortment == 0.2
    _, cfg_noisy = _demo_setup(:ingroup_outgroup_noisy_dirichlet)
    @test cfg.game.payoff_AA == cfg_noisy.game.payoff_AA
    fast = _test_fast_cfg(cfg; num_initializations = 2, num_time_steps = 5, random_seed = 1)
    result = run_simulation(fast)
    @test sum(values(result.outcomes); init = 0) == 2
end

@testset "demo dirichlet smoke" begin
    for case in _DEMO_DIRICHLET_CASES
        _, cfg = _demo_setup(case)
        fast = _test_fast_cfg(cfg; num_initializations = 2, num_time_steps = 5, random_seed = 1)
        result = run_simulation(fast)
        @test sum(values(result.outcomes); init = 0) == 2
    end
end

@testset "demo lattice smoke" begin
    for case in _DEMO_LATTICE_CASES
        _, cfg = _demo_setup(case)
        fast = _test_fast_cfg(cfg; num_initializations = 2, num_time_steps = 5, random_seed = 1)
        result = run_simulation(fast)
        n_init = fast.initial_state.num_initializations
        @test sum(values(result.outcomes); init = 0) == n_init
    end
end

@testset "demo constrained initial states" begin
    for case in (:ingroup_outgroup_dirichlet_constrained, :ingroup_outgroup_dirichlet_constrained_lh)
        _, cfg = _demo_setup(case)
        fast = _test_fast_cfg(cfg; num_initializations = 3, num_time_steps = 2, random_seed = 1)
        wrapped = fast.initial_state::RejectionSource{<:DirichletSource}
        source = record_initial_state(wrapped)
        predicate = wrapped.predicate
        for i in 1:3
            fa, fb = initial_state(source, i)
            @test predicate(fa, fb)
        end
    end
end

@testset "demo output smoke" begin
    io = IOBuffer()
    _, cfg = _demo_setup(:ingroup_outgroup_dirichlet)
    fast = _test_fast_cfg(cfg; num_initializations = 2, num_time_steps = 2, random_seed = 1)
    _print_configuration(io, fast, fast.game.strategy_labels_A, fast.game.strategy_labels_B)
    config_text = String(take!(io))
    @test occursin("Configuration", config_text)
    @test occursin("Dirichlet", config_text)

    result = run_simulation(fast)
    payoffs_A = [4.0, 5.0]
    payoffs_B = [3.0, 4.0]
    _print_demo_intergroup_summary(
        io, result, fast.game.strategy_labels_A, fast.game.strategy_labels_B, fast.populationA_ratio;
        payoffs_A = payoffs_A, payoffs_B = payoffs_B,
    )
    summary_text = String(take!(io))
    @test occursin("Inter-group demo analysis", summary_text)
    @test occursin("minority (A)", summary_text)
    @test occursin("majority (B)", summary_text)

    _, constrained_cfg = _demo_setup(:ingroup_outgroup_dirichlet_constrained)
    constrained_fast = _test_fast_cfg(
        constrained_cfg; num_initializations = 2, num_time_steps = 2, random_seed = 1,
    )
    _print_configuration(
        io,
        constrained_fast,
        constrained_fast.game.strategy_labels_A,
        constrained_fast.game.strategy_labels_B,
    )
    @test occursin("with_constraint", String(take!(io)))
end
