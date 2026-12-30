local lengths = require "cabad_mixed_station::/mixed_station/length_options.lua"
function data()
    return {postRunFn=function()
        local ok,err=pcall(function()
            local conRep=api.res.constructionRep
            local nativeId=conRep.find("::/stations/rail/modular_station/modular_station.con")
            if nativeId<0 then return end
            local native=conRep.getAsTable(nativeId)
            local values=lengths.collect(native)
            local rep=api.res.metaConstructionRep
            local id=rep.find("cabad_mixed_station::/mixed_station/mixed_station.metacon")
            if id<0 then
                for candidate,name in pairs(rep.getAll(true)) do
                    if name:find("cabad_mixed_station::/mixed_station/mixed_station.metacon",1,true) then id=candidate; break end
                end
            end
            if id>=0 then
                local own=rep.getAsTable(id)
                if lengths.apply(own,values) then rep.setAsTable(id,own) end
            end
        end)
        if not ok then log.message("Mixed Station Builder: could not read expanded lengths; using built-in list: "..tostring(err)) end
    end}
end
