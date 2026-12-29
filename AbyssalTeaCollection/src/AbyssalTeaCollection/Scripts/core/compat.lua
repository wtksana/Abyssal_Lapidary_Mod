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
local tablePath="/Game/AGCMC/WorkPawns/BP_FacetingTable.BP_FacetingTable_C:"
function K.merchant(character)
    local tea=assert(R.first("BP_Interactive_TeaTable_C"),"missing tea table")
    methods(tea,"ApplyMixableIndulgence")
    K.signature("/Game/AGCMC/THESHOP/MiscInteractives/TeaTable/BP_Interactive_TeaTable.BP_Interactive_TeaTable_C:IsIndulgenceBlockedToday",
        "Item:Object bLocked:Bool")
    fields(character,"UObject","CurrentIndulgence")
    methods(character,"IsAwarenessMaxed GetNumOfItem ModifyItemWithNum")
    methods(R.first("BP_TimeSubsystem_C"),"GetCurrentTotalDays")
    fields(R.first("BP_DialogueSubsystem_C"),"TMap","StoryVariables Map_Data_InteractiveEntity")
end
function K.insight()
    for _,key in ipairs({"ResetFacetEstimates","StartFacetEstimateQueue","AdvanceFacetEstimateQueue"}) do
        assert(R.valid(StaticFindObject(tablePath..key)),"missing "..key)
    end
    assert(R.valid(StaticFindObject("/Script/Engine.Actor:SetOwner")),"missing SetOwner")
    K.signature(tablePath.."GetEstimateWeight","FacetMethod:Object FacetStone:Object ReturnValue:Double")
    K.signature(tablePath.."ComputeFacetSortEstimate","Method:Object Power:Double Price:Double Valid:Bool")
    K.signature(tablePath.."GetVoxelWorldGemSellPriceAndPower",
        "EstimateBeforeFacet:Bool PreviewMethod:Object PreviewStone:Object FinalPrice:Double GemPower:Double")
end
function K.purification()
    K.signature(tablePath.."GetModifiers","GemPower:Double Guid:Struct Modifiers:Map")
    fields(R.first("BP_ConfigSubsystem_C"),"TMap","GemAnomalyVariantDebuffsPool")
    fields(R.first("BP_FacetingTable_C"),"FName","CurrentActivationEffectId")
end
function K.polish()
    K.signature("/Script/GCMC.SandpaperScrubComponent:Scrub",
        "Station:Object Target:Object OreData:Object Details:Map Count:Int DeltaTime:Float UpdatedDetails:Map RemainingCount:Int RepairedVoxels:Int Exhausted:Bool")
    K.signature("/Script/GCMC.InjectorLibrary:ProcessMedium",
        "Target:Object OreData:Object Contact:Struct Details:Map CanDefaults:Map UsageSaving:Float ContactMaterial:Object UpdatedDetails:Map RepairedVoxels:Int CanContinue:Bool DidInject:Bool Corrupt:Bool NewCorruptionSources:Array AwarenessBudget:Float AwarenessCost:Float MineralTable:Object SpecialMaterialTypes:Array ExtractSpecialTypes:Bool")
    assert(R.valid(StaticFindObject("/Game/AGCMC/OreAndGem/Workbench/Tool/Injector/BP_Tool_InjectorBase.BP_Tool_InjectorBase_C:ActualWork")),"missing injector")
    methods(StaticFindObject("/Script/Voxel.Default__VoxelDataTools"),"GetVoxelsValueAndMaterial")
end
return K
