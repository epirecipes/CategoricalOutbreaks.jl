# Non-date onset columns


Some line lists use integer event times rather than calendar dates.
`LineListACSet` preserves the non-missing onset column type, so
integer-day outbreak data can still be represented categorically.

``` julia
using CategoricalOutbreaks
using DataFrames
using Dates: Date
using Logging: NullLogger, with_logger
using Outbreaks
using Plots

default(; linewidth=2, markersize=4, grid=false)

df = norovirus_derbyshire_2001_school()

select(first(df, 8), :class, :start_illness, :end_illness, :day_vomiting)
```

<div><div style = "float: left;"><span>8×4 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | class | start_illness | end_illness | day_vomiting |
|----:|------:|--------------:|------------:|-------------:|
|     | Int64 |         Int64 |       Int64 |        Int64 |
|   1 |     1 |             0 |           0 |            0 |
|   2 |     1 |             0 |           0 |            0 |
|   3 |     1 |             0 |           0 |            0 |
|   4 |     1 |             0 |           0 |            0 |
|   5 |     1 |             0 |           0 |            0 |
|   6 |     1 |             0 |           0 |            0 |
|   7 |     1 |             0 |           0 |            0 |
|   8 |     1 |             0 |           0 |            0 |

</div>

The dataset contains one row per child in the school, not one row per
recorded illness onset. Cross-checking the original data shows that `0`
is used when no illness start day was recorded, so those rows should not
be counted as cases at time zero.

``` julia
DataFrame(
    measure=[
        "all children",
        "positive absence day",
        "positive illness start",
        "zero illness start",
    ],
    count=[
        nrow(df),
        count(>(0), df.day_absent),
        count(>(0), df.start_illness),
        count(==(0), df.start_illness),
    ],
)
```

<div><div style = "float: left;"><span>4×2 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | measure                | count |
|----:|:-----------------------|------:|
|     | String                 | Int64 |
|   1 | all children           |   492 |
|   2 | positive absence day   |   186 |
|   3 | positive illness start |    75 |
|   4 | zero illness start     |   417 |

</div>

For an illness-onset curve, keep only rows with a positive
`start_illness`. The `Day` scale is the identity scale, so it works for
both dates and integer day values.

``` julia
onset_df = subset(df, :start_illness => ByRow(>(0)))
ll = LineListACSet(onset_df; onset=:start_illness)
daily = ♯(ll, Day)

daily
```

<div><div style = "float: left;"><span>20×2 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row |   day | count |
|----:|------:|------:|
|     | Int64 | Int64 |
|   1 |     1 |     1 |
|   2 |     2 |     1 |
|   3 |     3 |     1 |
|   4 |     6 |     1 |
|   5 |     7 |     1 |
|   6 |     8 |     1 |
|   7 |    11 |     1 |
|   8 |    12 |     2 |
|   9 |    14 |     1 |
|  10 |    16 |    23 |
|  11 |    17 |    10 |
|  12 |    18 |     5 |
|  13 |    19 |     2 |
|  14 |    21 |     6 |
|  15 |    22 |     6 |
|  16 |    23 |     3 |
|  17 |    24 |     2 |
|  18 |    26 |     3 |
|  19 |    27 |     2 |
|  20 |    28 |     3 |

</div>

``` julia
plot(
    daily.day,
    daily.count;
    label=false,
    marker=:circle,
    xlabel="illness start day",
    ylabel="cases",
    title="Norovirus recorded illness starts by day",
)
```

![](non-date-onsets_files/figure-commonmark/cell-5-output-1.svg)

Categorical aggregation can summarize the recorded-onset rows by school
class.

``` julia
by_class = ♯(ll, Class(:class))

by_class
```

<div><div style = "float: left;"><span>14×2 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | class | count |
|----:|------:|------:|
|     | Int64 | Int64 |
|   1 |     1 |    13 |
|   2 |     2 |     3 |
|   3 |     4 |     5 |
|   4 |     5 |     3 |
|   5 |     6 |     2 |
|   6 |     7 |     5 |
|   7 |     8 |     4 |
|   8 |     9 |     7 |
|   9 |    10 |    16 |
|  10 |    11 |     6 |
|  11 |    12 |     1 |
|  12 |    13 |     3 |
|  13 |    14 |     4 |
|  14 |    15 |     3 |

</div>

Product scales combine integer-day timing with categorical strata.

``` julia
day_by_class = ♯(ll, Day ⊗ Class(:class))

first(day_by_class, 10)
```

<div><div style = "float: left;"><span>10×3 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row |   day | class | count |
|----:|------:|------:|------:|
|     | Int64 | Int64 | Int64 |
|   1 |     1 |     5 |     1 |
|   2 |     2 |     1 |     1 |
|   3 |     3 |    10 |     1 |
|   4 |     6 |     8 |     1 |
|   5 |     7 |     2 |     1 |
|   6 |     8 |     2 |     1 |
|   7 |    11 |    13 |     1 |
|   8 |    12 |     1 |     1 |
|   9 |    12 |    10 |     1 |
|  10 |    14 |    10 |     1 |

</div>

Rows with missing onset values are dropped, preserving only cases that
can be assigned to a temporal bucket. In interactive use this emits a
warning; the vignette suppresses it to keep rendered output free of
local source paths.

``` julia
df_missing = onset_df[1:6, :]
df_missing.start_illness = Union{Missing, Int}[df_missing.start_illness...]
df_missing.start_illness[1] = missing

ll_missing = with_logger(NullLogger()) do
    LineListACSet(df_missing; onset=:start_illness)
end
nrow(ll_missing.df)
```

    5

Aggregated epidemic curves can also be represented directly as ACSets.
This is useful when the line-list fiber structure is no longer
available.

``` julia
curve = DataFrame(day=daily.day, cases=daily.count)
epi_curve_acset = EpiCurveACSet(curve; time=:day, count=:cases)

epi_curve_acset
```

<div class="c-set">
<span class="c-set-summary">CategoricalOutbreaks.EpiCurveData{Int64, Int64} {TimeBin:20, BinT:0, CountT:0}</span>

| TimeBin | bin_label | count |
|--------:|----------:|------:|
|       1 |         1 |     1 |
|       2 |         2 |     1 |
|       3 |         3 |     1 |
|       4 |         6 |     1 |
|       5 |         7 |     1 |
|       6 |         8 |     1 |
|       7 |        11 |     1 |
|       8 |        12 |     2 |
|       9 |        14 |     1 |
|      10 |        16 |    23 |
|      11 |        17 |    10 |
|      12 |        18 |     5 |
|      13 |        19 |     2 |
|      14 |        21 |     6 |
|      15 |        22 |     6 |
|      16 |        23 |     3 |
|      17 |        24 |     2 |
|      18 |        26 |     3 |
|      19 |        27 |     2 |
|      20 |        28 |     3 |

</div>

When working with calendar-date data in code that also imports `Dates`,
qualify the temporal scales to avoid name conflicts.

``` julia
calendar_curve = DataFrame(
    week=[Date(2020, 1, 1), Date(2020, 1, 8)],
    cases=[10, 15],
)

EpiCurveACSet(calendar_curve; time=:week, count=:cases)
```

<div class="c-set">
<span class="c-set-summary">CategoricalOutbreaks.EpiCurveData{Dates.Date, Int64} {TimeBin:2, BinT:0, CountT:0}</span>

| TimeBin |  bin_label | count |
|--------:|-----------:|------:|
|       1 | 2020-01-01 |    10 |
|       2 | 2020-01-08 |    15 |

</div>
