local lengthOptions = {}
function lengthOptions.collect(construction)
    local values={}
    local function accept(value)
        local number=type(value)=="number" and value or tonumber(tostring(value):match("^%s*(%d+)%s*m?%s*$"))
        if number and number>=40 and number<=1960 and number%40==0 then values[number]=true end
    end
    for i=40,480,40 do accept(i) end
    local function read(params)
        for _,parameter in ipairs(params or {}) do
            local key=parameter.key or ""
            local format=parameter.formatValueScript or {}
            if key=="length" or key:match("_length$") or (format.fileName or ""):find("formatLengthValueFn",1,true) then
                local source=(format.params and format.params.values) or parameter.values or parameter.numbers or {}
                for _,value in ipairs(source) do accept(value) end
            end
        end
    end
    if construction then
        read(construction.params)
        for _,template in ipairs(construction.constructionTemplates or {}) do
            if template.data then read(template.data.params) end
        end
    end
    local sorted={}
    for value in pairs(values) do sorted[#sorted+1]=value end
    table.sort(sorted)
    return sorted
end
function lengthOptions.apply(desc,values)
    for _,p in ipairs(desc.params or {}) do
        if p.key=="ms_length_m" then
            p.numbers={}; p.values={}
            for i,value in ipairs(values) do
                p.numbers[i]=value; p.values[i]=tostring(value).." m"
                if value==240 then p.defaultIndex=i end
            end
            return true
        end
    end
end
return lengthOptions
