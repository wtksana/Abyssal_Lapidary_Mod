local R,K=...
local U={caps={3,2,3},maxLevels={5,4,5},ids={"Capacity","MaterialYield","Strength"}}
local original=R.asset("HouseUpgrade/HouseUpgradeUnit_粉碎机")
local extension=R.asset("HouseUpgrade/HouseUpgradeUnit_BetterCrusher")
local function validate(asset,caps)
    assert(R.valid(asset) and asset.FacilityId:ToString()=="粉碎机" and #asset.Fields==4,"unit unavailable")
    for i,id in ipairs(U.ids) do
        local field=asset.Fields[i+1]
        assert(field.FieldId:ToString()==id and #field.Levels==caps[i]+1,"invalid branch: "..id)
        for j=1,#field.Levels do assert(field.Levels[j].Level==j-1,"invalid level") end
    end
end
function U.key(i)
    return {FacilityId=U.unit.FacilityId,FieldId=U.unit.Fields[i+1].FieldId}
end
function U.levels()
    local levels={}
    for i=1,3 do levels[i]=U.actor:GetUpgradeLevel(U.key(i)) end
    return levels
end
function U.ready()
    return not R.problem and R.valid(U.actor) and R.valid(U.unit) and R.valid(U.machine)
end
local function attach(h,b)
    local k=StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
    local found
    for i=1,#h.UpgradeUnits do
        local path=k:Conv_SoftObjectReferenceToString(h.UpgradeUnits[i]):ToString()
        if path==original or path==extension then
            assert(not found,"duplicate crusher unit")
            found=i
        end
    end
    assert(found,"original crusher unit unavailable")
    K.machine(h,b)
    validate(R.load(original),U.caps)
    local unit=R.load(extension)
    validate(unit,U.maxLevels)
    h.UpgradeUnits[found]=k:Conv_ObjectToSoftObjectReference(unit)
    assert(k:Conv_SoftObjectReferenceToString(h.UpgradeUnits[found]):ToString()==extension,"registration failed")
    U.actor,U.machine,U.unit,U.slot=h,b,unit,found
    R.log("registered independent upgrade unit")
end
function U.tick()
    local h=R.first("BP_HouseUpgradeSaveActor_C")
    local b=R.first("BP_OreCrusher_C")
    if not h or not b then U.actor,U.machine,U.last=nil,nil,nil;return end
    if not U.ready() or not R.same(h,U.actor) or not R.same(b,U.machine) then
        attach(h,b)
        U.last=nil
    end
    if R.busy() then U.last=nil;return end
    local levels=U.levels()
    -- v1.0.0 saved the same 150% bonus as level 5.
    if levels[2]==5 then
        h:SetUpgradeLevel(U.key(2),U.maxLevels[2])
        levels=U.levels()
        assert(levels[2]==U.maxLevels[2],"unable to migrate material yield")
        U.last=nil
        R.log("migrated yield 5 -> 4")
    end
    local key=table.concat(levels,"/")
    if key~=U.last then
        local k=StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
        if k:Conv_SoftObjectReferenceToString(h.UpgradeUnits[U.slot]):ToString()~=extension then attach(h,b) end
        b:RefreshUpgradeEffects()
        U.last=key
        R.log("levels "..key)
    end
end
return U
