local menu = require "cabad_mixed_station::/mixed_station/menu.lua"
function data()
    local definition = menu()
    -- The native construction menu can calculate a preview from a single modular station.
    -- Approach tracks are returned as free nodes by the station's update script.
    return {
        namePrefix = _("{townName} Station"), subConstructionNamePrefix = "{constructionName}",
        description = definition.description, availability = definition.availability, order = definition.order,
        configureLayerScript = definition.configureLayerScript,
        configureHudIconsScript = definition.configureHudIconsScript,
        constructionTemplates = {{
            type = "DYNAMIC", description = definition.description, availability = definition.availability,
            data = { params = definition.params }, configureLayerScript = definition.configureLayerScript,
            configureHudIconsScript = definition.configureHudIconsScript, menuCategory = definition.menuCategory,
        }},
        createTemplateScript = { fileName = "template.script@createTemplateFn", params = {} },
        updateScript = { fileName = "native_station.script@updateFn", params = {} },
    }
end
