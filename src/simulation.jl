# Simulation config/result and run loop. Included from GameTCPopulationRD.jl after
# game.jl, dynamics.jl, and initial_state_sources.jl.

"""
    Outcome

One initialization's result: surviving strategy indices in population A and B,
as sorted tuples.
"""
const Outcome = Tuple{Tuple{Vararg{Int}}, Tuple{Vararg{Int}}}

"""
    SimulationConfig(; num_time_steps, populationA_ratio, polymorphism_threshold,
                      game, initial_state)

Simulation setup: dynamics parameters, the game, and how to pick initial
strategy frequencies.

- `num_time_steps`: replicator-dynamics steps per initialization
- `populationA_ratio`: population A's share of the combined A+B population
  (population B gets `1 - populationA_ratio`); under random mixing (`assortment = 0`)
  this is also each individual's probability of meeting an in-group vs out-group
  partner, so it doubles as the in-group/out-group payoff weight
- `assortment`: positive assortment parameter `e` (Bruner 2019 §4.1 / Skyrms 1996);
  `0.0` (default) is random mixing; `e > 0` increases in-group encounter weights
- `polymorphism_threshold`: a strategy survives only if its final frequency is
  strictly greater than this value (equality does not count)
- `game`: the `TwoPopulationGame` to simulate
- `initial_state`: an `InitialStateSource` (`DirichletSource`,
  `ExponentialSource`, `SimplexLatticeSweep`, `SimplexLatticeSample`, ...). Carries
  `num_initializations` and, for random sources, `random_seed`.

All fields are required.
"""
@kwdef struct SimulationConfig{S <: InitialStateSource}
    num_time_steps::Int
    populationA_ratio::Float64
    polymorphism_threshold::Float64
    game::TwoPopulationGame
    initial_state::S
    assortment::Float64 = 0.0
end

"""
    SimulationResult

Everything one `run_simulation` call produces.

- `config`: the `SimulationConfig` actually used, with `initial_state` recorded
  (random seeds filled in when they were `nothing`; see `record_initial_state`)
- `strategies_A`, `strategies_B`: global strategy indices for each
  population, i.e. `1:length(game.strategy_labels_A)` and similarly for B
- `outcomes`: tally of `Outcome => count` across all initializations
"""
struct SimulationResult{C <: SimulationConfig}
    config::C
    strategies_A::Vector{Int}
    strategies_B::Vector{Int}
    outcomes::Dict{Outcome, Int}
end

function Base.show(io::IO, result::SimulationResult)
    n_init = result.config.initial_state.num_initializations
    n_outcomes = length(result.outcomes)
    return print(io, "SimulationResult(", n_init, " initializations, ", n_outcomes, " outcomes)")
end

"""
    run_simulation(cfg; progress_callback=nothing, step_callback=nothing,
                   outcome_callback=nothing) -> SimulationResult

The whole simulation, top to bottom. Pass the game in `cfg.game`. The simulation
runs `cfg.initial_state.num_initializations` independent initializations over all
strategies in each population.

1. For each initialization, start both populations from initial strategy
   frequencies (see `cfg.initial_state`) and evolve them with the replicator
   dynamic for `cfg.num_time_steps` steps.
2. Record which strategies survive in each population.

The fraction of initializations ending in a given outcome estimates that
outcome's basin of attraction.

If every strategy in a population has zero expected payoff at a step, that
population's frequencies are multiplied to zero and left unnormalised (the
total stays zero thereafter). This freezing is intended (the single-population
mode and lattice starts at simplex vertices rely on it). A negative or NaN
total, which only invalid inputs can produce, throws a `DomainError`.

Optional callbacks (all default to `nothing`):
- `progress_callback(i, num_initializations)` — report initialization completion
- `step_callback(i, t, frequencies_A, frequencies_B)` — watch how strategy
  frequencies change during an initialization (`t == 0` is the start, then after
  each replicator step); copy the vectors to save a time series
- `outcome_callback(i, initial_frequencies_A, initial_frequencies_B, outcome)`
  — observe each initialization's starting point and resulting `Outcome`
  individually, in addition to the aggregate tally in `SimulationResult.outcomes`

When a random source's `random_seed` is `nothing`, a seed is drawn and recorded
in `SimulationResult.config.initial_state` so the result stays reproducible.
Replay initialization `i` with `initial_state(config.initial_state, i)`.
"""
function run_simulation(
        cfg::SimulationConfig;
        progress_callback = nothing,
        step_callback = nothing,
        outcome_callback = nothing
    )
    game = cfg.game
    source = record_initial_state(cfg.initial_state)
    num_initializations = source.num_initializations

    recorded_cfg = SimulationConfig(
        num_time_steps = cfg.num_time_steps,
        populationA_ratio = cfg.populationA_ratio,
        polymorphism_threshold = cfg.polymorphism_threshold,
        game = game,
        initial_state = source,
        assortment = cfg.assortment,
    )

    populationA_ratio = cfg.populationA_ratio
    populationB_ratio = 1.0 - populationA_ratio

    payoff_AA = game.payoff_AA
    payoff_AB = game.payoff_AB
    payoff_BB = game.payoff_BB
    payoff_BA = game.payoff_BA

    num_strategies_A = length(game.strategy_labels_A)
    num_strategies_B = length(game.strategy_labels_B)

    outcomes = Dict{Outcome, Int}()
    expected_payoff_A = zeros(num_strategies_A)
    expected_payoff_B = zeros(num_strategies_B)

    for i in 1:num_initializations
        source_A, source_B = source(i)
        frequencies_A = StrategyFrequencies(source_A)
        frequencies_B = StrategyFrequencies(source_B)
        initial_frequencies_A = copy(frequencies_A)
        initial_frequencies_B = copy(frequencies_B)

        if step_callback !== nothing
            step_callback(i, 0, frequencies_A, frequencies_B)
        end

        for t in 1:cfg.num_time_steps
            replicator_step!(
                frequencies_A, frequencies_B, expected_payoff_A, expected_payoff_B,
                payoff_AA, payoff_AB, payoff_BB, payoff_BA,
                populationA_ratio, populationB_ratio;
                assortment = cfg.assortment,
            )
            if step_callback !== nothing
                step_callback(i, t, frequencies_A, frequencies_B)
            end
        end

        threshold = cfg.polymorphism_threshold
        surviving_indices_A = findall(>(threshold), frequencies_A)
        surviving_indices_B = findall(>(threshold), frequencies_B)

        outcome = (Tuple(surviving_indices_A), Tuple(surviving_indices_B))
        outcomes[outcome] = get(outcomes, outcome, 0) + 1

        if outcome_callback !== nothing
            outcome_callback(i, initial_frequencies_A, initial_frequencies_B, outcome)
        end

        if progress_callback !== nothing
            progress_callback(i, num_initializations)
        end
    end

    return SimulationResult(
        recorded_cfg,
        collect(1:num_strategies_A),
        collect(1:num_strategies_B),
        outcomes,
    )
end
