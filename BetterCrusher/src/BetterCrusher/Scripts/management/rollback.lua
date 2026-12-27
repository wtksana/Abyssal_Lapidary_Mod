local R,U=...
local T={}
local tr=R.tr
function T.idle(b)
    if b.CrusherState~=0 or b.CurrentWeightGrams~=0 or b.ReturningRawOreWeightGrams~=0
        or b.PendingSpawnCount~=0 or b.CollectPendingCallbacks~=0 or b.CollectingSmallOres
        or b.ResultCalibrationRunning or R.valid(b.CurrentProcessOre) then return false end
    for _,field in ipairs({"PendingOres","PendingSmallOres","PendingOreGUIDs","PendingSmallOreGUIDs",
        "ResultDisplayOres","ResultMaterialItems","ResultMaterialAmounts"}) do
        if #b[field]~=0 then return false end
    end
    return true
end
function T.check()
    assert(not R.busy() and U.ready() and R.same(U.actor,R.first("BP_HouseUpgradeSaveActor_C"))
        and R.same(U.machine,R.first("BP_OreCrusher_C")),
        tr("请读档并等待存读档完成。","Load a save and wait for saving or loading to finish."))
    assert(T.idle(U.machine),tr("请先清空破碎机，完成加工并领取全部结果。","Empty the crusher and collect all results first."))
    for _,w in ipairs(FindAllOf("WBP_HouseUpgrade_C") or {}) do
        assert(not R.shown(w),tr("请先关闭升级界面。","Close the upgrade panel first."))
    end
    return U.actor
end
function T.restore(actor)
    assert(R.same(actor,T.check()),tr("存档已切换，请重新确认。","Save changed. Confirm again."))
    local before=U.levels()
    local target={}
    for i,l in ipairs(before) do
        assert(l>=0 and l<=5,tr("等级异常，已停止。","Unexpected level. Stopped."))
        target[i]=math.min(l,U.caps[i])
    end
    local function apply(levels)
        for i,l in ipairs(levels) do
            if U.actor:GetUpgradeLevel(U.key(i))~=l then U.actor:SetUpgradeLevel(U.key(i),l) end
        end
        U.machine:RefreshUpgradeEffects()
        assert(table.concat(U.levels(),"/")==table.concat(levels,"/"),"level mismatch")
        U.last=nil
    end
    local ok,why=pcall(apply,target)
    if not ok then
        local restored,err=pcall(apply,before)
        R.log("reset failed "..tostring(why).." restored="..tostring(restored).." "..tostring(err))
        error(tr("回退失败，请勿保存，退出并读取备份。","Reset failed. Do not save. Reload your backup."),0)
    end
    R.log("reset "..table.concat(before,"/").." -> "..table.concat(target,"/"))
    return tr("请另存并核对本档。逐档处理完毕后退出游戏，运行安装器卸载。",
        "Save to a new slot and verify it. Repeat for each save, then quit and uninstall with Setup.")
end
return T
