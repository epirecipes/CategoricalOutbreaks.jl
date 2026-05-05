# Temporal and stratified aggregation


This vignette shows how temporal scales and categorical scales combine.
The tensor product `⊗` creates product scales for joint stratification.

``` julia
using CategoricalOutbreaks
using DataFrames
using Outbreaks
using Plots

default(; linewidth=2, markersize=4, grid=false)

df = measles_hagelloch_1861()
ll = LineListACSet(df; onset=:date_of_prodrome)
```

    LineListACSet(188 cases, onset=:date_of_prodrome)

Daily and weekly epidemic curves are produced by changing only the
temporal scale.

``` julia
daily = ♯(ll, Day)
weekly = ♯(ll, Week)

first(daily, 6), weekly
```

    (6×2 DataFrame
     Row │ day         count 
         │ Date        Int64 
    ─────┼───────────────────
       1 │ 1861-10-30      1
       2 │ 1861-11-01      1
       3 │ 1861-11-07      2
       4 │ 1861-11-08      1
       5 │ 1861-11-11      2
       6 │ 1861-11-12      1, 8×2 DataFrame
     Row │ week        count 
         │ Date        Int64 
    ─────┼───────────────────
       1 │ 1861-10-28      2
       2 │ 1861-11-04      3
       3 │ 1861-11-11      7
       4 │ 1861-11-18     44
       5 │ 1861-11-25     54
       6 │ 1861-12-02     63
       7 │ 1861-12-09     14
       8 │ 1862-01-20      1)

``` julia
plot(
    daily.day,
    daily.count;
    label="daily",
    marker=:circle,
    xlabel="date",
    ylabel="cases",
    title="Hagelloch measles onset curve",
)
plot!(weekly.week, weekly.count; label="weekly", marker=:square)
```

![](temporal-and-stratified-aggregation_files/figure-commonmark/cell-4-output-1.svg)

Categorical scales can be used alone.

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

Use `⊗` to count by a product of time and stratum. Here we count weekly
cases by school class.

``` julia
weekly_by_class = ♯(ll, Week ⊗ Class(:class))

first(weekly_by_class, 10)
```

<div><div style = "float: left;"><span>10×3 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | week       | class | count |
|----:|:-----------|------:|------:|
|     | Date       | Int64 | Int64 |
|   1 | 1861-10-28 |     0 |     1 |
|   2 | 1861-10-28 |     2 |     1 |
|   3 | 1861-11-04 |     0 |     2 |
|   4 | 1861-11-04 |     1 |     1 |
|   5 | 1861-11-11 |     0 |     3 |
|   6 | 1861-11-11 |     1 |     1 |
|   7 | 1861-11-11 |     2 |     3 |
|   8 | 1861-11-18 |     0 |     7 |
|   9 | 1861-11-18 |     1 |    27 |
|  10 | 1861-11-18 |     2 |    10 |

</div>

Multiple product-scale components can be chained. The result retains one
output column per scale and a final `count` column.

``` julia
month_class_gender = ♯(ll, Month ⊗ Class(:class) ⊗ Stratum(:gender))

first(month_class_gender, 10)
```

<div><div style = "float: left;"><span>10×4 DataFrame</span></div><div style = "clear: both;"></div></div><div class = "data-frame" style = "overflow-x: scroll;">

| Row | month      | class | gender  | count |
|----:|:-----------|------:|:--------|------:|
|     | Date       | Int64 | String3 | Int64 |
|   1 | 1861-10-01 |     2 | NA      |     1 |
|   2 | 1861-11-01 |     0 | NA      |     2 |
|   3 | 1861-11-01 |     0 | f       |     8 |
|   4 | 1861-11-01 |     0 | m       |    12 |
|   5 | 1861-11-01 |     1 | f       |    15 |
|   6 | 1861-11-01 |     1 | m       |    15 |
|   7 | 1861-11-01 |     2 | NA      |     1 |
|   8 | 1861-11-01 |     2 | f       |    17 |
|   9 | 1861-11-01 |     2 | m       |    19 |
|  10 | 1861-12-01 |     0 | NA      |     3 |

</div>

The pipe-friendly helper `aggregate_by` is useful when a workflow first
preserves fibers and then decides when to count.

``` julia
pipe_counts = ll |> aggregate_by(Week ⊗ Class(:class)) |> ♯

pipe_counts == weekly_by_class
```

    true
