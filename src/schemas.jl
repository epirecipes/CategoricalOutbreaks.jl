# Line-list schema definitions using Catlab presentations.

using Catlab: @present, @acset_type, FreeSchema

@present SchLineList(FreeSchema) begin
    Case::Ob
    (DayT, LocationT, AgeT, OutcomeT)::AttrType
    onset::Attr(Case, DayT)
    location::Attr(Case, LocationT)
    age::Attr(Case, AgeT)
    outcome::Attr(Case, OutcomeT)
end

@present SchOnsetList(FreeSchema) begin
    Case::Ob
    DayT::AttrType
    onset::Attr(Case, DayT)
end

@present SchStratifiedList(FreeSchema) begin
    Case::Ob
    (DayT, StratumT)::AttrType
    onset::Attr(Case, DayT)
    stratum::Attr(Case, StratumT)
end

@present SchEpiCurve(FreeSchema) begin
    TimeBin::Ob
    (BinT, CountT)::AttrType
    bin_label::Attr(TimeBin, BinT)
    count::Attr(TimeBin, CountT)
end

@acset_type LineListData(SchLineList, index=[:onset, :location])
@acset_type OnsetListData(SchOnsetList, index=[:onset])
@acset_type StratifiedListData(SchStratifiedList, index=[:onset, :stratum])
@acset_type EpiCurveData(SchEpiCurve, index=[:bin_label])
