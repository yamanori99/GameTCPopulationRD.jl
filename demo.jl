#!/usr/bin/env julia
# CLI demo: thirteen reference simulation setups (not part of the package module).
#
# GameTCPopulationRD can simulate any two-population game you define in `TwoPopulationGame`;
# the branches below use one worked example (Nash demand). Each builds
# `TwoPopulationGame` + `SimulationConfig` inline — copy a branch and swap
# labels, matrices, and config.
#
# Args: [game] [init], or none → `ingroup_outgroup` + `dirichlet` (L=4, Bruner).
#
#   game:  single_population | outgroup_only | ingroup_outgroup
#   init:  dirichlet | assortment_dirichlet | noisy_dirichlet |
#          noisy_assortment_dirichlet (ingroup_outgroup) | dirichlet_l2 |
#          lattice (single_population|outgroup_only) | lattice_sample |
#          dirichlet_constrained | dirichlet_constrained_lh (ingroup_outgroup)
#          dirichlet_constrained* = with_constraint until outgroup H > 0.6 in both pops
#
# Usage:
#   julia --project=. demo.jl                   # default (ingroup_outgroup dirichlet)
#
#   single_population
#     julia --project=. demo.jl single_population dirichlet
#     julia --project=. demo.jl single_population lattice
#     julia --project=. demo.jl single_population lattice_sample
#
#   outgroup_only
#     julia --project=. demo.jl outgroup_only dirichlet
#     julia --project=. demo.jl outgroup_only lattice
#     julia --project=. demo.jl outgroup_only lattice_sample
#
#   ingroup_outgroup
#     # baseline (Bruner Fig. 2, L=4, clean signals)
#     julia --project=. demo.jl ingroup_outgroup dirichlet
#     # Bruner (2019) §4 extensions
#     julia --project=. demo.jl ingroup_outgroup assortment_dirichlet
#     julia --project=. demo.jl ingroup_outgroup noisy_dirichlet
#     julia --project=. demo.jl ingroup_outgroup noisy_assortment_dirichlet
#     julia --project=. demo.jl ingroup_outgroup lattice_sample
#     # L=2 game (compare unconstrained vs outgroup-H>60% constrained inits)
#     julia --project=. demo.jl ingroup_outgroup dirichlet_l2
#     julia --project=. demo.jl ingroup_outgroup dirichlet_constrained
#     julia --project=. demo.jl ingroup_outgroup dirichlet_constrained_lh
#
# Parallel (Julia 1.12+): -tauto, -tN, or -tN,M (e.g. -t6,0 = 6 batch, 0 interactive)
#   julia -tauto --project=. demo.jl …

using GameTCPopulationRD
using GameTCPopulationRD: SimplexLatticeSample, SimplexLatticeSource, SimplexLatticeSweep,
    simplex_lattice_size
import ProgressMeter: Progress, finish!, next!, update!

# Thirteen reference setups below: each branch builds a `TwoPopulationGame` and
# `SimulationConfig` inline. Use them as templates when wiring your own games —
# change payoffs, labels, `populationA_ratio`, initial-state source, and so on,
# then call `run_simulation` the same way.
function _demo_setup(case::Symbol)
    if case == :single_population_dirichlet
        # Run: julia --project=. demo.jl single_population dirichlet
        title = "GameTCPopulationRD model demo (dirichlet, single population)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L", "M", "H"]
        game = TwoPopulationGame(
            copy(strategy_labels),      # strategy names in population A
            ["_"],                      # dummy single strategy in population B
            copy(demand_payoff),        # A row player, opponent in A
            zeros(3, 1),                # A row player, opponent in B (unused)
            zeros(1, 1),                # B row player, opponent in B (unused)
            zeros(1, 3),                # B row player, opponent in A (unused)
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 1.0,        # A-only dynamics (B is a dummy population)
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = DirichletSource(
                game;
                num_initializations = 10_000,  # independent random starts
                random_seed = 42
            ),               # fixed seed for reproducibility
        )
    elseif case == :single_population_lattice
        # Run: julia --project=. demo.jl single_population lattice
        # k=200 → 20,301 inits (3 strategies + dummy B)
        lattice_k = 200
        title = "GameTCPopulationRD model demo (lattice k=$(lattice_k), single population)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L", "M", "H"]
        game = TwoPopulationGame(
            copy(strategy_labels),      # strategy names in population A
            ["_"],                      # dummy single strategy in population B
            copy(demand_payoff),        # A row player, opponent in A
            zeros(3, 1),                # A row player, opponent in B (unused)
            zeros(1, 1),                # B row player, opponent in B (unused)
            zeros(1, 3),                # B row player, opponent in A (unused)
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 1.0,        # A-only dynamics (B is a dummy population)
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = SimplexLatticeSweep(game, lattice_k),  # one init per A grid point
        )
    elseif case == :single_population_lattice_sample
        # Run: julia --project=. demo.jl single_population lattice_sample
        # k=200 mesh, 10_000 random A-side lattice points (dummy B fixed).
        lattice_k = 200
        title = "GameTCPopulationRD model demo (lattice_sample k=$(lattice_k), single population)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L", "M", "H"]
        game = TwoPopulationGame(
            copy(strategy_labels),      # strategy names in population A
            ["_"],                      # dummy single strategy in population B
            copy(demand_payoff),        # A row player, opponent in A
            zeros(3, 1),                # A row player, opponent in B (unused)
            zeros(1, 1),                # B row player, opponent in B (unused)
            zeros(1, 3),                # B row player, opponent in A (unused)
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 1.0,        # A-only dynamics (B is a dummy population)
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = SimplexLatticeSample(
                game, lattice_k;
                num_initializations = 10_000,
                random_seed = 42
            ),
        )
    elseif case == :outgroup_only_dirichlet
        # Run: julia --project=. demo.jl outgroup_only dirichlet
        title = "GameTCPopulationRD model demo (dirichlet, LMH outgroup only)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L", "M", "H"]
        game = TwoPopulationGame(
            copy(strategy_labels),      # strategy names in population A
            copy(strategy_labels),      # strategy names in population B
            zeros(3, 3),                # payoff_AA (no in-group play)
            copy(demand_payoff),        # A row player, opponent in B
            zeros(3, 3),                # payoff_BB (no in-group play)
            copy(demand_payoff),        # B row player, opponent in A
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 0.5,        # A and B are equal shares of the population
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = DirichletSource(
                game;
                num_initializations = 10_000,  # independent random starts
                random_seed = 42
            ),               # fixed seed for reproducibility
        )
    elseif case == :outgroup_only_lattice
        # Run: julia --project=. demo.jl outgroup_only lattice
        # Per side: C(k+2, 2) points; inits = |lattice_A| × |lattice_B|.
        #   k=13 → 11,025 (≈ Dirichlet 10_000)
        #   k=200 → 412,130,601 (fine mesh; long run — use lattice_sample for a quick check)
        lattice_k = 200
        title = "GameTCPopulationRD model demo (lattice k=$(lattice_k), LMH outgroup only)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L", "M", "H"]
        game = TwoPopulationGame(
            copy(strategy_labels),      # strategy names in population A
            copy(strategy_labels),      # strategy names in population B
            zeros(3, 3),                # payoff_AA (no in-group play)
            copy(demand_payoff),        # A row player, opponent in B
            zeros(3, 3),                # payoff_BB (no in-group play)
            copy(demand_payoff),        # B row player, opponent in A
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 0.5,        # A and B are equal shares of the population
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = SimplexLatticeSweep(game, lattice_k),  # one init per grid point pair
        )
    elseif case == :outgroup_only_lattice_sample
        # Run: julia --project=. demo.jl outgroup_only lattice_sample
        # Same k=200 mesh as full lattice, but 10_000 random pairs (≈ Dirichlet count).
        lattice_k = 200
        title = "GameTCPopulationRD model demo (lattice_sample k=$(lattice_k), LMH outgroup only)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L", "M", "H"]
        game = TwoPopulationGame(
            copy(strategy_labels),      # strategy names in population A
            copy(strategy_labels),      # strategy names in population B
            zeros(3, 3),                # payoff_AA (no in-group play)
            copy(demand_payoff),        # A row player, opponent in B
            zeros(3, 3),                # payoff_BB (no in-group play)
            copy(demand_payoff),        # B row player, opponent in A
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 0.5,        # A and B are equal shares of the population
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = SimplexLatticeSample(
                game, lattice_k;
                num_initializations = 10_000,
                random_seed = 42
            ),
        )
    elseif case == :ingroup_outgroup_dirichlet
        # Run: julia --project=. demo.jl
        #   or: julia --project=. demo.jl ingroup_outgroup dirichlet
        title = "GameTCPopulationRD model demo (dirichlet, ingroup+outgroup, L=4)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L/L", "L/M", "L/H", "M/L", "M/M", "M/H", "H/L", "H/M", "H/H"]
        payoff_AA = repeat(demand_payoff; inner = (3, 3))   # A row player, opponent in A (repeat inner)
        payoff_AB = repeat(demand_payoff; outer = (3, 3))   # A row player, opponent in B (repeat outer)
        payoff_BB = payoff_AA                               # B row player, opponent in B (symmetric)
        payoff_BA = payoff_AB                               # B row player, opponent in A (symmetric)
        game = TwoPopulationGame(
            copy(strategy_labels),
            copy(strategy_labels),
            copy(payoff_AA),
            copy(payoff_AB),
            copy(payoff_BB),
            copy(payoff_BA),
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 0.25,       # population A share (remainder is B)
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = DirichletSource(
                game;
                num_initializations = 10_000,  # independent random starts
                random_seed = 42
            ),               # fixed seed for reproducibility
        )
    elseif case == :ingroup_outgroup_assortment_dirichlet
        # Run: julia --project=. demo.jl ingroup_outgroup assortment_dirichlet
        # Bruner (2019) §4.1 / Fig. 3 (partial repro): ρ = 0.01, sweep e; e = 0.2 is
        # footnote 13's worked example. Qualitative targets: minority-disadvantage
        # basin share ~flat in e; mean minority payoff rises with e (yellow curve).
        e = 0.2
        title = "GameTCPopulationRD model demo (dirichlet, ingroup+outgroup, L=4, ρ=0.01, assortment e=$e)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L/L", "L/M", "L/H", "M/L", "M/M", "M/H", "H/L", "H/M", "H/H"]
        payoff_AA = repeat(demand_payoff; inner = (3, 3))   # A row player, opponent in A
        payoff_AB = repeat(demand_payoff; outer = (3, 3))   # A row player, opponent in B
        payoff_BB = payoff_AA                               # B row player, opponent in B (symmetric)
        payoff_BA = payoff_AB                               # B row player, opponent in A (symmetric)
        game = TwoPopulationGame(
            copy(strategy_labels),
            copy(strategy_labels),
            copy(payoff_AA),
            copy(payoff_AB),
            copy(payoff_BB),
            copy(payoff_BA),
        )
        cfg = SimulationConfig(
            num_time_steps = 5_000,        # Bruner Fig. 2 / §4.1 sims
            populationA_ratio = 0.01,      # Fig. 3: minority = 1%
            polymorphism_threshold = 0.05,
            game = game,
            assortment = e,
            initial_state = DirichletSource(
                game;
                num_initializations = 10_000,
                random_seed = 42
            ),
        )
    elseif case == :ingroup_outgroup_noisy_dirichlet
        # Run: julia --project=. demo.jl ingroup_outgroup noisy_dirichlet
        # Bruner (2019) §4.3: group-membership signals are noisy (reliability r < 1).
        # Each player misreads the opponent's group with prob (1-r); expected payoffs are
        # folded into payoff_AA/payoff_AB once at setup (see the loop below for the mixing).
        r = 0.98
        title = "GameTCPopulationRD model demo (dirichlet, ingroup+outgroup, L=4, noisy signals r=$r)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L/L", "L/M", "L/H", "M/L", "M/M", "M/H", "H/L", "H/M", "H/H"]
        # Per-strategy row/col indices into demand_payoff (L=1, M=2, H=3):
        in_demand = repeat(1:3; inner = 3)   # [1,1,1, 2,2,2, 3,3,3] — label before "/"
        out_demand = repeat(1:3; outer = 3)   # [1,2,3, 1,2,3, 1,2,3] — label after "/"
        payoff_AA = zeros(9, 9)
        payoff_AB = zeros(9, 9)
        # Each cell mixes these 4 patterns (π = demand_payoff; α = correct index, β = misread index):
        #   row player  col player   prob        payoff looked up
        #   correct     correct      r²          π[α_i, α_j]
        #   correct     misread      r(1-r)      π[α_i, β_j]
        #   misread     correct      r(1-r)      π[β_i, α_j]
        #   misread     misread      (1-r)²      π[β_i, β_j]
        # π̄[i,j] = r²·π[α_i,α_j] + r(1-r)·(π[β_i,α_j] + π[α_i,β_j]) + (1-r)²·π[β_i,β_j]
        for i in 1:9, j in 1:9
            out_i, in_i = out_demand[i], in_demand[i]
            out_j, in_j = out_demand[j], in_demand[j]

            # Group-internal encounter: correct reading is (in_i, in_j).
            payoff_AA[i, j] =
                r^2 * demand_payoff[in_i, in_j] +
                r * (1 - r) * (demand_payoff[out_i, in_j] + demand_payoff[in_i, out_j]) +
                (1 - r)^2 * demand_payoff[out_i, out_j]

            # Cross-group encounter: correct reading is (out_i, out_j).
            payoff_AB[i, j] =
                r^2 * demand_payoff[out_i, out_j] +
                r * (1 - r) * (demand_payoff[out_i, in_j] + demand_payoff[in_i, out_j]) +
                (1 - r)^2 * demand_payoff[in_i, in_j]
        end
        payoff_BB = payoff_AA                               # B row player, opponent in B
        payoff_BA = payoff_AB                               # B row player, opponent in A
        game = TwoPopulationGame(
            copy(strategy_labels),
            copy(strategy_labels),
            copy(payoff_AA),
            copy(payoff_AB),
            copy(payoff_BB),
            copy(payoff_BA),
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 0.25,       # population A share (remainder is B)
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = DirichletSource(
                game;
                num_initializations = 10_000,  # independent random starts
                random_seed = 42
            ),               # fixed seed for reproducibility
        )
    elseif case == :ingroup_outgroup_noisy_assortment_dirichlet
        # Run: julia --project=. demo.jl ingroup_outgroup noisy_assortment_dirichlet
        # Bruner (2019) §4.3 noisy signals + §4.1 positive assortment combined.
        r = 0.98
        e = 0.2
        title = "GameTCPopulationRD model demo (dirichlet, ingroup+outgroup, L=4, noisy r=$r, assortment e=$e)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L/L", "L/M", "L/H", "M/L", "M/M", "M/H", "H/L", "H/M", "H/H"]
        in_demand = repeat(1:3; inner = 3)   # [1,1,1, 2,2,2, 3,3,3] — label before "/"
        out_demand = repeat(1:3; outer = 3)   # [1,2,3, 1,2,3, 1,2,3] — label after "/"
        payoff_AA = zeros(9, 9)
        payoff_AB = zeros(9, 9)
        for i in 1:9, j in 1:9
            out_i, in_i = out_demand[i], in_demand[i]
            out_j, in_j = out_demand[j], in_demand[j]
            payoff_AA[i, j] =
                r^2 * demand_payoff[in_i, in_j] +
                r * (1 - r) * (demand_payoff[out_i, in_j] + demand_payoff[in_i, out_j]) +
                (1 - r)^2 * demand_payoff[out_i, out_j]
            payoff_AB[i, j] =
                r^2 * demand_payoff[out_i, out_j] +
                r * (1 - r) * (demand_payoff[out_i, in_j] + demand_payoff[in_i, out_j]) +
                (1 - r)^2 * demand_payoff[in_i, in_j]
        end
        payoff_BB = payoff_AA
        payoff_BA = payoff_AB
        game = TwoPopulationGame(
            copy(strategy_labels),
            copy(strategy_labels),
            copy(payoff_AA),
            copy(payoff_AB),
            copy(payoff_BB),
            copy(payoff_BA),
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,
            populationA_ratio = 0.25,
            polymorphism_threshold = 0.05,
            game = game,
            assortment = e,
            initial_state = DirichletSource(
                game;
                num_initializations = 10_000,
                random_seed = 42
            ),
        )
    elseif case == :ingroup_outgroup_lattice_sample
        # Run: julia --project=. demo.jl ingroup_outgroup lattice_sample
        # Same k-mesh as a fine lattice sweep, but only 10_000 random lattice pairs.
        # Use when k is too large for SimplexLatticeSweep (9×9: k=200 full is infeasible).
        lattice_k = 200
        title = "GameTCPopulationRD model demo (lattice_sample k=$(lattice_k), ingroup+outgroup, L=4)"
        demand_payoff = [
            4.0 4.0 4.0
            5.0 5.0 0.0
            6.0 0.0 0.0
        ]
        strategy_labels = ["L/L", "L/M", "L/H", "M/L", "M/M", "M/H", "H/L", "H/M", "H/H"]
        payoff_AA = repeat(demand_payoff; inner = (3, 3))   # A row player, opponent in A (repeat inner)
        payoff_AB = repeat(demand_payoff; outer = (3, 3))   # A row player, opponent in B (repeat outer)
        payoff_BB = payoff_AA                               # B row player, opponent in B (symmetric)
        payoff_BA = payoff_AB                               # B row player, opponent in A (symmetric)
        game = TwoPopulationGame(
            copy(strategy_labels),
            copy(strategy_labels),
            copy(payoff_AA),
            copy(payoff_AB),
            copy(payoff_BB),
            copy(payoff_BA),
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,        # replicator steps per initialization
            populationA_ratio = 0.25,       # population A share (remainder is B)
            polymorphism_threshold = 0.05,  # min frequency to count as surviving
            game = game,
            initial_state = SimplexLatticeSample(
                game, lattice_k;
                num_initializations = 10_000,
                random_seed = 42
            ),
        )
    elseif case == :ingroup_outgroup_dirichlet_l2
        # Run: julia --project=. demo.jl ingroup_outgroup dirichlet_l2
        # Same L=2 game as dirichlet_constrained* below; unconstrained Dirichlet starts.
        title = "GameTCPopulationRD model demo (dirichlet, ingroup+outgroup, L=2)"
        demand_payoff = [
            2.0 2.0 2.0
            5.0 5.0 0.0
            8.0 0.0 0.0
        ]
        strategy_labels = ["L/L", "L/M", "L/H", "M/L", "M/M", "M/H", "H/L", "H/M", "H/H"]
        payoff_AA = repeat(demand_payoff; inner = (3, 3))   # A row player, opponent in A (repeat inner)
        payoff_AB = repeat(demand_payoff; outer = (3, 3))   # A row player, opponent in B (repeat outer)
        payoff_BB = payoff_AA                               # B row player, opponent in B (symmetric)
        payoff_BA = payoff_AB                               # B row player, opponent in A (symmetric)
        game = TwoPopulationGame(
            copy(strategy_labels),
            copy(strategy_labels),
            copy(payoff_AA),
            copy(payoff_AB),
            copy(payoff_BB),
            copy(payoff_BA),
        )
        cfg = SimulationConfig(
            num_time_steps = 1_000,
            populationA_ratio = 0.25,
            polymorphism_threshold = 0.05,
            game = game,
            initial_state = DirichletSource(
                game;
                num_initializations = 10_000,
                random_seed = 42
            ),
        )
    elseif case == :ingroup_outgroup_dirichlet_constrained
        # Run: julia --project=. demo.jl ingroup_outgroup dirichlet_constrained
        # Same L=2 game as dirichlet_l2; only initial states differ (outgroup H > 60%).
        title = "GameTCPopulationRD model demo (dirichlet, ingroup+outgroup, L=2, outgroup H>60% both pops)"
        demand_payoff = [
            2.0 2.0 2.0
            5.0 5.0 0.0
            8.0 0.0 0.0
        ]
        strategy_labels = ["L/L", "L/M", "L/H", "M/L", "M/M", "M/H", "H/L", "H/M", "H/H"]
        payoff_AA = repeat(demand_payoff; inner = (3, 3))   # A row player, opponent in A (repeat inner)
        payoff_AB = repeat(demand_payoff; outer = (3, 3))   # A row player, opponent in B (repeat outer)
        payoff_BB = payoff_AA                               # B row player, opponent in B (symmetric)
        payoff_BA = payoff_AB                               # B row player, opponent in A (symmetric)
        game = TwoPopulationGame(
            copy(strategy_labels),
            copy(strategy_labels),
            copy(payoff_AA),
            copy(payoff_AB),
            copy(payoff_BB),
            copy(payoff_BA),
        )
        source = DirichletSource(game; num_initializations = 10_000, random_seed = nothing)
        initial_state = with_constraint(source; max_tries = 100_000) do frequencies_A, frequencies_B
            # strategy_labels order: L/L, L/M, L/H, M/L, M/M, M/H, H/L, H/M, H/H
            outgroup_h_A = frequencies_A[3] + frequencies_A[6] + frequencies_A[9]  # L/H + M/H + H/H
            outgroup_h_B = frequencies_B[3] + frequencies_B[6] + frequencies_B[9]
            outgroup_h_A > 0.6 && outgroup_h_B > 0.6
        end
        cfg = SimulationConfig(
            num_time_steps = 1_000,
            populationA_ratio = 0.25,
            polymorphism_threshold = 0.05,
            game = game,
            initial_state = initial_state,
        )
    elseif case == :ingroup_outgroup_dirichlet_constrained_lh
        # Run: julia --project=. demo.jl ingroup_outgroup dirichlet_constrained_lh
        title = "GameTCPopulationRD model demo (dirichlet, ingroup+outgroup, L/H, L=2, outgroup H>60% both pops)"
        demand_payoff = [
            2.0 2.0
            8.0 0.0
        ]
        strategy_labels = ["L/L", "L/H", "H/L", "H/H"]
        payoff_AA = repeat(demand_payoff; inner = (2, 2))   # A row player, opponent in A (repeat inner)
        payoff_AB = repeat(demand_payoff; outer = (2, 2))   # A row player, opponent in B (repeat outer)
        payoff_BB = payoff_AA                               # B row player, opponent in B (symmetric)
        payoff_BA = payoff_AB                               # B row player, opponent in A (symmetric)
        game = TwoPopulationGame(
            copy(strategy_labels),
            copy(strategy_labels),
            copy(payoff_AA),
            copy(payoff_AB),
            copy(payoff_BB),
            copy(payoff_BA),
        )
        source = DirichletSource(game; num_initializations = 10_000, random_seed = nothing)
        initial_state = with_constraint(source; max_tries = 10_000) do frequencies_A, frequencies_B
            # strategy_labels order: L/L, L/H, H/L, H/H
            outgroup_h_A = frequencies_A[2] + frequencies_A[4]  # L/H + H/H
            outgroup_h_B = frequencies_B[2] + frequencies_B[4]
            outgroup_h_A > 0.6 && outgroup_h_B > 0.6
        end
        cfg = SimulationConfig(
            num_time_steps = 1_000,
            populationA_ratio = 0.25,
            polymorphism_threshold = 0.05,
            game = game,
            initial_state = initial_state,
        )
    else
        error("unknown demo: " * String(case))
    end
    return title, cfg
end

# --- demo output ---

const _DEMO_RUN_SEPARATOR = "─"^60

# Bruner (2019) basin types
const _DEMO_DEMAND_LEVEL = Dict("L" => 1, "M" => 2, "H" => 3)

const _DEMO_BASIN_LABEL = Dict(
    :minority_disadvantage => "Majority High",
    :minority_advantage => "Majority Low",
    :equal => "Majority Med",
    :mixed => "Other",
    :extinction => "Other",
    :other => "Other",
)

const _DEMO_BASIN_SUMMARY_ORDER = (
    :minority_disadvantage, :equal, :minority_advantage, :other,
)

_demo_intergroup_category(basin::Symbol) =
    basin in (:mixed, :extinction) ? :other : basin

_demo_outgroup_demand(label::AbstractString) = _DEMO_DEMAND_LEVEL[split(label, "/")[2]]

function _demo_surviving_labels(labels, indices::Tuple{Vararg{Int}})
    isempty(indices) && return String[]
    return [labels[i] for i in indices]
end

function _demo_bruner_basin(
        labels_A::AbstractVector{<:AbstractString},
        labels_B::AbstractVector{<:AbstractString}
    )
    if isempty(labels_A) || isempty(labels_B)
        return :extinction
    end
    A_out = _demo_outgroup_demand.(labels_A)
    B_out = _demo_outgroup_demand.(labels_B)
    lowest_A, highest_A = extrema(A_out)
    lowest_B, highest_B = extrema(B_out)
    lowest_B != highest_B && return :mixed
    if lowest_B == 3
        return (lowest_A == highest_A == 1) ? :minority_disadvantage : :mixed
    elseif lowest_B == 1
        return (lowest_A == highest_A == 3) ? :minority_advantage : :mixed
    elseif lowest_B == 2
        return (lowest_A == highest_A == 2) ? :equal : :mixed
    end
    return :mixed
end

_demo_basin_label(basin::Symbol) = get(_DEMO_BASIN_LABEL, basin, string(basin))

function _demo_population_payoffs_at_endpoint(
        frequencies_A, frequencies_B, cfg::SimulationConfig,
        game::TwoPopulationGame
    )
    fA = copy(frequencies_A)
    fB = copy(frequencies_B)
    epA = zeros(length(fA))
    epB = zeros(length(fB))
    populationB_ratio = 1.0 - cfg.populationA_ratio
    replicator_step!(
        fA, fB, epA, epB,
        game.payoff_AA, game.payoff_AB, game.payoff_BB, game.payoff_BA,
        cfg.populationA_ratio, populationB_ratio;
        assortment = cfg.assortment,
    )
    return sum(frequencies_A .* epA), sum(frequencies_B .* epB)
end

function _print_demo_population_payoff_means(
        io::IO, payoffs_A::AbstractVector{<:Real},
        payoffs_B::AbstractVector{<:Real},
        populationA_ratio::Float64
    )
    isempty(payoffs_A) && return
    mean_A = sum(payoffs_A) / length(payoffs_A)
    mean_B = sum(payoffs_B) / length(payoffs_B)
    println(io)
    println(
        io, "Mean endpoint payoff (A = minority (", populationA_ratio,
        "); B = majority (", 1 - populationA_ratio, "))"
    )
    println(io, "  minority (A): ", round(mean_A; digits = 3))
    return println(io, "  majority (B): ", round(mean_B; digits = 3))
end

function _print_configuration(io::IO, cfg::SimulationConfig, labels_A, labels_B)
    source = cfg.initial_state
    println(io, "Configuration")
    println(io, "  num_initializations:    ", source.num_initializations)
    println(io, "  num_time_steps:         ", cfg.num_time_steps)
    println(io, "  populationA_ratio:      ", cfg.populationA_ratio)
    println(io, "  polymorphism_threshold: ", cfg.polymorphism_threshold)
    if cfg.assortment > 0.0
        println(io, "  assortment (e):         ", cfg.assortment)
    end
    inner_label = "  initial_state:          "
    if source isa RejectionSource
        println(io, "  initial_state:          with_constraint(max_tries=$(source.max_tries))")
        inner_label = "    wrapped_source:       "
        source = source.inner   # print the wrapped source's own details below
    end
    if source isa DirichletSource
        println(io, inner_label, "Dirichlet(alpha=$(source.alpha))")
        println(io, "  random_seed:            ", source.random_seed)
    elseif source isa SimplexLatticeSource && source.mode == :sweep
        lattice_A = source.lattice_A::Vector{Vector{Float64}}
        lattice_B = source.lattice_B::Vector{Vector{Float64}}
        n_A = length(lattice_A)
        n_B = length(lattice_B)
        println(io, inner_label, "SimplexLatticeSweep(k=$(source.k))")
        println(io, "  lattice_points:         ", n_A, " (A) × ", n_B, " (B), full sweep")
    elseif source isa SimplexLatticeSource && source.mode == :sample
        n_A = simplex_lattice_size(length(labels_A), source.k)
        n_B = simplex_lattice_size(length(labels_B), source.k)
        println(io, inner_label, "SimplexLatticeSample(k=$(source.k))")
        println(io, "  lattice_points:         ", n_A, " (A) × ", n_B, " (B), random subsample")
        println(io, "  random_seed:            ", source.random_seed)
    elseif source isa ExponentialSource
        println(io, inner_label, "ExponentialSource")
        println(io, "  random_seed:            ", source.random_seed)
    else
        println(io, inner_label, typeof(source))
    end
    println(io, "  strategy_labels_A:      ", join(labels_A, ", "))
    return println(io, "  strategy_labels_B:      ", join(labels_B, ", "))
end

function _print_demo_intergroup_summary(
        io::IO, result::SimulationResult, labels_A, labels_B,
        populationA_ratio::Float64;
        payoffs_A = Float64[], payoffs_B = Float64[]
    )
    counts = Dict{Symbol, Int}()
    for (outcome, count) in result.outcomes
        idxA, idxB = outcome
        basin = _demo_bruner_basin(
            _demo_surviving_labels(labels_A, idxA),
            _demo_surviving_labels(labels_B, idxB),
        )
        category = _demo_intergroup_category(basin)
        counts[category] = get(counts, category, 0) + count
    end
    total = sum(values(counts); init = 0)
    println(io)
    println(
        io, "Inter-group demo analysis (A = minority, B = majority; minority (",
        populationA_ratio, "))"
    )
    println(io, "majority out-group demand level")
    for basin in _DEMO_BASIN_SUMMARY_ORDER
        count = get(counts, basin, 0)
        count == 0 && continue
        println(
            io, "  ", rpad(_demo_basin_label(basin), 14), "  ",
            lpad(count, 6), "  ",
            lpad(string(round(100 * count / total; digits = 2), "%"), 7)
        )
    end
    return _print_demo_population_payoff_means(io, payoffs_A, payoffs_B, populationA_ratio)
end

# ProgressMeter: short bar; large sweeps throttle `update!` to ~5_000 ticks.
function _demo_progress_callback(num_initializations::Int)
    num_initializations <= 0 && return nothing, nothing
    meter = Progress(num_initializations; desc = "Simulating", dt = 0.5, barlen = 20)
    if num_initializations > 100_000
        step = clamp(num_initializations ÷ 5_000, 1, 10_000)
        callback = (i, n) -> begin
            if i == n || i % step == 0
                update!(meter, i)
            end
        end
    else
        callback = (_, _) -> next!(meter)
    end
    return meter, callback
end

function _show_model_demo(case::Symbol; show_progress::Bool = true)
    title, cfg = _demo_setup(case)
    game = cfg.game
    labels_A = game.strategy_labels_A
    labels_B = game.strategy_labels_B
    case_str = String(case)
    single_population = startswith(case_str, "single_population_")
    ingroup_outgroup = startswith(case_str, "ingroup_outgroup_")

    twopopulation = !single_population

    meter = nothing
    progress_callback = nothing
    if show_progress
        meter, progress_callback =
            _demo_progress_callback(cfg.initial_state.num_initializations)
    end

    println()
    println(_DEMO_RUN_SEPARATOR)
    parts = split(title, " (", limit = 2)
    if length(parts) == 2
        println(parts[1])
        println("(", parts[2])
    else
        println(title)
    end
    println(_DEMO_RUN_SEPARATOR)
    _print_configuration(stdout, cfg, labels_A, labels_B)
    println()

    payoffs_A = Float64[]
    payoffs_B = Float64[]
    step_callback = if twopopulation
        (_, t, frequencies_A, frequencies_B) -> begin
            if t == cfg.num_time_steps
                payoff_A, payoff_B = _demo_population_payoffs_at_endpoint(
                    frequencies_A, frequencies_B, cfg, game,
                )
                push!(payoffs_A, payoff_A)
                push!(payoffs_B, payoff_B)
            end
        end
    else
        nothing
    end

    result = run_simulation(
        cfg;
        progress_callback = progress_callback,
        step_callback = step_callback,
    )
    meter !== nothing && finish!(meter)

    outcome_label_A(indices) = join((labels_A[i] for i in indices), "+")
    outcome_label_B(indices) = join((labels_B[i] for i in indices), "+")
    total = sum(values(result.outcomes); init = 0)
    share_str(count) = string(round(count / total * 100; digits = 2), "%")

    println("Simulation outcomes")
    if single_population
        aggregated = Dict{Tuple{Vararg{Int}}, Int}()
        for ((idxA, _), count) in result.outcomes
            aggregated[idxA] = get(aggregated, idxA, 0) + count
        end
        rows = sort(collect(aggregated); by = last, rev = true)
        println(
            lpad("#", 4), "  ", rpad("outcome", 12), "  ", lpad("count", 6), "  ",
            lpad("share", 7)
        )
        for (rank, (idx, count)) in enumerate(rows)
            println(
                lpad(rank, 4), "  ", rpad(outcome_label_A(idx), 12), "  ",
                lpad(count, 6), "  ", lpad(share_str(count), 7)
            )
        end
    else
        pop_col = ingroup_outgroup ? 20 : 12
        rows = sort(collect(result.outcomes); by = last, rev = true)
        println(
            lpad("#", 4), "  ", rpad("pop A", pop_col), "  ", rpad("pop B", pop_col),
            "  ", lpad("count", 6), "  ", lpad("share", 7)
        )
        for (rank, ((idxA, idxB), count)) in enumerate(rows)
            println(
                lpad(rank, 4), "  ", rpad(outcome_label_A(idxA), pop_col), "  ",
                rpad(outcome_label_B(idxB), pop_col), "  ",
                lpad(count, 6), "  ", lpad(share_str(count), 7)
            )
        end
        if ingroup_outgroup
            _print_demo_intergroup_summary(
                stdout, result, labels_A, labels_B, cfg.populationA_ratio;
                payoffs_A = payoffs_A, payoffs_B = payoffs_B,
            )
        else
            _print_demo_population_payoff_means(
                stdout, payoffs_A, payoffs_B, cfg.populationA_ratio,
            )
        end
    end
    println(_DEMO_RUN_SEPARATOR)
    println()
    return nothing
end

# --- CLI ---

const _DEMO_CASES = (
    :single_population_dirichlet,
    :single_population_lattice,
    :single_population_lattice_sample,
    :outgroup_only_dirichlet,
    :outgroup_only_lattice,
    :outgroup_only_lattice_sample,
    :ingroup_outgroup_dirichlet,
    :ingroup_outgroup_assortment_dirichlet,
    :ingroup_outgroup_noisy_dirichlet,
    :ingroup_outgroup_noisy_assortment_dirichlet,
    :ingroup_outgroup_lattice_sample,
    :ingroup_outgroup_dirichlet_l2,
    :ingroup_outgroup_dirichlet_constrained,
    :ingroup_outgroup_dirichlet_constrained_lh,
)

_demo_init_help() =
    "init∈{dirichlet,assortment_dirichlet,noisy_dirichlet,noisy_assortment_dirichlet (ingroup_outgroup)," *
    "dirichlet_l2 (ingroup_outgroup)," *
    "lattice (single_population|outgroup_only),lattice_sample," *
    "dirichlet_constrained,dirichlet_constrained_lh (ingroup_outgroup only)}"

# Strip a leading `--` (shell habit) and ignore bare `--` tokens.
function _demo_token(arg::String)
    return startswith(arg, "--") ? arg[3:end] : arg
end

# Map CLI tokens to one of thirteen `case` symbols (`{game}_{init}`).
function _parse_demo_case(args::Vector{String})
    tokens = map(_demo_token, filter(!=("--"), args))
    if isempty(tokens)
        return :ingroup_outgroup_dirichlet
    elseif length(tokens) == 2
        game, init = tokens
        name = game * "_" * init
        case = Symbol(name)
        case in _DEMO_CASES || error(
            "unknown demo: " * name *
                "; game∈{single_population,outgroup_only,ingroup_outgroup}, " *
                _demo_init_help(),
        )
        return case
    else
        error(
            "usage: julia --project=. demo.jl [game] [init]; " *
                "game∈{single_population,outgroup_only,ingroup_outgroup}, " *
                _demo_init_help(),
        )
    end
end

function main(args = ARGS)::Cint
    try
        _show_model_demo(_parse_demo_case(args))
        return 0
    catch err
        showerror(stderr, err, catch_backtrace())
        return 1
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    exit(main())
end
