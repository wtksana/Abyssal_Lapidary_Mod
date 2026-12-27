local function module(file,...)
    return assert(loadfile("src/BetterCrusher/Scripts/"..file..".lua"))(...)
end
local b={CrusherState=0,CurrentWeightGrams=0,ReturningRawOreWeightGrams=0,PendingSpawnCount=0,
    CollectPendingCallbacks=0,PendingOres={},PendingSmallOres={},PendingOreGUIDs={},PendingSmallOreGUIDs={},
    ResultDisplayOres={},ResultMaterialItems={},ResultMaterialAmounts={},RefreshUpgradeEffects=function()end}
local busy,failure=false,nil
local h={}
local levels={5,5,5}
function h:GetUpgradeLevel(i) return levels[i] end
function h:SetUpgradeLevel(i,l)
    if i==failure then failure=nil;error("simulated") end
    levels[i]=l
end
local R={asset=function(s)return s end,valid=function(x)return x~=nil end,tr=function(a)return a end,same=function(a,b)return a==b end,
    first=function(n)return n=="BP_OreCrusher_C" and b or h end,log=function()end,busy=function()return busy end}
function FindAllOf() return {} end
local U=module("gameplay/upgrade",R)
U.key=function(i)return i end
U.actor,U.machine,U.unit=h,b,{}
function StaticFindObject()
    return {Conv_SoftObjectReferenceToString=function(_,path) return {ToString=function()return path end} end}
end
h.UpgradeUnits={"HouseUpgrade/HouseUpgradeUnit_BetterCrusher"}
U.slot=1
busy=true;U.tick();assert(table.concat(levels)=="555")
busy=false;U.tick();assert(table.concat(levels)=="545")
U.tick();assert(table.concat(levels)=="545")
local t=module("management/rollback",R,U)
local function blocked()
    assert(not pcall(t.restore,h) and table.concat(levels)=="545")
end
for _,k in ipairs({"CrusherState","CurrentWeightGrams","PendingSpawnCount","CollectPendingCallbacks","ReturningRawOreWeightGrams"}) do
    b[k]=1;blocked();b[k]=0
end
for _,k in ipairs({"PendingOres","PendingSmallOres","PendingOreGUIDs","PendingSmallOreGUIDs","ResultMaterialAmounts","ResultDisplayOres","ResultMaterialItems"}) do
    b[k][1]=1;blocked();b[k][1]=nil
end
for _,k in ipairs({"CurrentProcessOre","ResultCalibrationRunning","CollectingSmallOres"}) do
    b[k]=true;blocked();b[k]=nil
end
busy=true;blocked();busy=false
assert(not pcall(t.restore,{}))
failure=2;blocked()
t.restore(h);assert(table.concat(levels)=="323")
levels={2,4,0};t.restore(h);assert(table.concat(levels)=="220")
local p=module("gameplay/protection",R,U)
for i=0,3 do assert(p.range(i)==nil) end
local lo,hi=p.range(4)
assert(lo==0.2 and hi==0.35)
lo,hi=p.range(5)
assert(lo==0 and hi==0)
print("OK damage, save isolation, busy guards, reset caps and rollback on error")
