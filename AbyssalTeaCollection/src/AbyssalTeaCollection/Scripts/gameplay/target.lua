local R=...
local function card(o)
    return R.shown(o) and not o.InDestroy and R.valid(o["Voxel World Ctl"])
end
local lot="Ore_VoxelWorldCtl_5_D0CCD18644847C35E9DA699D56F41C07"
return function(pc)
    local a=pc.Pawn
    if not R.valid(a) then a=pc:GetViewTarget() end
    if not R.valid(a) then return end
    local class=R.name(a:GetClass())
    -- 选法、自由刻面和实际加工都由原版面板接管，包括正在退出的旧详情卡。
    if class=="BP_FacetingTable_C" then return end
    if class=="BP_OreStorage_C" and card(a["WBP Storage Click Ore"]) then
        local w=a["WBP Storage Click Ore"]
        return w["Voxel World Ctl"],w
    end
    for _,w in ipairs(FindAllOf("WBP_InfoClickOre_C") or {}) do
        if card(w) then return w["Voxel World Ctl"],w end
    end
    if class=="BP_OreStorage_C" and R.shown(a.WBP_Storage) then
        if a.bOreInspectionActive then return a.OreInspectionVoxelWorldCtl end
        if R.valid(a.LastVoxelWorldCtl) then return a.LastVoxelWorldCtl end
        return a.VoxelWorldCtlCLicked
    elseif class=="BP_Workbench_C" and R.shown(a.WBP_Workbench) then
        return a.CurrentVoxelWorldCtl
    elseif class=="BP_ReceptionTable_C" then
        if a.OreInspecting then return a.InspectedOre end
        if R.shown(a.WBP_ReceptionTable_OreMerchant) then
            if R.valid(a.QuickPurchaseHoveredOre) then return a.QuickPurchaseHoveredOre end
            return a.CurrentClickedOre
        end
    elseif class=="BP_BuyOreWorkPawn_C" then
        if R.shown(a.WBP_BazaarHoverOre) and R.valid(a["Hit Actor"]) then
            for i=1,#a.Ores do
                if R.same(a.Ores[i],a["Hit Actor"]) then return a.Ores[i] end
            end
        end
        if a.ClickedOre then return a.CurrentClickedOre end
    elseif class=="BP_WorkPawn_Auction_C" and a.SessionSelected and R.shown(a.WBP_Auction) then
        return a.CurrentLot[lot]
    elseif class=="BP_Monolith_C" and a.FacilityId:ToString()=="催化石碑" and a.RitualState==3 and R.shown(a.WBP_Monolith) then
        return a.SelectedOre
    end
end
