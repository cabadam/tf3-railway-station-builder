local approaches=require "cabad_mixed_station::/mixed_station/approaches.lua"
local layout=require "cabad_mixed_station::/mixed_station/layout.lua"
local function properties(params)
    local plan=assert(layout.create(params)); local list=approaches.buildSeparate(params,plan)
    local degree,seen={},{}
    local maxX,maxY=0,0
    local function key(p)return string.format("%.3f,%.3f",p[1],p[2]) end
    for i=1,#list.edges,2 do
        local a,b=list.edges[i][1],list.edges[i+1][1]; local ka,kb=key(a),key(b)
        assert(ka~=kb); local pair=ka<kb and ka.."/"..kb or kb.."/"..ka; assert(not seen[pair]);seen[pair]=true
        degree[ka]=(degree[ka] or 0)+1;degree[kb]=(degree[kb] or 0)+1
        assert(degree[ka]<=3 and degree[kb]<=3,"four-way switch")
        for _,p in ipairs({a,b}) do maxX=math.max(maxX,math.abs(p[1])); maxY=math.max(maxY,math.abs(p[2])) end
        assert(math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)<=121,"long edge")
    end
    assert(#list.freeNodes==#list.edges)
    local physical=2*(params.ms_lines or 1)+2*(params.ms_passenger_lines or 1)
    assert(#list.snapNodes==physical+2*#plan.terminals,"missing station or outer snap point")
    return params.ms_turn==2 and maxX or maxY
end
for cargo=0,4 do
    for shape=1,2 do
        local results={}
        for fan=1,3 do
            for lines=1,4 do for pax=1,4 do
                local params={year=2020,trackType=2,ms_turn=shape,ms_fan=fan,ms_lines=lines,ms_passenger_lines=pax,ms_dedicated=2,ms_universal=cargo+1,ms_length_m=240}
                local extent=properties(params)
                if lines==1 and pax==1 then results[fan]=math.floor(extent+0.5) end
            end end
        end
        print("Universal",cargo,"shape",shape,"speed/balanced/compact",results[1],results[2],results[3])
        assert(results[3]<results[2],"Compact fan is not shorter than balanced")
    end
end
local lengths=require "cabad_mixed_station::/mixed_station/length_options.lua"
local actual=lengths.collect({constructionTemplates={{data={params={{key="bigger_trainstations_length",formatValueScript={params={values={40,80,120,160,200,240,280,320,360,400,520,840,1960}}}}}}}}})
assert(actual[#actual]==1960);assert(actual[#actual-1]==840);assert(actual[#actual-2]==520)
local desc=menu(); assert(lengths.apply(desc,actual)); local length=desc.params[7]; assert(length.numbers[length.defaultIndex]==240)
for _,m in ipairs({40,200,840,1960}) do local p=layout.create({ms_length_m=m});assert((p.last-p.first+1)*40==m) end
print("Verified all 480 separate-track menu combinations, stock-grid extension and live length merging")
