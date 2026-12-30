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
return resources
