local R,C,teas=...
local T={disabled={}}
local prefix="CharacterAndItem/ItemSystem/Items/Indulgence/Indulgence_"
local teaShop=R.asset("Narrative/InteractiveEntities/ItemMerchant/DAs/茶商/ItemMerchant_Tea")
local f={
    asset="DA_Item_44_1861D4CF4AF694B8437B3CBF8326E5C5",
    factor="PriceOverrrideFactor_3_00DBA6A14093B6E8A7B15B8A423C0E4D",
    volatility="PriceVolatility_25_753D96554BFD68F725C76DAA54B8FEC8",
    chance="ShowPossibility_13_369D5B8C4300AD64300DDEBF9D289A48",
    restock="RestockStrategy_9_D91BA14148D1E76FE6B8DF90A5B142CF",
    stock="InitStockNum_41_7459966B4F3B131144B42E851BC0645D",
    minCamp="CampReputationDemand_Low_19_923A469F4F66271A3F0107BBE8A70A9A",
    maxCamp="CampReputationDemand_Up_39_E9B4643440067C8905B7818B90CE8325",
    minSum="SumReputationDemand_Low_22_53EB995D4A7959A54A9993887F1F8888",
    maxSum="SumReputationDemand_Up_40_8F1B1D684E4EA90E4513FCA0C1116303",
    active="AsItemMerchant_Goods_47_CD36ECBA49FA4FB7D9F27E892FD441D4",
    remaining="Dyn_StockNum_30_4992D8DB458C9B0DC034A0805BE0595A",
    disabled="Dyn_Disabled_33_C6A1A549422A732CA6F069A604002FD6"
}
local mixable,recordKey="可与其他嗜好品混用","混用服用记录"
local shop,reported,blocked
function T.reset()
    shop,reported=nil,nil
    for _,tea in ipairs(teas) do tea.item,tea.record,tea.language=nil,nil,nil end
end
function T.prime()
    for _,tea in ipairs(teas) do
        local text=tea[R.language] or tea.en
        tea.label=text[1]
        if not R.valid(tea.item) then
            tea.item=R.load(R.asset(prefix..tea.id))
            tea.language=nil
        end
        local item=tea.item
        assert(R.valid(item) and R.name(item:GetClass())=="BPPDA_Item_Indulgence_C"
            and R.name(item)=="Indulgence_"..tea.id,tea.label.."资产未挂载，请核对资源包")
        if tea.language~=R.language then
            item.Name=FText(text[1])
            item.Description=FText(text[2])
            tea.language=R.language
        end
        if not R.valid(tea.record) then
            tea.record=R.load(R.asset("Narrative/StoryVariables/StoryVar_"..tea.id))
        end
        assert(R.valid(tea.record) and R.name(tea.record:GetClass())=="PDA_StoryVariable_C"
            and R.name(tea.record)=="StoryVar_"..tea.id,tea.label.."服用记录资源未加载")
        -- 茶几用此记录独立检查当日次数，普通嗜好品继续使用 CurrentIndulgence。
        assert(item["觉知设定比例"]==-1,tea.label.."觉知参数异常")
        if not R.same(item[recordKey],tea.record) then item[recordKey]=tea.record end
        if not item[mixable] then item[mixable]=true end
        assert(item[mixable] and R.same(item[recordKey],tea.record),tea.label.."混用设置失败")
    end
end
function T.checkSupply()
    T.load()
    for i=1,#shop.Goods do
        local row=shop.Goods[i]
        if R.name(row[f.asset])=="Indulgence_SilverBud" then
            for _,key in ipairs({"factor","volatility","chance","restock","stock","minCamp","maxCamp","minSum","maxSum"}) do
                assert(type(row[f[key]])=="number","missing merchant field "..key)
            end
            return
        end
    end
    error("missing Silver Bud")
end
function T.load()
    T.prime()
    if not R.valid(shop) then shop=R.load(teaShop) end
    assert(R.valid(shop),"茶商资产未挂载")
    if not reported then
        for _,tea in ipairs(teas) do
            local item=tea.item
            assert(item.DefaultPrice==tea.price and R.valid(item.Icon),"茶饮基础价格或图标异常，请同步更新资源包")
            local hasModifier=false
            item.Modifiers:ForEach(function() hasModifier=true;return true end)
            assert(not hasModifier,"茶饮附带意外的属性加成，已停止供货")
            R.log(("assets OK / %s / tea goods=%d"):format(R.name(item),#shop.Goods))
        end
        reported=true
    end
end
-- 原版 ApplyMixableIndulgence 与 IsIndulgenceBlockedToday 都用总天数加一。
local function today()
    local clock=R.first("BP_TimeSubsystem_C")
    if clock then return clock:GetCurrentTotalDays()+1 end
end
local function taken(records,tea,day)
    return day and R.valid(tea.record) and records:Contains(tea.record)
        and records:Find(tea.record):get()==day
end
-- 跨日结算发生在时钟更新之后，需要保留原服用日。
function T.takenDay(key)
    if C.state~="on" or T.blocked or T.disabled[key] then return end
    for _,tea in ipairs(teas) do
        if tea.key==key and R.valid(tea.record) then
            local dlg=R.first("BP_DialogueSubsystem_C")
            local records=dlg and dlg.StoryVariables
            if records and records:Contains(tea.record) then
                local value=records:Find(tea.record):get()
                if value>0 then return value-1 end
            end
            return
        end
    end
end
local watched=false
local function checkDaily(_,entry,locked)
    if T.blocked or C.state~="on" or not locked:get() or R.busy() then return end
    for _,tea in ipairs(teas) do
        if R.same(entry:get(),tea.item) then
            -- 原版混用酊剂会改变觉知，觉知满时被禁用。本模组茶饮没有该效果。
            local c,dlg=R.first("BP_CharacterSubsystem_C"),R.first("BP_DialogueSubsystem_C")
            local day=today()
            if day and c and dlg and c:IsAwarenessMaxed() and R.same(tea.item[recordKey],tea.record)
                and not R.same(c.CurrentIndulgence,tea.item) and not taken(dlg.StoryVariables,tea,day) then
                locked:set(false)
            end
            return
        end
    end
end
function T.watch()
    if watched then return end
    local path="/Game/AGCMC/THESHOP/MiscInteractives/TeaTable/BP_Interactive_TeaTable.BP_Interactive_TeaTable_C:IsIndulgenceBlockedToday"
    if R.valid(StaticFindObject(path)) then
        RegisterHook(path,function(...) R.try("tea daily",checkDaily,...) end)
        watched=true
    end
end
function T.active(character,key)
    if C.state~="on" or not R.valid(character) then return false end
    key=key or "insight"
    if T.blocked or T.disabled[key] then return false end
    for _,tea in ipairs(teas) do
        if tea.key==key then
            if R.same(character.CurrentIndulgence,tea.item) then return true end
            local dlg=R.first("BP_DialogueSubsystem_C")
            return dlg and taken(dlg.StoryVariables,tea,today()) or false
        end
    end
    return false
end
function T.effect(character)
    local active={}
    for _,tea in ipairs(teas) do
        if T.active(character,tea.key) then active[#active+1]=tea.key end
    end
    if #active>0 then return table.concat(active,"+") end
end
local function migrate(character,dialogue)
    -- 旧版当日已饮用的模组茶先转存并回读确认，再释放普通嗜好品名额。
    for _,tea in ipairs(teas) do
        if R.same(character.CurrentIndulgence,tea.item) then
            local day=today()
            if not day then return end
            local records=dialogue.StoryVariables
            if not taken(records,tea,day) then records:Add(tea.record,day) end
            assert(taken(records,tea,day),"旧版茶效转存失败")
            character.CurrentIndulgence=nil
            R.log("migrated "..tea.key)
            return
        end
    end
end
local function stockMap(dialogue)
    local result
    dialogue.Map_Data_InteractiveEntity:ForEach(function(key,entry)
        if R.same(key:get(),shop) then result=entry:get()[f.active];return true end
    end)
    return result
end
local function locate(tea)
    local item=tea.item
    local goods=shop.Goods
    local ref
    for i=1,#goods do
        local a=goods[i][f.asset]
        if R.same(a,item) then return goods[i] end
        if R.name(a)=="Indulgence_SilverBud" then ref=goods[i] end
    end
    if C.state~="on" or T.disabled[tea.key] then return end
    assert(ref,"银芽供货模板缺失")
    assert(item.Tier==ref[f.asset].Tier,"茶饮品质异常")
    assert(blocked~=shop:GetAddress(),"商品写入未完成，已停止重试，请退出并检查日志")
    -- Snapshot plain values before extending the array (extension may relocate every row).
    local row={[f.asset]=item,[f.factor]=1,[f.volatility]=0,[f.chance]=1,
        [f.restock]=ref[f.restock],[f.stock]=tea.stock,[f.minCamp]=0,[f.minSum]=0,
        [f.maxCamp]=ref[f.maxCamp],[f.maxSum]=ref[f.maxSum]}
    local i=#goods+1
    blocked=shop:GetAddress()
    goods[i]=row
    assert(R.same(goods[i][f.asset],item),"商品注册失败")
    blocked=nil
    R.log("registered tea at index "..i)
    return goods[i]
end
local function existing(map,item)
    local row
    map:ForEach(function(k,v)
        if R.same(k:get(),item) then row=v:get();return true end
    end)
    return row
end
local function setSupply(row,enabled,tea)
    row[f.chance]=enabled and 1 or 0
    row[f.stock]=enabled and tea.stock or 0
    row[f.minSum]=enabled and 0 or 999999
    -- In build 27480323 strategy 1 resets stock, 2 skips the daily inventory write.
    row[f.restock]=enabled and 1 or 2
end
function T.sync()
    if R.busy() then return end
    local dialogue=R.first("BP_DialogueSubsystem_C")
    local character=R.first("BP_CharacterSubsystem_C")
    if not dialogue or not character then return end
    T.load()
    if C.state=="on" then migrate(character,dialogue) end
    -- Fresh characters do not have a merchant inventory until the first visit.
    for _,tea in ipairs(teas) do
        local item=tea.item
        local row=locate(tea)
        local enabled=C.state=="on" and not T.disabled[tea.key]
        if row then setSupply(row,enabled,tea) end
        local map=stockMap(dialogue)
        if map then
            local dyn=existing(map,item)
            if enabled and not dyn then
                map:Add(item,{[f.remaining]=tea.stock,[f.disabled]=false})
                dyn=existing(map,item)
                assert(dyn and dyn[f.remaining]==tea.stock,"无法初始化茶商库存")
                R.log("initialized "..tea.key.." stock="..tea.stock)
            end
            if dyn and dyn[f.disabled]==enabled then dyn[f.disabled]=not enabled end
        end
    end
end
local function count(character,item)
    local result={}
    character:GetNumOfItem(item,result)
    assert(type(result.Num)=="number" and result.Num>=0,R.tr("无法核对当前库存","Cannot verify inventory."))
    return result.Num
end
function T.clean()
    assert(not T.blocked,R.tr("兼容性检查未通过，不能清理","Compatibility check required before cleanup"))
    assert(C.state=="pending" and not R.busy(),R.tr("须读档并结束存读档操作","Load a save and wait for saving or loading to finish."))
    T.load()
    local c=assert(R.first("BP_CharacterSubsystem_C"),R.tr("请先读档","Load a save first."))
    local dialogue=assert(R.first("BP_DialogueSubsystem_C"),R.tr("对话系统未就绪","Dialogue system not ready."))
    local map=stockMap(dialogue)
    local counts={}
    for i,tea in ipairs(teas) do counts[i]=count(c,tea.item) end
    for i,tea in ipairs(teas) do
        local item=tea.item
        local row=locate(tea)
        if row then setSupply(row,false,tea) end
        local num=counts[i]
        if num>0 then
            local result={}
            c:ModifyItemWithNum(item,-num,true,result)
            assert(count(c,item)==0,R.tr("物品清理失败，请勿保存","Could not remove items. Do not save."))
        end
        if R.same(c.CurrentIndulgence,item) then c.CurrentIndulgence=nil end
        local records=dialogue.StoryVariables
        if records:Contains(tea.record) then records:Remove(tea.record) end
        assert(not records:Contains(tea.record),R.tr("服用记录清理失败，请勿保存","Could not clear drink records. Do not save."))
        if map and existing(map,item) then map:Remove(item) end
        assert((not map or not existing(map,item)) and not R.same(c.CurrentIndulgence,item),R.tr("清理未完成，请勿保存","Cleanup incomplete. Do not save."))
        R.log("cleaned "..tea.key..", count="..num)
    end
    return R.tr("当前档已清理，请另存并逐档处理。退出游戏后运行 EXE 卸载。","Save to a new slot. Repeat for other saves, then quit and run the installer to uninstall.")
end
return T
