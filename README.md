# GameTCPopulationRD.jl

[English](README.md) | [日本語](README.ja.md)

[![Test](https://img.shields.io/github/actions/workflow/status/yamanori99/GameTCPopulationRD.jl/CI.yml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=Test)](https://github.com/yamanori99/GameTCPopulationRD.jl/actions/workflows/CI.yml)
[![Julia 1.13+](https://img.shields.io/badge/Julia-1.13+-9558B2?style=flat-square&logo=julia&logoColor=white)](https://julialang.org/)
[![code style: runic](https://img.shields.io/badge/code_style-%E1%9A%B1%E1%9A%A2%E1%9A%BE%E1%9B%81%E1%9A%B2-black?style=flat-square)](https://github.com/fredrikekre/Runic.jl)
[![License](https://img.shields.io/badge/License-MIT-yellow?style=flat-square)](LICENSE)

GameTCPopulationRD.jl simulates the discrete-time replicator dynamics of a game
played in a population of two types (groups). Each type can have its own
strategies and its own payoffs against in-group and out-group partners. From
many random starting points, the frequencies evolve and the strategies that
survive in each type are tallied; the share of starts that end in each outcome
estimates its basin of attraction.

> [!NOTE]
> The setting follows the two-population bargaining models of Bruner (2019) and
> O'Connor (2019). The package accepts any `TwoPopulationGame`; the demo uses
> the Nash demand game with type-invariant and type-differentiated strategies.

## How it works

```txt
TwoPopulationGame  →  SimulationConfig(initial_state)  →  run_simulation
                                                              │
                         per initialization: starting frequencies
                         → T replicator steps → surviving strategies → Dict{Outcome,Int}
```

## Setup

Julia 1.13 or later ([install guide](docs/install_julia.md)).

Run `julia` in a terminal to start the Julia REPL, then enter at the `julia>` prompt:

```julia-repl
julia> using Pkg

julia> Pkg.add(url = "https://github.com/yamanori99/GameTCPopulationRD.jl", rev = "v1.0.0")
```

Or press `]` at the `julia>` prompt to enter Pkg mode (the prompt changes to `pkg>`), enter the line below, and press Backspace to return:

```julia-repl
pkg> add https://github.com/yamanori99/GameTCPopulationRD.jl#v1.0.0
```

Either way, the package goes into the active environment (by default your global environment, `@v1.13`). Check that it loads:

```julia-repl
julia> using GameTCPopulationRD
```

To keep the version fixed for one piece of work (for example, to reproduce results), install it into a project environment instead. Start `julia` in your working folder, enter Pkg mode, and activate that folder before adding:

```julia-repl
pkg> activate .

pkg> add https://github.com/yamanori99/GameTCPopulationRD.jl#v1.0.0
```

This writes `Project.toml` and `Manifest.toml` in the folder. Next time, start Julia there with `julia --project=.` to use the same versions.

## Basic use

```julia
using GameTCPopulationRD

payoff = [4.0 4.0 4.0; 5.0 5.0 0.0; 6.0 0.0 0.0]  # L, M, H in the Nash demand game
game = TwoPopulationGame(["L", "M", "H"], ["L", "M", "H"], payoff, payoff, payoff, payoff)

config = SimulationConfig(
    num_time_steps = 5_000,
    populationA_ratio = 0.3,
    polymorphism_threshold = 0.05,
    game = game,
    initial_state = DirichletSource(game; num_initializations = 10_000, random_seed = 42),
)

result = run_simulation(config)
result.outcomes  # Dict: (surviving in A, surviving in B) => number of starts
```

The four payoff matrices are the row player's payoffs for A vs A, A vs B,
B vs B and B vs A. Other ways to choose starting points are
`SimplexLatticeSweep`, `SimplexLatticeSample`, `ExponentialSource` and
`with_constraint`; see their docstrings.

## Demo

The demo needs a clone of the repository:

```bash
git clone https://github.com/yamanori99/GameTCPopulationRD.jl.git
cd GameTCPopulationRD.jl
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

```bash
julia --project=. demo.jl                                # in-group and out-group, Dirichlet starts
julia --project=. demo.jl single_population dirichlet
julia --project=. demo.jl outgroup_only lattice_sample
```

[demo.jl](demo.jl) lists all setups.

## Tests

```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```

## References

1. Bruner, J. P. (2019). Minority (dis)advantage in population games. *Synthese*, 196(1), 413–427. <https://doi.org/10.1007/s11229-017-1487-8>
2. Cochran, C., & O'Connor, C. (2019). Inequality and inequity in the emergence of conventions. *Politics, Philosophy & Economics*, 18(3), 264–281. <https://doi.org/10.1177/1470594X19828371>
3. O'Connor, C. (2019). *The Origins of Unfairness: Social Categories and Cultural Evolution*. Oxford University Press. <https://doi.org/10.1093/oso/9780190876043.001.0001>

## License

[MIT License](LICENSE). Author: YAMAMOTO, Takanori.

AI coding agents assisted with tests, CI and formatting.
