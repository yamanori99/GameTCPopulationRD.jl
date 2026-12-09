# One replicator-dynamics step for a two-population game. Included from
# GameTCPopulationRD.jl after game.jl.

# Encounter weights for in-group vs out-group payoffs (default: random mixing).
#   w_A^in = p_A,  w_A^out = p_B     w_B^in = p_B,  w_B^out = p_A
# Optional positive assortment (Bruner 2019 §4.1 / Skyrms 1996), assortment = e > 0:
#   w_A^in = p_A + e·p_B,  w_A^out = (1-e)·p_B
#   w_B^in = p_B + e·p_A,  w_B^out = (1-e)·p_A
#
# After multiplying by expected payoffs, each population is rescaled to sum 1.
# A total of exactly zero is a supported state, not an error: the population's
# frequencies are left at zero and stay frozen there (the single-population
# mode relies on this, since its dummy population B always earns zero, and so
# do lattice starts at simplex vertices where every encounter pays zero).
# A negative or NaN total can only come from invalid inputs and throws a
# DomainError.
function _check_total_frequency(total::Real, population::String)
    (total >= 0) || throw(
        DomainError(
            total,
            "sum of updated frequencies in population $population must be " *
                "non-negative and not NaN",
        ),
    )
    return nothing
end

function replicator_step!(
        frequencies_A, frequencies_B, expected_payoff_A, expected_payoff_B,
        payoff_AA, payoff_AB, payoff_BB, payoff_BA,
        populationA_ratio, populationB_ratio;
        assortment = 0.0
    )
    num_strategies_A = length(frequencies_A)
    num_strategies_B = length(frequencies_B)

    e = assortment
    pA, pB = populationA_ratio, populationB_ratio
    if e == 0.0
        # Random mixing: encounter weight equals each population's share.
        ingroup_weight_A, outgroup_weight_A = pA, pB
        ingroup_weight_B, outgroup_weight_B = pB, pA
    else
        # Positive assortment: own-group encounters get an extra e·(other share);
        # out-group encounters are scaled down by (1-e) accordingly.
        ingroup_weight_A, outgroup_weight_A = pA + e * pB, (1 - e) * pB
        ingroup_weight_B, outgroup_weight_B = pB + e * pA, (1 - e) * pA
    end

    fill!(expected_payoff_A, 0.0)
    fill!(expected_payoff_B, 0.0)

    # Expected payoff for each strategy, weighting in-group vs out-group
    # encounters by the weights above.
    for i in 1:num_strategies_A
        ingroup_payoff_A = 0.0
        outgroup_payoff_A = 0.0
        for j in 1:num_strategies_A
            ingroup_payoff_A += payoff_AA[i, j] * frequencies_A[j]
        end
        for j in 1:num_strategies_B
            outgroup_payoff_A += payoff_AB[i, j] * frequencies_B[j]
        end
        expected_payoff_A[i] = ingroup_weight_A * ingroup_payoff_A + outgroup_weight_A * outgroup_payoff_A
    end
    for i in 1:num_strategies_B
        ingroup_payoff_B = 0.0
        outgroup_payoff_B = 0.0
        for j in 1:num_strategies_B
            ingroup_payoff_B += payoff_BB[i, j] * frequencies_B[j]
        end
        for j in 1:num_strategies_A
            outgroup_payoff_B += payoff_BA[i, j] * frequencies_A[j]
        end
        expected_payoff_B[i] = ingroup_weight_B * ingroup_payoff_B + outgroup_weight_B * outgroup_payoff_B
    end

    # Replicator update (multiply by expected payoff, rescale to sum 1).
    total_frequency_A = 0.0
    for i in 1:num_strategies_A
        frequencies_A[i] *= expected_payoff_A[i]
        total_frequency_A += frequencies_A[i]
    end
    _check_total_frequency(total_frequency_A, "A")
    if total_frequency_A > 0
        for i in 1:num_strategies_A
            frequencies_A[i] /= total_frequency_A
        end
    end

    total_frequency_B = 0.0
    for i in 1:num_strategies_B
        frequencies_B[i] *= expected_payoff_B[i]
        total_frequency_B += frequencies_B[i]
    end
    _check_total_frequency(total_frequency_B, "B")
    if total_frequency_B > 0
        for i in 1:num_strategies_B
            frequencies_B[i] /= total_frequency_B
        end
    end

    return nothing
end
