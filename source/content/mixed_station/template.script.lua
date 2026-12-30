local layout = require "cabad_mixed_station::/mixed_station/layout.lua"
function data()
    return {
        createTemplateFn = function(_, params)
            local plan = layout.create(params)
            if not plan then return {} end
            return plan.modules
        end,
    }
end
