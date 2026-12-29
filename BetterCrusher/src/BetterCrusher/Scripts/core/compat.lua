local R=...
local K={}
-- Compare reflected names, order and types before installing hooks with positional arguments.
-- Blueprint functions also expose temporary locals after the parameters.
function K.signature(path,expected)
    local fn=StaticFindObject(path)
    assert(R.valid(fn),"missing "..path)
    local args={}
    fn:ForEachProperty(function(p)
        local kind=p:GetClass():GetFName():ToString():gsub("Property$","")
        args[#args+1]=p:GetFName():ToString()..":"..kind
    end)
    local actual=table.concat(args," ")
    assert(actual==expected or (path:sub(1,6)=="/Game/" and actual:sub(1,#expected+1)==expected.." "),
        path.." signature changed: "..actual:sub(1,300))
end
local function fields(obj,kind,keys)
    for key in keys:gmatch("%S+") do
        local v=obj[key]
        local actual=type(v)
        if actual=="userdata" then actual=v:type() end
        assert(actual==kind,key.." expected "..kind..", got "..actual)
    end
end
local function methods(obj,keys)
    for key in keys:gmatch("%S+") do assert(R.valid(obj[key]),"missing "..key) end
end
function K.check(label,probe,...)
    local ok,err=pcall(probe,...)
    if not ok then
        R.problem=R.problem or label
        R.log("Compatibility / "..label.." / "..tostring(err))
    else
        R.log("Compatibility OK / "..label)
    end
    return ok
end
local function house()
    K.signature("/Script/GCMC.HouseUpgradeSaveActor:GetUpgradeLevel","Key:Struct ReturnValue:Int")
    K.signature("/Script/GCMC.HouseUpgradeSaveActor:SetUpgradeLevel","Key:Struct NewLevel:Int")
end
function K.hooks()
    house()
    K.signature("/Script/GCMC.HouseUpgradeSaveActor:ResolveOreCrusherEffects",
        "FacilityId:Name OutMaxRetainedWeightGrams:Float OutDamageMin:Float OutDamageMax:Float OutEfficiencyMultiplier:Float OutMaxWeightGrams:Float OutMaterialYieldMultiplier:Float OutMaxPulverizeHardness:Int")
end
function K.machine(h,b)
    fields(h,"TArray","UpgradeUnits")
    methods(b,"RefreshUpgradeEffects")
    fields(b,"number","CrusherDamageMin CrusherDamageMax MaxWeightGrams MaterialYieldMultiplier MaxPulverizeHardness")
end
return K
