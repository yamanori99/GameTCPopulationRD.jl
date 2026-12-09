# Initial-state sources for run_simulation: ways of picking each initialization's
# starting strategy frequencies in both populations.
#
# Every concrete source carries `num_initializations` and `random_seed`
# (`nothing` when randomness is unused). Call `source(i)` for initialization
# index `i` in `1:num_initializations`. Replay with `initial_state(source, i)`.

using Random
using Distributions: Dirichlet

# ---------------------------------------------------------------------------
# Types and interface
# ---------------------------------------------------------------------------

"""
    InitialStateSource

Supertype of `DirichletSource`, `ExponentialSource`, and
`SimplexLatticeSource` (constructed via `SimplexLatticeSweep` or
`SimplexLatticeSample`).

Every subtype stores `num_initializations` and `random_seed`. Random sources
(`DirichletSource`, `ExponentialSource`, and `SimplexLatticeSource` with
`mode == :sample`) draw from `Random.Xoshiro(UInt64[random_seed, i])` (SHA-256
hashed, so every `(random_seed, i)` pair gets an independent stream) when called as
`source(i)`; `SimplexLatticeSource` with `mode == :sweep` ignores
`random_seed` and maps `i` deterministically to a lattice pair.

Pass a recorded source in `SimulationResult.config.initial_state` to reproduce
random draws. `record_initial_state` fills in `random_seed` when it was
`nothing` at construction time.
"""
abstract type InitialStateSource end

const StrategyFrequencies = Vector{Float64}
const InitialFrequencies = Tuple{StrategyFrequencies, StrategyFrequencies}

"""
    initial_state(source, i) -> (frequencies_A, frequencies_B)

Starting frequencies for initialization `i` (`1 <= i <= source.num_initializations`),
using the same convention as `run_simulation`.
"""
function initial_state(source::InitialStateSource, i::Int)
    return source(i)
end

"""
    record_initial_state(source) -> InitialStateSource

Return a copy of `source` with `random_seed` filled in when the source uses
randomness and the field was `nothing`. Lattice sources are returned unchanged.
"""
function record_initial_state end

# ---------------------------------------------------------------------------
# Shared internals
# ---------------------------------------------------------------------------

function _validate_num_initializations(num_initializations::Int)
    if num_initializations < 0
        throw(ArgumentError("num_initializations must be >= 0"))
    end
    return num_initializations
end

function _population_sizes(game::TwoPopulationGame)
    n_A = length(game.strategy_labels_A)
    n_B = length(game.strategy_labels_B)
    return n_A, n_B
end

function _draw_or_keep_seed(seed::Union{Int, Nothing})
    if seed === nothing
        return rand(1:typemax(Int))
    end
    return seed
end

function _require_recorded_seed(seed::Union{Int, Nothing}, label::AbstractString)
    if seed === nothing
        throw(
            ArgumentError(
                "$label.random_seed is nothing; call record_initial_state first",
            )
        )
    end
    return seed
end

function _initial_state_rng(seed::Int, i::Int)
    # Seed with the (seed, i) pair; Random hashes the vector with SHA-256, so
    # distinct pairs give independent streams (unlike `seed + i`, where
    # (s, i + 1) and (s + 1, i) collide).
    return Random.Xoshiro(UInt64[reinterpret(UInt64, seed), reinterpret(UInt64, i)])
end

# ---------------------------------------------------------------------------
# DirichletSource
# ---------------------------------------------------------------------------

"""
    DirichletSource(game; num_initializations, alpha = nothing, random_seed = nothing)

Draw each initialization's starting frequencies independently from
`Dirichlet(n, alpha)` in each population. `alpha = nothing` means uniform
concentration (`alpha = 1.0` internally).

`random_seed = nothing` draws and records a seed on the first
`record_initial_state` / `run_simulation` call.

To constrain draws (e.g. a strategy's frequency above or below some bound),
use [`with_constraint`](@ref).
"""
struct DirichletSource{D <: Dirichlet} <: InitialStateSource
    num_initializations::Int
    random_seed::Union{Int, Nothing}
    alpha::Float64
    distribution_A::D
    distribution_B::D
end

function DirichletSource(
        game::TwoPopulationGame;
        num_initializations::Int,
        alpha::Union{Float64, Nothing} = nothing,
        random_seed::Union{Int, Nothing} = nothing
    )
    _validate_num_initializations(num_initializations)
    if alpha === nothing
        alpha = 1.0
    end
    n_A, n_B = _population_sizes(game)
    return DirichletSource(
        num_initializations,
        random_seed,
        alpha,
        Dirichlet(n_A, alpha),
        Dirichlet(n_B, alpha),
    )
end

function record_initial_state(source::DirichletSource)
    seed = _draw_or_keep_seed(source.random_seed)
    return DirichletSource(
        source.num_initializations,
        seed,
        source.alpha,
        source.distribution_A,
        source.distribution_B,
    )
end

function (source::DirichletSource)(i::Int)::InitialFrequencies
    seed = _require_recorded_seed(source.random_seed, "DirichletSource")
    rng = _initial_state_rng(seed, i)
    frequencies_A = rand(rng, source.distribution_A)
    frequencies_B = rand(rng, source.distribution_B)
    return frequencies_A, frequencies_B
end

# ---------------------------------------------------------------------------
# ExponentialSource
# ---------------------------------------------------------------------------

"""
    ExponentialSource(game; num_initializations, random_seed = nothing)

Draw each initialization's starting frequencies by exponential-then-normalize
(Cochran & O'Connor, 2019): `z = -log.(1 .- rand(n)); z ./ sum(z)`. Distributionally
equivalent to `Dirichlet(n, 1)`, but a different RNG path.

`random_seed = nothing` draws and records a seed on the first
`record_initial_state` / `run_simulation` call.
"""
struct ExponentialSource <: InitialStateSource
    num_initializations::Int
    random_seed::Union{Int, Nothing}
    n_A::Int
    n_B::Int
end

function ExponentialSource(
        game::TwoPopulationGame;
        num_initializations::Int,
        random_seed::Union{Int, Nothing} = nothing
    )
    _validate_num_initializations(num_initializations)
    n_A, n_B = _population_sizes(game)
    return ExponentialSource(num_initializations, random_seed, n_A, n_B)
end

function record_initial_state(source::ExponentialSource)
    seed = _draw_or_keep_seed(source.random_seed)
    return ExponentialSource(
        source.num_initializations,
        seed,
        source.n_A,
        source.n_B,
    )
end

function _exponential_frequencies(rng::AbstractRNG, n::Int)
    # `rand` lies in [0, 1); use 1 - u so that a draw of 0 cannot give Inf.
    z = -log.(1 .- rand(rng, n))
    total = sum(z)
    return z ./ total
end

function (source::ExponentialSource)(i::Int)::InitialFrequencies
    seed = _require_recorded_seed(source.random_seed, "ExponentialSource")
    rng = _initial_state_rng(seed, i)
    frequencies_A = _exponential_frequencies(rng, source.n_A)
    frequencies_B = _exponential_frequencies(rng, source.n_B)
    return frequencies_A, frequencies_B
end

# ---------------------------------------------------------------------------
# Simplex lattice mesh
# ---------------------------------------------------------------------------

"""
    simplex_lattice_size(n, k) -> Int

Number of `k`-resolution lattice points on the `(n-1)`-simplex
(`C(k + n - 1, n - 1)` compositions).
"""
function simplex_lattice_size(n::Int, k::Int)
    return binomial(k + n - 1, n - 1)
end

# Enumerate compositions of `k` into `n` nonnegative parts (points of the
# simplex lattice scaled by `1/k`), first coordinate varying slowest.
#
# Walks the same search tree a recursive backtracker would, but with an
# explicit stack instead of function-call recursion: each stack frame holds
# the depth it belongs to, the budget remaining to distribute among the
# deeper coordinates, and the next candidate value to try at that depth.
function simplex_lattice_points(n::Int, k::Int)
    if n < 1
        throw(ArgumentError("n must be >= 1"))
    end

    points = Vector{Float64}[]
    counts = Vector{Int}(undef, n)

    depths = [1]
    remainings = [k]
    candidates = [0]

    while !isempty(depths)
        depth = depths[end]
        remaining = remainings[end]
        candidate = candidates[end]

        if depth == n
            counts[depth] = remaining
            push!(points, counts ./ k)
            pop!(depths)
            pop!(remainings)
            pop!(candidates)
        elseif candidate > remaining
            pop!(depths)
            pop!(remainings)
            pop!(candidates)
        else
            counts[depth] = candidate
            candidates[end] = candidate + 1
            push!(depths, depth + 1)
            push!(remainings, remaining - candidate)
            push!(candidates, 0)
        end
    end

    return points
end

function _simplex_lattices(game::TwoPopulationGame, k::Int)
    n_A, n_B = _population_sizes(game)
    lattice_A = simplex_lattice_points(n_A, k)
    lattice_B = simplex_lattice_points(n_B, k)
    return lattice_A, lattice_B
end

# Uniform random composition of `k` into `n` parts, returned as frequencies.
# Uses stars-and-bars (not sequential allocation, which is biased).
function random_simplex_lattice_point(n::Int, k::Int, rng::AbstractRNG)
    if n < 1
        throw(ArgumentError("n must be >= 1"))
    end
    if n == 1
        return [1.0]
    end

    cuts = sort!(randperm(rng, k + n - 1)[1:(n - 1)])
    counts = Vector{Int}(undef, n)
    prev = 0
    for i in 1:(n - 1)
        counts[i] = cuts[i] - prev - 1
        prev = cuts[i]
    end
    counts[n] = (k + n - 1) - prev
    return counts ./ k
end

# ---------------------------------------------------------------------------
# SimplexLatticeSource
# ---------------------------------------------------------------------------

"""
    SimplexLatticeSource

Backing type for `SimplexLatticeSweep` and `SimplexLatticeSample`: both draw
from the same `k`-resolution simplex lattice mesh, and differ only in
`mode` (`:sweep` enumerates every lattice point exactly once; `:sample` draws
lattice points independently at random). `lattice_A`/`lattice_B` hold the
materialized lattices in `:sweep` mode and are `nothing` in `:sample` mode
(points are generated on demand instead).
"""
struct SimplexLatticeSource <: InitialStateSource
    num_initializations::Int
    random_seed::Union{Int, Nothing}
    k::Int
    mode::Symbol
    n_A::Int
    n_B::Int
    lattice_A::Union{Vector{Vector{Float64}}, Nothing}
    lattice_B::Union{Vector{Vector{Float64}}, Nothing}
end

"""
    SimplexLatticeSweep(game, k) -> SimplexLatticeSource

Sweep every point of the cartesian product of both populations' simplex
lattices at resolution `k`: frequency vectors whose coordinates are multiples
of `1/k`. `num_initializations` is the product of both lattice sizes;
`random_seed` is always `nothing`. Returns a `SimplexLatticeSource` with
`mode == :sweep`.

Point order within each lattice: compositions of `k` into `n` parts,
enumerated with the first coordinate varying slowest. Runs walk the cartesian
product with population B cycling fastest:
`i, j = divrem(init - 1, length(lattice_B)); i += 1; j += 1`.
"""
function SimplexLatticeSweep(game::TwoPopulationGame, k::Int)
    if k < 1
        throw(ArgumentError("k must be >= 1"))
    end

    lattice_A, lattice_B = _simplex_lattices(game, k)
    n_A, n_B = _population_sizes(game)
    num_initializations = length(lattice_A) * length(lattice_B)
    return SimplexLatticeSource(
        num_initializations,
        nothing,
        k,
        :sweep,
        n_A,
        n_B,
        lattice_A,
        lattice_B,
    )
end

"""
    SimplexLatticeSample(game, k; num_initializations, random_seed = nothing) -> SimplexLatticeSource

Draw each initialization independently from the `k`-resolution simplex
lattice (the same mesh as `SimplexLatticeSweep`): pick a random lattice point
in A and a random lattice point in B. `num_initializations` is arbitrary.
Lattice points are generated on demand (the full mesh is not enumerated).
Returns a `SimplexLatticeSource` with `mode == :sample`.

Use `SimplexLatticeSweep` for the full cartesian product; use this
constructor when the mesh is fine (large `k`) but a full sweep is too costly.

`random_seed = nothing` draws and records a seed on the first
`record_initial_state` / `run_simulation` call.
"""
function SimplexLatticeSample(
        game::TwoPopulationGame, k::Int;
        num_initializations::Int,
        random_seed::Union{Int, Nothing} = nothing
    )
    if k < 1
        throw(ArgumentError("k must be >= 1"))
    end
    _validate_num_initializations(num_initializations)

    n_A, n_B = _population_sizes(game)
    return SimplexLatticeSource(
        num_initializations,
        random_seed,
        k,
        :sample,
        n_A,
        n_B,
        nothing,
        nothing,
    )
end

function record_initial_state(source::SimplexLatticeSource)
    if source.mode == :sweep
        return source
    end
    return _record_simplex_lattice_sample(source)
end

function _record_simplex_lattice_sample(source::SimplexLatticeSource)
    seed = _draw_or_keep_seed(source.random_seed)
    return SimplexLatticeSource(
        source.num_initializations,
        seed,
        source.k,
        source.mode,
        source.n_A,
        source.n_B,
        source.lattice_A,
        source.lattice_B,
    )
end

function (source::SimplexLatticeSource)(i::Int)::InitialFrequencies
    if source.mode == :sweep
        # Type-assert past the Union{..., Nothing} field type: lattice_A/lattice_B
        # are always materialized (non-nothing) when mode == :sweep.
        lattice_A = source.lattice_A::Vector{Vector{Float64}}
        lattice_B = source.lattice_B::Vector{Vector{Float64}}
        row, col = divrem(i - 1, length(lattice_B))
        return lattice_A[row + 1], lattice_B[col + 1]
    end

    seed = _require_recorded_seed(source.random_seed, "SimplexLatticeSource(mode=:sample)")
    rng = _initial_state_rng(seed, i)
    frequencies_A = random_simplex_lattice_point(source.n_A, source.k, rng)
    frequencies_B = random_simplex_lattice_point(source.n_B, source.k, rng)
    return frequencies_A, frequencies_B
end

# ---------------------------------------------------------------------------
# RejectionSource and with_constraint
# ---------------------------------------------------------------------------

"""
    RejectionSource(inner; predicate, max_tries)
    RejectionSource(predicate, inner; max_tries)

Wrap a random `InitialStateSource` (`DirichletSource`, `ExponentialSource`, or
`SimplexLatticeSource` with `mode == :sample`) and keep re-drawing from
`inner` until `predicate(frequencies_A, frequencies_B)` is `true`. The second
form supports `do`-block syntax:

```julia
initial_state = RejectionSource(DirichletSource(game; ...); max_tries = 10_000) do frequencies_A, frequencies_B
    frequencies_A[1] < 0.5 && frequencies_B[1] < 0.5
end
```

Each attempt calls `inner` at a distinct index, offset by
`inner.num_initializations` per attempt, so attempts are independent draws
from `inner`'s stream; accepted draws are exact samples from `inner`'s
distribution conditioned on the predicate (standard rejection sampling).

Not meaningful for `SimplexLatticeSource` with `mode == :sweep`; pre-filter
the lattice instead.

Throws an error if the predicate is not satisfied within `max_tries`
attempts for a given initialization.
"""
struct RejectionSource{S <: InitialStateSource, F <: Function} <: InitialStateSource
    inner::S
    predicate::F
    max_tries::Int
end

function RejectionSource(
        inner::InitialStateSource;
        predicate::Function,
        max_tries::Int
    )
    if max_tries < 1
        throw(ArgumentError("max_tries must be >= 1"))
    end
    return RejectionSource(inner, predicate, max_tries)
end

function RejectionSource(predicate::Function, inner::InitialStateSource; max_tries::Int)
    return RejectionSource(inner; predicate = predicate, max_tries = max_tries)
end

# Delegate everything but our own fields to `inner`, so `source.num_initializations`
# and `source.random_seed` behave the same as for an unwrapped source.
function Base.getproperty(source::RejectionSource, name::Symbol)
    if name === :inner || name === :predicate || name === :max_tries
        return getfield(source, name)
    end
    inner = getfield(source, :inner)
    return getproperty(inner, name)
end

function record_initial_state(source::RejectionSource)
    return RejectionSource(
        record_initial_state(source.inner),
        source.predicate,
        source.max_tries,
    )
end

function (source::RejectionSource)(i::Int)::InitialFrequencies
    n = source.inner.num_initializations
    for attempt in 0:(source.max_tries - 1)
        frequencies_A, frequencies_B = source.inner(i + attempt * n)
        if source.predicate(frequencies_A, frequencies_B)
            return frequencies_A, frequencies_B
        end
    end
    error(
        "RejectionSource: predicate not satisfied within $(source.max_tries) " *
            "tries (initialization $i)",
    )
end

"""
    with_constraint(source, predicate, max_tries)
    with_constraint(source; predicate, max_tries)
    with_constraint(predicate, source, max_tries)
    with_constraint(predicate, source; max_tries)

Attach a constraint to a random `InitialStateSource` (`DirichletSource`,
`ExponentialSource`, or `SimplexLatticeSource` with `mode == :sample`) by
rejection sampling until `predicate(frequencies_A, frequencies_B)` is `true`:

```julia
function lh_initial_constraint(frequencies_A, frequencies_B)
    frequencies_A[1] < 0.5 && frequencies_B[1] < 0.5
end

source = DirichletSource(game; num_initializations = 10_000, random_seed = 42)
initial_state = with_constraint(source, lh_initial_constraint, 10_000)
```

The third form supports optional `do`-block syntax. See [`RejectionSource`](@ref)
for implementation details.

Not meaningful for `SimplexLatticeSource` with `mode == :sweep`; pre-filter
the lattice instead.
"""
function with_constraint(source::InitialStateSource, predicate::Function, max_tries::Int)
    return RejectionSource(source; predicate = predicate, max_tries = max_tries)
end

function with_constraint(source::InitialStateSource; predicate::Function, max_tries::Int)
    return with_constraint(source, predicate, max_tries)
end

function with_constraint(predicate::Function, source::InitialStateSource, max_tries::Int)
    return with_constraint(source, predicate, max_tries)
end

function with_constraint(predicate::Function, source::InitialStateSource; max_tries::Int)
    return with_constraint(source, predicate, max_tries)
end
