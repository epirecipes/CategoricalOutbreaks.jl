using Test
using Catlab
using CategoricalOutbreaks
using DataFrames
using Dates: Date
using Outbreaks

@testset "CategoricalOutbreaks.jl" begin
    @testset "Scale types" begin
        @test Day isa TemporalScale
        @test Week isa TemporalScale
        @test Month isa TemporalScale
        @test Year isa TemporalScale
        @test Class(:x) isa CategoricalScale
        @test District(:y) isa CategoricalScale
        @test Stratum(:z) isa CategoricalScale
    end

    @testset "LineListACSet construction" begin
        df = measles_hagelloch_1861()
        ll = LineListACSet(df; onset=:date_of_prodrome)
        @test ll isa LineListACSetWrapper
        @test ll.onset_col == :date_of_prodrome
        @test nrow(ll.df) == 188
        @test_throws ErrorException LineListACSet(df; onset=:missing_col)
        @test_throws ErrorException LineListACSet(df; onset=:date_of_prodrome, age=:age)
        @test_throws ErrorException LineListACSet(df; onset=:date_of_prodrome, location=:missing_col)
    end

    @testset "Non-Date onset columns" begin
        df = norovirus_derbyshire_2001_school()
        ll = LineListACSet(df; onset=:start_illness)
        @test ll isa LineListACSetWrapper
        @test ll.onset_col == :start_illness
        @test nrow(ll.df) == nrow(df)

        daily = ♯(ll, Day)
        @test :day in propertynames(daily)
        @test sum(daily.count) == nrow(df)
    end

    @testset "Temporal aggregation" begin
        df = measles_hagelloch_1861()
        ll = LineListACSet(df; onset=:date_of_prodrome)
        bucketed = ll ↓ Week
        @test bucketed isa BucketedCases
        @test length(bucketed.bins) == 8
        @test nrow(bucketed.cases) == 188
    end

    @testset "Decategorification" begin
        df = measles_hagelloch_1861()
        ll = LineListACSet(df; onset=:date_of_prodrome)
        counts = ♯(ll, Week)
        @test counts isa DataFrame
        @test sum(counts.count) == 188
        @test :week in propertynames(counts)
        @test :count in propertynames(counts)
    end

    @testset "Categorical aggregation" begin
        df = measles_hagelloch_1861()
        ll = LineListACSet(df; onset=:date_of_prodrome)
        by_class = ll ↓ Class(:class)
        @test by_class isa BucketedCases
        @test length(by_class.bins) == length(unique(df.class))

        counts = ♯(ll, Class(:class))
        @test counts isa DataFrame
        @test :class in propertynames(counts)
        @test :count in propertynames(counts)
        @test sum(counts.count) == 188
        @test_throws ErrorException aggregate(ll, Class(:missing_col))
    end

    @testset "Tensor product and stratification" begin
        df = measles_hagelloch_1861()
        ll = LineListACSet(df; onset=:date_of_prodrome)
        ps = Week ⊗ Class(:class)
        @test ps isa ProductScale
        @test length(ps.scales) == 2
        strat = ♯(ll, ps)
        @test :week in propertynames(strat)
        @test :class in propertynames(strat)
        @test sum(strat.count) == 188
    end

    @testset "Coarsening" begin
        df = measles_hagelloch_1861()
        ll = LineListACSet(df; onset=:date_of_prodrome)
        weekly = ll ↓ Week
        monthly = weekly ↓ Month
        @test monthly isa BucketedCases
        @test length(monthly.bins) < length(weekly.bins)
        @test sum(♯(monthly).count) == 188

        stratified_weekly = ll ↓ (Week ⊗ Class(:class))
        stratified_monthly = stratified_weekly ↓ Month
        stratified_counts = ♯(stratified_monthly)
        @test :month in propertynames(stratified_counts)
        @test :class in propertynames(stratified_counts)
        @test sum(stratified_counts.count) == 188

        yearly = monthly ↓ Year
        @test sum(♯(yearly).count) == 188
        @test_throws ErrorException monthly ↓ Week
        @test_throws ErrorException yearly ↓ Month
    end

    @testset "Fibers" begin
        df = measles_hagelloch_1861()
        ll = LineListACSet(df; onset=:date_of_prodrome)
        bucketed = ll ↓ Week
        f = fibers(bucketed)
        @test length(f) == length(bucketed.bins)
        @test sum(nrow.(f)) == 188
        @test all(fi -> fi isa DataFrame, f)
    end

    @testset "Pipe style" begin
        df = measles_hagelloch_1861()
        ll = LineListACSet(df; onset=:date_of_prodrome)
        result = ll |> aggregate_by(Week) |> ♯
        @test result isa DataFrame
        @test sum(result.count) == 188
    end

    @testset "Missing and empty inputs" begin
        df = measles_hagelloch_1861()
        df_missing = df[1:5, :]
        df_missing.date_of_prodrome = Union{Missing,Date}[df_missing.date_of_prodrome...]
        df_missing.date_of_prodrome[1] = missing
        @test_logs (:warn, r"Dropped 1 rows") begin
            ll_missing = LineListACSet(df_missing; onset=:date_of_prodrome)
            @test nrow(ll_missing.df) == 4
        end

        df_empty = df[1:0, :]
        ll_empty = LineListACSet(df_empty; onset=:date_of_prodrome)
        bucketed_empty = ll_empty ↓ Week
        counts_empty = ♯(bucketed_empty)
        @test nrow(counts_empty) == 0
    end

    @testset "Mixed strata and EpiCurveACSet" begin
        df = measles_hagelloch_1861()[1:6, :]
        df.stratum = Any["a", missing, 2, "b", 1, missing]
        ll = LineListACSet(df; onset=:date_of_prodrome)
        stratified = ♯(ll, Week ⊗ Stratum(:stratum))
        @test sum(stratified.count) == nrow(df)

        curve = DataFrame(week=[Date(2020, 1, 1), Date(2020, 1, 8)], cases=[10, 15])
        ec = EpiCurveACSet(curve; time=:week, count=:cases)
        @test ec !== nothing
    end
end
