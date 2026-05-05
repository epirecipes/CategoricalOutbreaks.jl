"""
    CategoricalOutbreaks

Catlab-based categorical representations and aggregation operations for
line-list datasets, designed to pair with `Outbreaks.jl`.

The package separates categorical structure from outbreak data loading. Load data
with `Outbreaks.jl`, then use this package to construct ACSets, preserve fibers
through aggregation, and decategorify to epidemic curves.
"""
module CategoricalOutbreaks

using Catlab
using DataFrames
using Dates
using Outbreaks

export TemporalScale, CategoricalScale, ProductScale, BucketedCases, LineListACSetWrapper
export Day, Week, Month, Year
export Class, District, Stratum
export aggregate_by
export LineListACSet, EpiCurveACSet, aggregate, decategorify, fibers, coarsen
export LineListData, OnsetListData, StratifiedListData, EpiCurveData
export ↓, ♯, ⊗

include("schemas.jl")
include("types.jl")
include("conversion.jl")
include("aggregation.jl")
include("operators.jl")

end # module
