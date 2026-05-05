# Core categorical outbreak concepts


This vignette introduces the basic data model in
`CategoricalOutbreaks.jl`. Outbreak data are loaded with `Outbreaks.jl`;
categorical structure is added by wrapping a line list as an
ACSet-backed object.

``` julia
using CategoricalOutbreaks
using DataFrames
using Outbreaks

df = measles_hagelloch_1861()

select(first(df, 5), :case_ID, :date_of_prodrome, :date_of_rash, :class)
```

<div><div style = "float: left;"><span>5×4 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | case_ID | date_of_prodrome | date_of_rash | class |
|----:|--------:|:-----------------|:-------------|------:|
|     |   Int64 | Date             | Date         | Int64 |
|   1 |       1 | 1861-11-21       | 1861-11-25   |     1 |
|   2 |       2 | 1861-11-23       | 1861-11-27   |     1 |
|   3 |       3 | 1861-11-28       | 1861-12-02   |     0 |
|   4 |       4 | 1861-11-27       | 1861-11-28   |     2 |
|   5 |       5 | 1861-11-22       | 1861-11-27   |     1 |

</div>

`LineListACSet` records the onset column and keeps the original case
rows available for later fiber inspection.

``` julia
ll = LineListACSet(df; onset=:date_of_prodrome)

ll
```

    LineListACSet(188 cases, onset=:date_of_prodrome)

The package distinguishes aggregation from counting. Aggregating by week
builds a `BucketedCases` value: it maps cases to buckets while
preserving which cases are in each bucket.

``` julia
weekly = ll ↓ Week

(
    bins = length(weekly.bins),
    cases = nrow(weekly.cases),
    scales = weekly.scales,
)
```

    (bins = 8, cases = 188, scales = Union{CategoricalScale, TemporalScale}[TemporalScale(:week)])

Decategorification, written `♯`, counts the fibers and returns an
epidemic curve. This is the information-losing step.

``` julia
weekly_counts = ♯(weekly)

weekly_counts
```

<div><div style = "float: left;"><span>8×2 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | week       | count |
|----:|:-----------|------:|
|     | Date       | Int64 |
|   1 | 1861-10-28 |     2 |
|   2 | 1861-11-04 |     3 |
|   3 | 1861-11-11 |     7 |
|   4 | 1861-11-18 |    44 |
|   5 | 1861-11-25 |    54 |
|   6 | 1861-12-02 |    63 |
|   7 | 1861-12-09 |    14 |
|   8 | 1862-01-20 |     1 |

</div>

The two-step operation can also be written as a one-liner.

``` julia
♯(ll, Week) == weekly_counts
```

    true

Categorical-only aggregation is supported when only a stratification
variable is needed.

``` julia
class_counts = ♯(ll, Class(:class))

class_counts
```

<div><div style = "float: left;"><span>3×2 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | class | count |
|----:|------:|------:|
|     | Int64 | Int64 |
|   1 |     0 |    90 |
|   2 |     1 |    30 |
|   3 |     2 |    68 |

</div>

If `Dates` is loaded, qualify temporal scales to avoid name conflicts
with `Dates.Week`, `Dates.Month`, and related period types.

``` julia
qualified_counts = ♯(ll, CategoricalOutbreaks.Week)

qualified_counts == weekly_counts
```

    true
