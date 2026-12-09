module GameTCPopulationRD

# Replicator-dynamics simulation of a two-population matrix game. Group A
# (minority) and Group B (majority) can have different payoff structures in
# in-group and cross-group interactions, specified by four matrices (AA, AB, BB,
# BA). From many random starts we evolve the strategy frequencies and tally
# which strategies survive in each population.
#
# Layout (see include order in this file):
#   game.jl           — TwoPopulationGame
#   dynamics.jl       — replicator step
#   initial_state_sources.jl — initial-state sources
#   simulation.jl     — SimulationConfig/Result + run_simulation
#
# CLI demo: ../demo.jl (`julia --project=. demo.jl`)
#
# References:
#   - Bruner, J. P. (2019). Synthese 196(1), 413-427.
#   - Cochran, C. & O'Connor, C. (2019). Politics, Philosophy & Economics 18(3), 264-281.
#   - O'Connor, C. (2019). The Origins of Unfairness. Oxford University Press.

include("game.jl")
include("dynamics.jl")
include("initial_state_sources.jl")
include("simulation.jl")

const VERSION = Base.pkgversion(@__MODULE__)

export
    DirichletSource, ExponentialSource, InitialStateSource, Outcome, RejectionSource,
    SimplexLatticeSample, SimplexLatticeSource, SimplexLatticeSweep,
    SimulationConfig, SimulationResult, TwoPopulationGame,
    initial_state, record_initial_state, replicator_step!, run_simulation, simplex_lattice_size,
    with_constraint

end # module GameTCPopulationRD
