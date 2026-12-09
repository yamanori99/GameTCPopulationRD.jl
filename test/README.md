# Tests

Run from the project root (`GameTCPopulationRD.jl/`).

## Commands

```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```

Optional static analysis with [JET.jl](https://github.com/aviatesk/JET.jl). Keep it **out of this project's** `Project.toml` / `Manifest.toml` — use your default Julia environment or a temporary one:

```bash
# once, in your default Julia environment
julia -e 'using Pkg; Pkg.add("JET")'

# from project root; dev-link this package in the default environment (once)
julia -e 'using Pkg; Pkg.develop(path=".")'

julia -e 'using JET, GameTCPopulationRD; JET.test_package(GameTCPopulationRD)'
```

`JET.test_package` runs the test suite under JET. Use it after large API changes; day-to-day work only needs `Pkg.test()`.

## Layout

[runtests.jl](runtests.jl) is the entry point: it loads [common.jl](common.jl) once, then `include`s the per-area files below. Each `test_*.jl` calls `invokelatest(Main.include, common.jl)` only when `TEST_GAME` is undefined (TestRunner on a single file), which avoids static `DuplicateInclude` warnings while keeping standalone runs working. Shared fixtures are **not** part of the public API.

To run a single area file, use a one-liner from the project root:

```bash
julia --project=. -e 'include("test/common.jl"); include("test/test_initial_state_sources.jl")'
# or: include("test/test_game.jl")
# or: include("test/test_dynamics.jl")
# or: include("test/test_simulation.jl")
# or: include("test/test_demo.jl")
```

JETLS analyzing individual `test/*.jl` files on save can still emit false `undef-global-var` / world-age noise (Julia 1.12 script semantics). Do **not** pass `test/*` to `jetls check` — the glob includes [README.md](README.md) and JETLS will try to parse it as Julia. Use explicit `.jl` paths instead:

```bash
jetls check demo.jl src/*.jl test/*.jl
# package entry + test runner only (faster):
jetls check src/GameTCPopulationRD.jl test/runtests.jl
```

## Correspondence with `src/`

| `src/` | `test/` | Notes |
|--------|---------|-------|
| `initial_state_sources.jl` | [test_initial_state_sources.jl](test_initial_state_sources.jl) | 1:1 |
| `game.jl` | [test_game.jl](test_game.jl) | 1:1 |
| `dynamics.jl` | [test_dynamics.jl](test_dynamics.jl) | 1:1 (`replicator_step!`) |
| `simulation.jl` | [test_simulation.jl](test_simulation.jl) | 1:1 |
| `demo.jl` (CLI script) | [test_demo.jl](test_demo.jl) | parser, basin helpers, `_demo_setup`, fast smoke |

## Files

- [test_game.jl](test_game.jl)
  - `TwoPopulationGame` construction and validation (`game.jl`)
- [test_dynamics.jl](test_dynamics.jl)
  - `replicator_step!` expected payoffs, zero-payoff freeze, population-ratio weighting (`dynamics.jl`)
- [test_simulation.jl](test_simulation.jl)
  - `SimulationConfig`, `run_simulation`, outcomes (`simulation.jl`)
  - demo-shaped game variants (outgroup-only, single-population, asymmetric payoffs)
  - `populationA_ratio` and `progress_callback` contracts
  - edge cases (missing `initial_state` keyword, `num_initializations = 0`, `num_time_steps = 0`)
  - 9×9 tiled demo-shaped game smoke
- [test_initial_state_sources.jl](test_initial_state_sources.jl)
  - `DirichletSource`, `ExponentialSource`, `SimplexLatticeSweep`, `SimplexLatticeSample`
  - `initial_state`, `record_initial_state`, reproducibility
- [test_demo.jl](test_demo.jl)
  - `demo.jl` CLI parsing (`_parse_demo_case`, `_demo_token`)
  - Bruner basin helpers (`_demo_bruner_basin`, …)
  - `_demo_setup` for all eleven reference cases
  - fast `run_simulation` smoke on Dirichlet- and lattice-shaped demos

## Tips

- `run_simulation` is quiet by default unless a progress callback is passed.
