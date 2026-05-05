"""
    TemporalScale

Temporal aggregation resolution such as [`Day`](@ref), [`Week`](@ref),
[`Month`](@ref), or [`Year`](@ref). Each scale stores a binning map from an
event date to the representative date of its bucket.
"""
struct TemporalScale
    name::Symbol
    bin_func::Function
end

"""
    CategoricalScale(col::Symbol)

Stratification by a categorical line-list column, such as a district, class, sex,
age group, or arbitrary stratum.
"""
struct CategoricalScale
    col::Symbol
end

"""
    ProductScale

Tensor product of temporal and categorical scales for joint stratification.
Construct product scales with `⊗`, for example `Week ⊗ Class(:class)`.
"""
struct ProductScale
    scales::Vector{Union{TemporalScale,CategoricalScale}}
end

"""
    BucketedCases

Result of categorical aggregation before decategorification. `bin_map` records a
Catlab `FinFunction` from cases to bins, while `cases` preserves the original
case-level rows so fibers remain inspectable.
"""
struct BucketedCases{F}
    bin_map::F
    bins::Vector
    cases::DataFrame
    scales::Vector{Union{TemporalScale,CategoricalScale}}
end

"""
    LineListACSetWrapper

Wraps a Catlab ACSet instance together with the source `DataFrame` and the column
metadata needed for ergonomic categorical aggregation.
"""
struct LineListACSetWrapper{A}
    acset::A
    df::DataFrame
    onset_col::Symbol
    strata_cols::Vector{Symbol}
end

function Base.show(io::IO, ll::LineListACSetWrapper)
    n = nrow(ll.df)
    print(io, "LineListACSet($(n) cases, onset=:$(ll.onset_col)")
    isempty(ll.strata_cols) || print(io, ", strata=$(ll.strata_cols)")
    print(io, ")")
end

function Base.show(io::IO, b::BucketedCases)
    nc = nrow(b.cases)
    nb = length(b.bins)
    labels = [s isa TemporalScale ? string(s.name) : string(s.col) for s in b.scales]
    print(io, "BucketedCases($(nc) cases -> $(nb) bins, by=$(join(labels, " x ")))")
end

Base.show(io::IO, s::TemporalScale) = print(io, "TemporalScale(:$(s.name))")
Base.show(io::IO, s::CategoricalScale) = print(io, "CategoricalScale(:$(s.col))")
function Base.show(io::IO, p::ProductScale)
    labels = [s isa TemporalScale ? string(s.name) : string(s.col) for s in p.scales]
    print(io, join(labels, " x "))
end

const Day = TemporalScale(:day, identity)
const Week = TemporalScale(:week, d -> Dates.firstdayofweek(d))
const Month = TemporalScale(:month, d -> Date(Dates.year(d), Dates.month(d), 1))
const Year = TemporalScale(:year, d -> Date(Dates.year(d), 1, 1))

"""Create a [`CategoricalScale`](@ref) for school, care center, or hospital class."""
Class(col::Symbol) = CategoricalScale(col)

"""Create a [`CategoricalScale`](@ref) for geographic district."""
District(col::Symbol) = CategoricalScale(col)

"""Create a [`CategoricalScale`](@ref) for an arbitrary stratification column."""
Stratum(col::Symbol) = CategoricalScale(col)

"""
    aggregate_by(scale) -> Function
    aggregate_by(scale, by) -> Function

Curried form of [`aggregate`](@ref) for pipe-style workflows.
"""
aggregate_by(scale) = ll -> aggregate(ll, scale)
aggregate_by(scale, by) = ll -> aggregate(ll, scale; by=by)
