function data()
    -- Stable resource name retained for existing saves and station configuration.
    return {
        namePrefix = _("{townName} Station"), subConstructionNamePrefix = "{constructionName}",
        description={name=_("Mixed Station Builder"),description=_("Configurable mixed railway station."),
            icon="::/stations/rail/modular_station/station_cargo.tga"},
        availability={yearFrom=0,yearTo=0},order=4900,
        updateScript={fileName="native_station.script@updateFn",params={}},
    }
end
