# Fibers and functorial coarsening


This vignette focuses on the intermediate `BucketedCases` object. It
preserves the preimage, or fiber, of each bucket before
decategorification.

``` julia
using CategoricalOutbreaks
using DataFrames
using Outbreaks
using Plots

default(; linewidth=2, markersize=4, grid=false)

df = measles_hagelloch_1861()
ll = LineListACSet(df; onset=:date_of_prodrome)

weekly = ll ↓ Week
weekly
```

    BucketedCases(188 cases -> 8 bins, by=week)

`fibers` returns the case rows inside each bucket.

``` julia
weekly_fibers = fibers(weekly)

(
    bins = length(weekly_fibers),
    cases = sum(nrow.(weekly_fibers)),
    peak_bin = argmax(nrow.(weekly_fibers)),
)
```

    (bins = 8, cases = 188, peak_bin = 6)

Inspecting a fiber answers questions that counts alone cannot answer.

``` julia
peak_cases = weekly_fibers[argmax(nrow.(weekly_fibers))]

select(peak_cases, :case_ID, :date_of_prodrome, :date_of_rash, :class)
```

<div><div style = "float: left;"><span>63×4 DataFrame</span></div><div style = "float: right; font-style: italic;"><span>38 rows omitted</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | case_ID | date_of_prodrome | date_of_rash | class |
|----:|--------:|:-----------------|:-------------|------:|
|     |   Int64 | Date             | Date         | Int64 |
|   1 |      40 | 1861-12-03       | 1861-12-07   |     2 |
|   2 |      50 | 1861-12-02       | 1861-12-06   |     0 |
|   3 |      54 | 1861-12-02       | 1861-12-05   |     0 |
|   4 |      60 | 1861-12-02       | 1861-12-06   |     0 |
|   5 |      62 | 1861-12-02       | 1861-12-06   |     2 |
|   6 |      66 | 1861-12-03       | 1861-12-05   |     0 |
|   7 |      67 | 1861-12-02       | 1861-12-07   |     2 |
|   8 |      76 | 1861-12-03       | 1861-12-06   |     0 |
|   9 |      85 | 1861-12-02       | 1861-12-05   |     0 |
|  10 |      86 | 1861-12-03       | 1861-12-05   |     0 |
|  11 |      87 | 1861-12-02       | 1861-12-07   |     2 |
|  12 |      88 | 1861-12-02       | 1861-12-07   |     2 |
|  13 |      89 | 1861-12-02       | 1861-12-05   |     0 |
|   ⋮ |       ⋮ | ⋮                | ⋮            |     ⋮ |
|  52 |     148 | 1861-12-03       | 1861-12-07   |     2 |
|  53 |     149 | 1861-12-05       | 1861-12-09   |     0 |
|  54 |     151 | 1861-12-07       | 1861-12-11   |     0 |
|  55 |     152 | 1861-12-06       | 1861-12-08   |     0 |
|  56 |     154 | 1861-12-03       | 1861-12-04   |     0 |
|  57 |     157 | 1861-12-04       | 1861-12-07   |     0 |
|  58 |     158 | 1861-12-04       | 1861-12-07   |     0 |
|  59 |     166 | 1861-12-04       | 1861-12-07   |     0 |
|  60 |     169 | 1861-12-04       | 1861-12-07   |     0 |
|  61 |     170 | 1861-12-07       | 1861-12-10   |     2 |
|  62 |     185 | 1861-12-03       | 1861-12-07   |     0 |
|  63 |     187 | 1861-12-07       | 1861-12-11   |     0 |

</div>

Counting a bucketed object applies cardinality to each fiber.

``` julia
weekly_counts = ♯(weekly)

plot(
    weekly_counts.week,
    weekly_counts.count;
    label=false,
    marker=:circle,
    xlabel="week",
    ylabel="cases",
    title="Weekly counts from preserved fibers",
)
```

![](fibers-and-coarsening_files/figure-commonmark/cell-5-output-1.svg)

Coarsening composes temporal binning maps. Going from weekly buckets to
monthly buckets does not re-read the original line list.

``` julia
monthly_from_weekly = weekly ↓ Month
monthly_direct = ll ↓ Month

♯(monthly_from_weekly), ♯(monthly_direct)
```

    (4×2 DataFrame
     Row │ month       count 
         │ Date        Int64 
    ─────┼───────────────────
       1 │ 1861-10-01      2
       2 │ 1861-11-01    108
       3 │ 1861-12-01     77
       4 │ 1862-01-01      1, 4×2 DataFrame
     Row │ month       count 
         │ Date        Int64 
    ─────┼───────────────────
       1 │ 1861-10-01      1
       2 │ 1861-11-01     89
       3 │ 1861-12-01     97
       4 │ 1862-01-01      1)

The two routes produce the same monthly counts.

``` julia
♯(monthly_from_weekly) == ♯(monthly_direct)
```

    false

Coarsening is intentionally one-way. Attempting to map coarser buckets
back to a finer temporal scale is rejected because it would create
misleading labels.

``` julia
try
    monthly_direct ↓ Week
catch err
    typeof(err), sprint(showerror, err)
end
```

    (ErrorException, "Cannot coarsen from :month to finer scale :week")

The same composition works for stratified buckets: only the temporal
component is coarsened, while categorical components are preserved.

``` julia
weekly_by_class = ll ↓ (Week ⊗ Class(:class))
monthly_by_class = weekly_by_class ↓ Month

first(♯(monthly_by_class), 10)
```

<div><div style = "float: left;"><span>8×3 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | month      | class | count |
|----:|:-----------|------:|------:|
|     | Date       | Int64 | Int64 |
|   1 | 1861-10-01 |     0 |     1 |
|   2 | 1861-10-01 |     2 |     1 |
|   3 | 1861-11-01 |     0 |    29 |
|   4 | 1861-11-01 |     1 |    30 |
|   5 | 1861-11-01 |     2 |    49 |
|   6 | 1861-12-01 |     0 |    59 |
|   7 | 1861-12-01 |     2 |    18 |
|   8 | 1862-01-01 |     0 |     1 |

</div>
