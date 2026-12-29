local root="src/MineralHunterUpgrades/Scripts/core/"
local R=dofile(root.."runtime.lua")
local K=assert(loadfile(root.."compat.lua"))(R)
local signature
local function label(name)
    return {GetFName=function()return {ToString=function()return name end} end}
end
function StaticFindObject()
    if not signature then return end
    return {IsValid=function()return true end,ForEachProperty=function(_,visit)
        for key,kind in signature:gmatch("([%w_]+):(%w+)") do
            local p=label(key)
            local cls=label(kind.."Property")
            p.GetClass=function()return cls end
            visit(p)
        end
    end}
end
local path="/Script/GCMC.Example:Test"
local expected="Amount:Int ReturnValue:Bool"
assert(not pcall(K.signature,path,expected))
for _,s in ipairs({"Amount:Int","Amount:Float ReturnValue:Bool","ReturnValue:Bool Amount:Int",expected.." Extra:Bool"}) do
    signature=s
    assert(not pcall(K.signature,path,expected))
end
signature=expected
assert(K.check("valid",K.signature,path,expected) and not R.problem)
signature=expected.." Temp:Int"
K.signature("/Game/Blueprint:Test",expected)
local writes=0
R.log=function()end
if K.check("blocked",K.signature,path,expected) then writes=writes+1 end
assert(writes==0 and R.problem=="blocked")
R.problem=nil
R.first=function()return {InSaving=false}end
assert(R.busy() and R.problem=="Save")
print("OK missing or changed signatures, deferred writes and missing save flags")

-- Replay the manager check before, during and after basket restoration.
local function wrapped(kind,cls)
    local class=label(cls)
    class.IsValid=function()return true end
    return {type=function()return kind end,IsValid=function()return cls~=nil end,
        GetClass=function()return class end}
end
local env=setmetatable({type=function(v)
    if type(v)=="table" and v.type then return "userdata" end
    return type(v)
end},{__index=_G})
local manager=assert(loadfile(root.."compat.lua","t",env))(R).manager
local empty=wrapped("UObject")
local ore=wrapped("AActor","BP_VoxelWorldCtl_C")
local method={IsValid=function()return true end}
local character={ClearAttributeModifiersBySource=method,AddOrRemoveModifier=method}
local array=wrapped("TArray")
local overrides=wrapped("UScriptStruct")
overrides.SDFGemConfigs=array
overrides.bOverrideSDFGemConfigs=false
overrides.bOverrideMotherRock=false
overrides.MinimumQuality,overrides.MotherRockMaterialIndex,overrides.AbundanceLevel=0,0,0
overrides.Abundance={GemSizeScale=1}
local h={GetToday=method,GetTodayLeads=method,bClaiming=false,
    State={TopicIndices=wrapped("TMap"),Orders=array,DrawnLeads=array,LeadDay=0},
    PendingOrder={OrderGuid=wrapped("UScriptStruct"),Overrides=overrides,MineralName=wrapped("FName"),
        Ore=wrapped("TSoftObjectPtrUserdata"),bSpecial=false,Seed=1,MinimumQuality=0,
        PricePaid=0,OrderDay=0,DueDay=1,State=0}}
signature="PDA_Ore:Object SellingEntry_Spawn:Struct SpawnOnGround:Bool PlaceInStorage:Bool Overrides:Struct"
for _,pending in ipairs({empty,ore}) do
    for _,basket in ipairs({empty,ore}) do
        h.PendingCtl,h.BasketOre=pending,basket
        manager(h,character)
    end
end
for _,key in ipairs({"PendingCtl","BasketOre"}) do
    for _,bad in ipairs({false,42,wrapped("AActor","BP_Other_C"),wrapped("UObject","Other"),wrapped("AActor")}) do
        h[key]=bad
        local ok,err=pcall(manager,h,character)
        assert(not ok and err:find(key,1,true))
    end
    h[key]=nil
    assert(not pcall(manager,h,character))
    h[key]=ore
end
print("OK empty, restoring and occupied basket, missing fields and unrelated objects")
