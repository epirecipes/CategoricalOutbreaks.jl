# Fiber-preserving categorical aggregation.

using Catlab: FinSet, FinFunction

const _TEMPORAL_SCALE_RANKS = Dict(:day => 1, :week => 2, :month => 3, :year => 4)

_sort_token(x::Date) = (0, Dates.value(x))
_sort_token(x::Real) = (1, Float64(x))
_sort_token(x::AbstractString) = (2, String(x))
_sort_token(::Missing) = (3, "")
_sort_token(x) = (4, string(x))
_bin_sort_key(x::Tuple) = tuple((_sort_token(v) for v in x)...)
_bin_sort_key(x) = _sort_token(x)
_sorted_unique_bins(values) = sort(collect(unique(values)); by=_bin_sort_key)

function _bin_vector(values)
    unique_bins = _sorted_unique_bins(values)
    bin_index = Dict(b => i for (i, b) in enumerate(unique_bins))
    bin_vec = [bin_index[b] for b in values]
    return unique_bins, bin_vec
end

function _check_categorical_column(ll::LineListACSetWrapper, scale::CategoricalScale)
    scale.col in propertynames(ll.df) || error("Column :$(scale.col) not found")
    return nothing
end

function _check_coarsening(old_scale::TemporalScale, new_scale::TemporalScale)
    old_rank = get(_TEMPORAL_SCALE_RANKS, old_scale.name, nothing)
    new_rank = get(_TEMPORAL_SCALE_RANKS, new_scale.name, nothing)
    isnothing(old_rank) && error("Cannot coarsen from unknown temporal scale :$(old_scale.name)")
    isnothing(new_rank) && error("Cannot coarsen to unknown temporal scale :$(new_scale.name)")
    new_rank >= old_rank || error("Cannot coarsen from :$(old_scale.name) to finer scale :$(new_scale.name)")
    return nothing
end

"""
    aggregate(ll::LineListACSetWrapper, scale::TemporalScale; by=nothing)

Aggregate a line list by temporal scale while preserving categorical fibers.
The returned [`BucketedCases`](@ref) knows which case rows belong to each bin.
"""
function aggregate(ll::LineListACSetWrapper, scale::TemporalScale;
                   by::Union{Symbol,Nothing}=nothing)
    dates = ll.df[!, ll.onset_col]
    n = length(dates)

    if isnothing(by)
        binned = scale.bin_func.(dates)
        unique_bins, bin_vec = _bin_vector(binned)

        bin_map = FinFunction(bin_vec, FinSet(n), FinSet(length(unique_bins)))
        return BucketedCases(bin_map, unique_bins, ll.df,
                             Union{TemporalScale,CategoricalScale}[scale])
    else
        by in propertynames(ll.df) || error("Column :$by not found")
        binned_time = scale.bin_func.(dates)
        strata = ll.df[!, by]
        product_bins = collect(zip(binned_time, strata))
        unique_bins, bin_vec = _bin_vector(product_bins)

        bin_map = FinFunction(bin_vec, FinSet(n), FinSet(length(unique_bins)))
        scales = Union{TemporalScale,CategoricalScale}[scale, CategoricalScale(by)]
        return BucketedCases(bin_map, unique_bins, ll.df, scales)
    end
end

"""
    aggregate(ll::LineListACSetWrapper, scale::CategoricalScale)

Aggregate a line list by one categorical scale while preserving categorical
fibers.
"""
function aggregate(ll::LineListACSetWrapper, scale::CategoricalScale)
    _check_categorical_column(ll, scale)
    strata = ll.df[!, scale.col]
    n = length(strata)
    unique_bins, bin_vec = _bin_vector(strata)
    bin_map = FinFunction(bin_vec, FinSet(n), FinSet(length(unique_bins)))
    return BucketedCases(bin_map, unique_bins, ll.df,
                         Union{TemporalScale,CategoricalScale}[scale])
end

"""
    aggregate(ll::LineListACSetWrapper, scale::ProductScale)

Aggregate a line list by a product of temporal and categorical scales.
"""
function aggregate(ll::LineListACSetWrapper, ps::ProductScale)
    dates = ll.df[!, ll.onset_col]
    n = length(dates)

    components = map(ps.scales) do s
        if s isa TemporalScale
            s.bin_func.(dates)
        else
            _check_categorical_column(ll, s)
            ll.df[!, s.col]
        end
    end

    product_bins = collect(zip(components...))
    unique_bins, bin_vec = _bin_vector(product_bins)

    bin_map = FinFunction(bin_vec, FinSet(n), FinSet(length(unique_bins)))
    return BucketedCases(bin_map, unique_bins, ll.df, ps.scales)
end

"""
    decategorify(bucketed::BucketedCases) -> DataFrame

Apply cardinality to each fiber, replacing the case rows in each bucket with a
count. This is the information-losing step of aggregation.
"""
function decategorify(b::BucketedCases)
    n_bins = length(b.bins)
    counts = zeros(Int, n_bins)
    bin_vec = collect(b.bin_map)
    for idx in bin_vec
        counts[idx] += 1
    end

    if length(b.scales) == 1 && b.scales[1] isa TemporalScale
        return DataFrame(; b.scales[1].name => b.bins, count=counts)
    elseif length(b.scales) == 1 && b.scales[1] isa CategoricalScale
        return DataFrame(; b.scales[1].col => b.bins, count=counts)
    else
        cols = Pair{Symbol,Vector}[]
        for (i, s) in enumerate(b.scales)
            col_name = s isa TemporalScale ? s.name : s.col
            vals = [bin[i] for bin in b.bins]
            push!(cols, col_name => vals)
        end
        push!(cols, :count => counts)
        return DataFrame(cols...)
    end
end

"""
    fibers(bucketed::BucketedCases) -> Vector{DataFrame}

Return the categorical fibers: for each bucket, the case rows assigned to it.
"""
function fibers(b::BucketedCases)
    n_bins = length(b.bins)
    bin_vec = collect(b.bin_map)
    result = Vector{DataFrame}(undef, n_bins)
    for i in 1:n_bins
        case_indices = findall(==(i), bin_vec)
        result[i] = b.cases[case_indices, :]
    end
    return result
end

"""
    coarsen(bucketed::BucketedCases, new_scale::TemporalScale) -> BucketedCases

Compose a previous temporal bucketing with a coarser temporal scale without
re-accessing the raw line list.
"""
function coarsen(b::BucketedCases, new_scale::TemporalScale)
    t_idx = findfirst(s -> s isa TemporalScale, b.scales)
    isnothing(t_idx) && error("Cannot coarsen: no temporal scale in current bucketing")
    _check_coarsening(b.scales[t_idx], new_scale)

    old_temporal_bins = if length(b.scales) == 1
        b.bins
    else
        [bin[t_idx] for bin in b.bins]
    end

    new_temporal_bins = new_scale.bin_func.(old_temporal_bins)
    new_binned = if length(b.scales) == 1
        new_temporal_bins
    else
        [ntuple(j -> j == t_idx ? new_temporal_bins[i] : b.bins[i][j], length(b.scales))
         for i in eachindex(b.bins)]
    end
    unique_new_bins = _sorted_unique_bins(new_binned)
    new_bin_index = Dict(nb => i for (i, nb) in enumerate(unique_new_bins))
    coarsen_vec = [new_bin_index[new_binned[i]] for i in eachindex(new_binned)]

    old_vec = collect(b.bin_map)
    composed_vec = [coarsen_vec[old_vec[i]] for i in eachindex(old_vec)]
    composed_map = FinFunction(composed_vec, FinSet(length(old_vec)), FinSet(length(unique_new_bins)))

    new_scales = copy(b.scales)
    new_scales[t_idx] = new_scale

    return BucketedCases(composed_map, unique_new_bins, b.cases, new_scales)
end
