local layout = require "cabad_mixed_station::/mixed_station/layout.lua"
local approaches = require "cabad_mixed_station::/mixed_station/approaches.lua"
function data()
    return {
        createTemplateFn = function(_,params)
            local plan=layout.create(params)
            return plan and plan.modules or {}
        end,
        updateApproachFn = function(_,params)
            local plan=layout.create(params)
            if not plan then return {models={},edgeLists={},cost=0} end
            local list=approaches.buildSeparate(params,plan)
            return {models={},edgeLists={list},groundFaces={},cost=0}
        end,
    }
end

