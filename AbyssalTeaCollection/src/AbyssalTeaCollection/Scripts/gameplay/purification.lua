local R,T,W=...
local P={}
local facet="/Game/AGCMC/WorkPawns/BP_FacetingTable.BP_FacetingTable_C:GetModifiers"
local preview="/Game/AGCMC/OreAndGem/FacetTable/WBP_FacetEstimateInfo.WBP_FacetEstimateInfo_C:AppendEstimatedAbilities"
local function active()
    return not R.busy() and T.active(R.first("BP_CharacterSubsystem_C"),"purification")
end
-- 原版先抽取异常并推进种子。只处理该次结算输出，不改全局能力表。
function P.finish(ctx,power,guid,out)
    if not active() then return end
    local actor=ctx:get()
    if not R.valid(actor) then return end
    local name=actor.CurrentActivationEffectId:ToString()
    if name=="None" or name=="" then return end
    local id=FName(name)
    local cfg=R.first("BP_ConfigSubsystem_C")
    local modifiers=out:get()
    assert(cfg and cfg.GemAnomalyVariantDebuffsPool:Contains(id) and modifiers:Contains(id),
        R.tr("无法确认本次异常，保留原版结果 ","Could not confirm this anomaly. Keeping the original result: ")..name)
    -- 先验证标识可写，移除失败时还原。不要持有已删除条目的引用。
    actor.CurrentActivationEffectId=FName("None")
    local _,err=pcall(function()
        assert(actor.CurrentActivationEffectId:ToString()=="None","无法清除异常标识")
        modifiers:Remove(id)
    end)
    if modifiers:Contains(id) then
        actor.CurrentActivationEffectId=id
        error(err or "未能移除活化异常")
    end
    R.log("purified / "..name)
end
function P.preview(ctx,power,mineral,activated)
    if not active() or not activated:get() then return end
    local rows=ctx:get().EstimateRows
    for i=rows:GetChildrenCount()-1,0,-1 do
        local row=rows:GetChildAt(i)
        if R.valid(row) and R.name(row:GetClass())=="WBP_DetailItem_C" and row.RedText
            and row.CodexStringID:ToString()=="Process_MineralProperty_Activation" then
            local label=row.Text.TextBlock
            local message=FText(R.tr("活化异常已抑制","Quickening Anomaly suppressed"))
            -- GCMCText 构建时会用自身的样式覆盖子控件颜色。
            local color={SpecifiedColor=W.color(W.green),ColorUseRule=0}
            row.Text.SlateColorOverride=color
            row.Text.OverrideColor=true
            label:SetColorAndOpacity(color)
            label:SetText(message)
            row.MainText=message
            row.RedText=false
            return
        end
    end
end
local installed={}
local function watch(path,fn)
    if installed[path] or not R.valid(StaticFindObject(path)) then return end
    RegisterHook(path,function(...) R.try(path,fn,...) end)
    installed[path]=true
end
function P.watch()
    watch(facet,P.finish)
    if installed[facet] then watch(preview,P.preview) end
end
return P
