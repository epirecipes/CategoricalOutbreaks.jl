# Unicode operators for categorical outbreak aggregation.

import Catlab: ⊗

"""
    ll ↓ scale
    bucketed ↓ scale

Coarsen a line list to a scale, or coarsen an existing temporal bucketing.
"""
(↓)(ll::LineListACSetWrapper, scale::TemporalScale) = aggregate(ll, scale)
(↓)(ll::LineListACSetWrapper, scale::CategoricalScale) = aggregate(ll, scale)
(↓)(ll::LineListACSetWrapper, ps::ProductScale) = aggregate(ll, ps)
(↓)(b::BucketedCases, scale::TemporalScale) = coarsen(b, scale)

"""
    ♯(bucketed)
    ♯(ll, scale)

Decategorify by counting fibers. The one-argument form counts an existing
[`BucketedCases`](@ref); the two-argument form aggregates then counts.
"""
♯(b::BucketedCases) = decategorify(b)
♯(ll::LineListACSetWrapper, scale::TemporalScale) = decategorify(aggregate(ll, scale))
♯(ll::LineListACSetWrapper, scale::CategoricalScale) = decategorify(aggregate(ll, scale))
♯(ll::LineListACSetWrapper, ps::ProductScale) = decategorify(aggregate(ll, ps))

"""
    scale1 ⊗ scale2

Tensor product of temporal and categorical scales for stratified aggregation.
"""
(⊗)(a::TemporalScale, b::CategoricalScale) =
    ProductScale(Union{TemporalScale,CategoricalScale}[a, b])
(⊗)(a::CategoricalScale, b::TemporalScale) =
    ProductScale(Union{TemporalScale,CategoricalScale}[a, b])
(⊗)(a::TemporalScale, b::TemporalScale) =
    ProductScale(Union{TemporalScale,CategoricalScale}[a, b])
(⊗)(a::CategoricalScale, b::CategoricalScale) =
    ProductScale(Union{TemporalScale,CategoricalScale}[a, b])
(⊗)(p::ProductScale, s::Union{TemporalScale,CategoricalScale}) =
    ProductScale(vcat(p.scales, [s]))
(⊗)(s::Union{TemporalScale,CategoricalScale}, p::ProductScale) =
    ProductScale(vcat([s], p.scales))
