# CategoricalOutbreaks.jl

`CategoricalOutbreaks.jl` provides category-theoretic representations and
aggregation operations for line-list datasets loaded with
[`Outbreaks.jl`](https://github.com/epirecipes/Outbreaks.jl).

It keeps the curated outbreak data package focused on data loading while this
package owns the Catlab-based schemas, ACSets, fiber-preserving aggregation, and
Unicode operators.

## Installation

```julia
using Pkg
Pkg.add(url="https://github.com/epirecipes/Outbreaks.jl")
Pkg.add(url="https://github.com/epirecipes/CategoricalOutbreaks.jl")
```

Add `Outbreaks.jl` first when installing from Git URLs, because both packages
are developed outside the Julia General registry.

For local development from this repository layout:

```julia
using Pkg
Pkg.activate("CategoricalOutbreaks.jl")
Pkg.develop(path="Outbreaks.jl")
Pkg.instantiate()
```

## Quick start

```julia
using Outbreaks
using CategoricalOutbreaks

df = measles_hagelloch_1861()
ll = LineListACSet(df; onset=:date_of_prodrome)

weekly = ll ↓ Week
counts = ♯(weekly)
stratified = ♯(ll, Week ⊗ Class(:class))
by_class = ♯(ll, Class(:class))
```

If `Dates` is also loaded, qualify temporal scale names to avoid name conflicts,
for example `CategoricalOutbreaks.Week` rather than `Week`.

## Core concepts

- `LineListACSet` converts a case-level `DataFrame` into a Catlab ACSet wrapper.
- `TemporalScale` and `CategoricalScale` describe aggregation dimensions.
- `BucketedCases` preserves the full fiber structure before counts are taken.
- `♯` decategorifies a fiber-preserving bucketing into case counts.
- `↓` coarsens a line list or a previous bucketing.
- `⊗` forms product scales for stratified aggregation.

The important distinction is that aggregation into buckets preserves individual
case identity, while decategorification discards it by replacing fibers with
their cardinalities.

## Vignettes

- [Core categorical outbreak concepts](vignettes/01-core-concepts/core-concepts.md)
- [Temporal and stratified aggregation](vignettes/02-temporal-and-stratified-aggregation/temporal-and-stratified-aggregation.md)
- [Fibers and functorial coarsening](vignettes/03-fibers-and-coarsening/fibers-and-coarsening.md)
- [Non-date onset columns](vignettes/04-non-date-onsets/non-date-onsets.md)
