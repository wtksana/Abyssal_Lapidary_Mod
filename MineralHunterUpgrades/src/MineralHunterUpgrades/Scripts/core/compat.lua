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
    local path="/Script/GCMC.MineralHunterManager:"
    for name,args in pairs({
        DebitPayment="Amount:Int ReturnValue:Bool",ReadBalance="ReturnValue:Int",
        PlaceInBasket="Ore:Object OrderGuid:Struct ReturnValue:Bool",
        TakeBasketOre="Order:Struct ReturnValue:Object",LoadOrderOre="Order:Struct ReturnValue:Object",
        GetQuote="MineralName:Name bSpecial:Bool QualityIndex:Int ReturnValue:Struct",
        GetCooldownLeft="MineralName:Name bSpecial:Bool LicenseLevel:Int ReturnValue:Int",
        ReadLicenseLevel="ReturnValue:Int",GatherCatalogSource="ReturnValue:Struct",
        GetOrdersToday="ReturnValue:Int",GetDailyOrderLimit="ReturnValue:Int",RefreshBasket=""
    }) do K.signature(path..name,args) end
    K.signature("/Script/Voxel.VoxelGCMC:SetMineralAnomalyVariant",
        "VoxelWorld:Object MineralDataTable:Object MineralName:Name bAnomalyVariant:Bool")
end
function K.manager(h,character)
    methods(h,"GetToday GetTodayLeads")
    methods(character,"ClearAttributeModifiersBySource AddOrRemoveModifier")
    fields(h,"boolean","bClaiming")
    for _,key in ipairs({"PendingCtl","BasketOre"}) do
        local ref=h[key]
        local kind=type(ref)=="userdata" and ref:type() or type(ref)
        assert((kind=="UObject" and not R.valid(ref))
            or (kind=="AActor" and R.valid(ref) and R.name(ref:GetClass())=="BP_VoxelWorldCtl_C"),
            key.." expected empty or ore controller, got "..kind)
    end
    fields(h.State,"TMap","TopicIndices")
    fields(h.State,"TArray","Orders DrawnLeads")
    fields(h.State,"number","LeadDay")
    local o=h.PendingOrder
    fields(o,"UScriptStruct","OrderGuid Overrides")
    fields(o,"FName","MineralName")
    fields(o,"TSoftObjectPtrUserdata","Ore")
    fields(o,"boolean","bSpecial")
    fields(o,"number","Seed MinimumQuality PricePaid OrderDay DueDay State")
    fields(o.Overrides,"TArray","SDFGemConfigs")
    fields(o.Overrides,"boolean","bOverrideSDFGemConfigs bOverrideMotherRock")
    fields(o.Overrides,"number","MinimumQuality MotherRockMaterialIndex AbundanceLevel")
    fields(o.Overrides.Abundance,"number","GemSizeScale")
    local path="/Game/AGCMC/OreAndGem/BP_VoxelWorldCtl.BP_VoxelWorldCtl_C:"
    K.signature(path.."InitializeSpawnWithOverrides",
        "PDA_Ore:Object SellingEntry_Spawn:Struct SpawnOnGround:Bool PlaceInStorage:Bool Overrides:Struct")
    assert(R.valid(StaticFindObject(path.."RecalculateOreInfoAndGroups")),"missing voxel refresh")
    assert(R.valid(StaticFindObject("/Script/GCMC.MineralHunterListItem")),"missing order class")
end
return K
