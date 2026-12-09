# Shared test fixtures and helpers. Loaded once from runtests.jl; test_*.jl files
# use invokelatest(Main.include, ...) when TestRunner runs them alone. See test/README.md.

const DEMAND_PAYOFF = [
    4.0 4.0 4.0
    5.0 5.0 0.0
    6.0 0.0 0.0
]

# Canonical 3×3 symmetric TwoPopulationGame shared across test files (not a package default).
const TEST_GAME = TwoPopulationGame(
    ["L", "M", "H"],
    ["L", "M", "H"],
    copy(DEMAND_PAYOFF),
    copy(DEMAND_PAYOFF),
    copy(DEMAND_PAYOFF),
    copy(DEMAND_PAYOFF),
)

const OUTGROUP_ONLY_GAME = TwoPopulationGame(
    ["L", "M", "H"],
    ["L", "M", "H"],
    zeros(3, 3),
    copy(DEMAND_PAYOFF),
    zeros(3, 3),
    copy(DEMAND_PAYOFF),
)

const SINGLE_POP_GAME = TwoPopulationGame(
    ["L", "M", "H"],
    ["_"],
    copy(DEMAND_PAYOFF),
    zeros(3, 1),
    zeros(1, 1),
    zeros(1, 3),
)

const INGROUP_OUTGROUP_GAME = TwoPopulationGame(
    ["L", "M", "H"],
    ["L", "M", "H"],
    copy(DEMAND_PAYOFF),
    0.5 .* DEMAND_PAYOFF,
    copy(DEMAND_PAYOFF),
    0.5 .* DEMAND_PAYOFF,
)

const TILED_9X9_LABELS = ["L/L", "L/M", "L/H", "M/L", "M/M", "M/H", "H/L", "H/M", "H/H"]
const TILED_9X9_GAME = let
    payoff_AA = repeat(DEMAND_PAYOFF; inner = (3, 3))
    payoff_AB = repeat(DEMAND_PAYOFF; outer = (3, 3))
    TwoPopulationGame(
        copy(TILED_9X9_LABELS),
        copy(TILED_9X9_LABELS),
        payoff_AA,
        payoff_AB,
        copy(payoff_AA),
        copy(payoff_AB),
    )
end

# Non-negative frequencies that sum to 1, or are all zero after a zero-payoff step.
function frequencies_on_simplex(f)
    all(>=(0), f) || return false
    s = sum(f)
    return isapprox(s, 1.0) || s == 0.0
end

# Test-only convenience defaults for SimulationConfig's required fields.
# These are NOT package defaults (SimulationConfig has none for these on
# purpose); individual tests override whichever fields matter to them.
function sim_cfg(;
        game = TEST_GAME,
        num_initializations = 10,
        num_time_steps = 10,
        populationA_ratio = 0.5,
        polymorphism_threshold = 0.05,
        random_seed = 42,
        alpha = nothing,
        initial_state = nothing,
        kwargs...
    )
    return SimulationConfig(;
        num_time_steps, populationA_ratio, polymorphism_threshold,
        initial_state = initial_state === nothing ?
            DirichletSource(game; num_initializations, random_seed, alpha) :
            initial_state,
        kwargs..., game = game,
    )
end
