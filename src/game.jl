# Two-population matrix game definition. Included from GameTCPopulationRD.jl first.

"""
    TwoPopulationGame(strategy_labels_A, strategy_labels_B,
                      payoff_AA, payoff_AB, payoff_BB, payoff_BA)

A two-population game: strategy labels and four row-player payoff matrices
(`payoff_AA`, `payoff_AB`, `payoff_BB`, `payoff_BA`). Row index = own strategy,
column index = opponent's strategy; matrix sizes follow the label counts in each
population (which need not match between A and B).

# Example

A two-player payoff table lists both players' payoffs as `(row, column)` per
cell; this constructor stores **row-player** payoffs only:

```
         X         Y
    X  (1, 1)    (0, 0)
    Y  (0, 0)    (1, 1)
```
→ row-player matrix `[1.0 0.0; 0.0 1.0]`

Each encounter type takes its own matrix (`AA`: an A player's payoff when the
opponent is in A; `AB`: A player, opponent in B; `BB`: B player, opponent in B;
`BA`: B player, opponent in A). The four need not match (identical here for brevity):

```julia
TwoPopulationGame(
    ["X", "Y"],
    ["X", "Y"],
    [1.0 0.0; 0.0 1.0],   # payoff_AA: A player, opponent in A
    [1.0 0.0; 0.0 1.0],   # payoff_AB: A player, opponent in B
    [1.0 0.0; 0.0 1.0],   # payoff_BB: B player, opponent in B
    [1.0 0.0; 0.0 1.0],   # payoff_BA: B player, opponent in A
)
```

Any two-population game can be specified this way. Type-conditioned strategy
setups for this project are in demo.jl (`julia --project=. demo.jl`).

All payoff entries must be non-negative: the discrete replicator update
multiplies strategy frequencies by expected payoffs, so negative entries break
the probability interpretation of frequencies.
"""
struct TwoPopulationGame
    strategy_labels_A::Vector{String}
    strategy_labels_B::Vector{String}
    payoff_AA::Matrix{Float64}
    payoff_AB::Matrix{Float64}
    payoff_BB::Matrix{Float64}
    payoff_BA::Matrix{Float64}

    # Inner constructor: reject negative payoffs and size mismatches before
    # any simulation runs.
    # The discrete replicator update multiplies frequencies by payoffs, so
    # negative entries would produce negative frequencies. Mismatched sizes
    # would otherwise surface later as a BoundsError deep inside the
    # simulation loop, far from the actual mistake.
    function TwoPopulationGame(
            strategy_labels_A::Vector{String},
            strategy_labels_B::Vector{String},
            payoff_AA::Matrix{Float64},
            payoff_AB::Matrix{Float64},
            payoff_BB::Matrix{Float64},
            payoff_BA::Matrix{Float64}
        )
        n_A, n_B = length(strategy_labels_A), length(strategy_labels_B)
        if size(payoff_AA) != (n_A, n_A) || size(payoff_AB) != (n_A, n_B) ||
                size(payoff_BB) != (n_B, n_B) || size(payoff_BA) != (n_B, n_A)
            throw(ArgumentError("payoff matrix sizes must match strategy counts (n_A=$n_A, n_B=$n_B)"))
        end
        if minimum(minimum, (payoff_AA, payoff_AB, payoff_BB, payoff_BA)) < 0
            throw(ArgumentError("payoff matrices must be non-negative"))
        end
        return new(strategy_labels_A, strategy_labels_B, payoff_AA, payoff_AB, payoff_BB, payoff_BA)
    end
end

function Base.show(io::IO, game::TwoPopulationGame)
    n_A = length(game.strategy_labels_A)
    n_B = length(game.strategy_labels_B)
    return print(io, "TwoPopulationGame(", n_A, " × ", n_B, " strategies)")
end
