# DataFrame to ACSet conversion.

using Catlab: add_parts!, set_subpart!

"""
    LineListACSet(df::DataFrame; onset, location=nothing, age=nothing, outcome=nothing)

Convert a case-level line-list `DataFrame` into a categorical ACSet wrapper.

Rows with missing onset values are dropped with a warning because the onset
attribute is required for temporal aggregation. Optional attributes currently
support either `location` alone or the full set of `location`, `age`, and
`outcome`.
"""
function LineListACSet(df::DataFrame; onset::Symbol,
                       location::Union{Symbol,Nothing}=nothing,
                       age::Union{Symbol,Nothing}=nothing,
                       outcome::Union{Symbol,Nothing}=nothing)
    onset in propertynames(df) || error("Column :$onset not found in DataFrame")
    for col in (location, age, outcome)
        isnothing(col) || col in propertynames(df) || error("Column :$col not found in DataFrame")
    end
    partial_optional = any(!isnothing, (location, age, outcome)) &&
        !(isnothing(age) && isnothing(outcome)) &&
        any(isnothing, (location, age, outcome))
    partial_optional && error(
        "LineListACSet currently supports optional attributes as either " *
        "`location` only or all of `location`, `age`, and `outcome`."
    )

    valid = .!ismissing.(df[!, onset])
    dropped = count(!, valid)
    dropped == 0 || @warn "Dropped $dropped rows with missing onset dates" onset
    df_clean = df[valid, :]
    n = nrow(df_clean)
    strata_cols = Symbol[]
    onset_type = Base.nonmissingtype(eltype(df_clean[!, onset]))

    if !isnothing(location) && !isnothing(age) && !isnothing(outcome)
        acset = LineListData{onset_type,Any,Any,Any}()
        add_parts!(acset, :Case, n)
        set_subpart!(acset, :onset, collect(df_clean[!, onset]))
        set_subpart!(acset, :location, collect(df_clean[!, location]))
        set_subpart!(acset, :age, collect(df_clean[!, age]))
        set_subpart!(acset, :outcome, collect(df_clean[!, outcome]))
        strata_cols = filter(!isnothing, [location, age, outcome]) |> collect
    elseif !isnothing(location)
        acset = StratifiedListData{onset_type,Any}()
        add_parts!(acset, :Case, n)
        set_subpart!(acset, :onset, collect(df_clean[!, onset]))
        set_subpart!(acset, :stratum, collect(df_clean[!, location]))
        strata_cols = [location]
    else
        acset = OnsetListData{onset_type}()
        add_parts!(acset, :Case, n)
        set_subpart!(acset, :onset, collect(df_clean[!, onset]))
    end

    return LineListACSetWrapper(acset, df_clean, onset, strata_cols)
end

"""
    EpiCurveACSet(df::DataFrame; time, count)

Convert an aggregated epidemic curve `DataFrame` into a categorical ACSet.
"""
function EpiCurveACSet(df::DataFrame; time::Symbol, count::Symbol)
    time in propertynames(df) || error("Column :$time not found")
    count in propertynames(df) || error("Column :$count not found")

    n = nrow(df)
    acset = EpiCurveData{eltype(df[!, time]),Int}()
    add_parts!(acset, :TimeBin, n)
    set_subpart!(acset, :bin_label, collect(df[!, time]))
    set_subpart!(acset, :count, collect(Int.(df[!, count])))

    return acset
end
