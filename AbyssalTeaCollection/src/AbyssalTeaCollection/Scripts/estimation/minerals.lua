local R=...
local M={}
local data
local zhGrades={"粗劣","普通","优良","卓越","完美","绝品"}
local enGrades={"Crude","Ordinary","Fine","Superb","Perfect","Exquisite"}
local function grade(q)
    return (R.language=="zh" and zhGrades or enGrades)[q] or R.tr("品质未知","Unknown quality")
end
local function str(s)
    if type(s)=="string" then return s end
    return s:ToString()
end
local function catalog()
    local dt=assert(R.load(R.asset("OreAndGem/DT_MineralMaterial")),"矿物表未就绪")
    local cfg=assert(R.first("BP_ConfigSubsystem_C"),"品质配置未就绪")
    local types={}
    cfg.GemMaterial:ForEach(function(x)
        local a=x:get()
        if R.valid(a) then types[a:GetFullName()]=true end
    end)
    local index,byName={},{}
    dt:ForEachRow(function(key,row)
        if row.MaterialIndex<=0 then return end
        local kind=row.OreAsMaterial
        local name=str(row.MineralName)
        local m={label=name~="" and name or str(key),index=row.MaterialIndex,price=row.Price,
            exp=row.PriceExponent>0 and row.PriceExponent or cfg.OreValueGrowthFactor,
            gem=row.bEnableQuality and row.GemRank>0 and R.valid(kind) and types[kind:GetFullName()]}
        byName[str(key)]=m
        index[m.index]=m
    end)
    return {index=index,names=byName,quality=R.numberMap(cfg.MineralQualityFactor_Trade)}
end
function M.reset() data=nil end
function M.scan(ore)
    local output=ore["Output Data"]
    if ore.Calculating or not R.valid(output) then return end
    data=data or catalog()
    local counts=R.numberMap(output.Map_IndexToVoxelNum)
    if not next(counts) then return end
    local damage=R.numberMap(output.Map_IndexToVoxelDamagedRatio)
    local r={groups={},weight=0,total=0,complete=true,activation=false}
    for id,w in pairs(counts) do
        local m=data.index[id]
        if m and m.gem and w>0 then r.weight=r.weight+w end
    end
    local known=0
    output.ContinuousMineralVoxelGroups:ForEach(function(_,p)
        local group=p:get()
        local info=group.MineralIdentificationInfo
        local id=str(info.MineralName)
        local m=data.names[id]
        if not m or not m.gem then return end
        local w=#group.VoxelPositions
        if w<1 then return end
        local q=info.MineralQuality
        local factor=data.quality[q]
        local price=factor and m.exp and m.exp>0 and m.price>0 and m.price*w^m.exp*factor or nil
        if price then r.total=r.total+price else r.complete=false end
        if info.bAnomalyVariant then r.activation=true end
        if m.index==output.Index_MaxVoxelNum then r.majorName=id end
        r.groups[#r.groups+1]={name=m.label,id=#r.groups+1,grade=q,quality=grade(q),
            weight=w,price=price,active=info.bAnomalyVariant,damage=counts[m.index]==w and damage[m.index] or nil}
        known=known+w
    end)
    r.complete=r.complete and known==r.weight and known>0
    r.pure=r.majorName~=nil and known==output.TotalVoxelNum
    table.sort(r.groups,function(a,b)
        if a.grade~=b.grade then return a.grade>b.grade end
        if a.weight~=b.weight then return a.weight>b.weight end
        return a.id<b.id
    end)
    return r
end
return M
