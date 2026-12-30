local lengths = require "cabad_mixed_station::/mixed_station/length_options.lua"
function data()
    return {postRunFn=function()
        local ok,err=pcall(function()
            local rep=api.res.constructionRep
            local nativeId=rep.find("::/stations/rail/modular_station/modular_station.con")
            if nativeId<0 then return end
            local values=lengths.collect(rep.getAsTable(nativeId))
            -- The standard menu already includes all 40–480 m lengths, including Bigger Trainstations.
            -- Do not rewrite construction definitions unless the active game exposes additional options.
            if #values<=12 then return end
            local id=rep.find("cabad_mixed_station::/mixed_station/mixed_station.con")
            if id<0 then return end
            local own=rep.getAsTable(id)
            local changed=false
            for _,template in ipairs(own.constructionTemplates or {}) do
                if template.data and lengths.apply(template.data,values) then changed=true end
            end
            if changed then rep.setAsTable(id,own) end
        end)
        if not ok then log.message("Mixed Station Builder: could not read expanded lengths; using built-in list: "..tostring(err)) end
    end}
end
