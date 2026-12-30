-- The base station modules use paths relative to their own content directory.
-- When used in our construction, explicitly keep these resources in the base namespace.
local resources = {}
local function basePath(name)
    if type(name) ~= "string" then return name end
    local path = name:match("^cabad_mixed_station::(/.*)$") or name:match("^(/.*)$")
    if not path then return name end
    if path:match("^/stations/") or path:match("^/assets/") or path:match("^/terrain/") or path:match("^/infrastructure/") then
        return "::" .. path
    end
    return name
end
local function fixPart(part)
    for _, model in ipairs(part.models or {}) do model.id = basePath(model.id) end
    for _, ground in ipairs(part.groundFaces or {}) do
        for _, mode in ipairs(ground.modes or {}) do mode.key = basePath(mode.key) end
    end
end
function resources.normalize(result)
    fixPart(result)
    if result.cargoStation then fixPart(result.cargoStation) end
    for _, part in ipairs(result.subconstructions or {}) do fixPart(part) end
end
-- Native module callbacks still write their original numeric connector keys. File each item by its full grid coordinates as well.
function resources.connectorStore()
    local legacy,exact={},{}
    local function key(i,j,l) return tostring(i)..":"..tostring(j)..":"..tostring(l) end
    local store=setmetatable({}, {
        __index=function(_,id) return legacy[id] end,
        __newindex=function(_,id,value)
            legacy[id]=value
            if type(value)=="table" and value[1] and value[2] and value[3] then exact[key(value[1],value[2],value[3])]=value end
        end,
    })
    local function get(i,j,l) return exact[key(i,j,l)] end
    local function all()
        local items={}
        for _,value in pairs(exact) do items[#items+1]=value end
        return items
    end
    return store,get,all
end
return resources

