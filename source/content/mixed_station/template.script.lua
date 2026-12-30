local layout = require "cabad_mixed_station::/mixed_station/layout.lua"
local approaches = require "cabad_mixed_station::/mixed_station/approaches.lua"
function data()
    return {
        createTemplateFn = function(_,params)
            local plan=layout.create(params)
            return plan and plan.modules or {}
        end,
        createCompositeFn = function(_,params)
            local plan=layout.create(params)
            if not plan then return {constructions={}} end
            local stationParams={}
            for k,v in pairs(params) do stationParams[k]=v end
            stationParams.ms_separate_approaches=true
            return {constructions={
                {constructionFileName="cabad_mixed_station::/mixed_station/mixed_station.con",modules=plan.modules,params=stationParams},
                {constructionFileName="cabad_mixed_station::/mixed_station/approach_tracks.con",modules={},params=params},
            }}
        end,
        updateApproachFn = function(_,params)
            local plan=layout.create(params)
            if not plan then return {models={},edgeLists={},cost=0} end
            local list=approaches.buildSeparate(params,plan)
            return {models={},edgeLists={list},groundFaces={},cost=0}
        end,
    }
end
