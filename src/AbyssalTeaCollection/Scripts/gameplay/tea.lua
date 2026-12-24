local R,C=...
local T={}
local prefix="CharacterAndItem/ItemSystem/Items/Indulgence/Indulgence_"
local teas={
    {key="insight",label="深渊明眸茶",id="AbyssalTea_Insight",price=3000,stock=3},
    {key="purification",label="深渊净澜茶",id="AbyssalTea_Purification",price=3000,stock=3},
    {key="polish",label="深渊凝玉茶",id="AbyssalTea_Polish",price=3000,stock=3}
}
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
local shop,reported,blocked
function T.reset()
    shop,reported=nil,nil
    for _,tea in ipairs(teas) do tea.item=nil end
end
function T.prime()
    for _,tea in ipairs(teas) do
        if not R.valid(tea.item) then tea.item=R.load(R.asset(prefix..tea.id)) end
        local item=tea.item
        assert(R.valid(item) and R.name(item:GetClass())=="BPPDA_Item_Indulgence_C"
            and R.name(item)=="Indulgence_"..tea.id,tea.label.."资产未挂载，请核对资源包")
    end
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
function T.effect(character)
    if C.state~="on" or not R.valid(character) then return end
    for _,tea in ipairs(teas) do
        if R.same(character.CurrentIndulgence,tea.item) then return tea.key end
    end
end
function T.active(character) return T.effect(character)=="insight" end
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
    if C.state~="on" then return end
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
    if not dialogue or not R.first("BP_CharacterSubsystem_C") then return end
    T.load()
    -- Fresh characters do not have a merchant inventory until the first visit.
    for _,tea in ipairs(teas) do
        local item=tea.item
        local row=locate(tea)
        local enabled=C.state=="on"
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
    assert(type(result.Num)=="number" and result.Num>=0,"无法核对当前库存")
    return result.Num
end
function T.clean()
    assert(C.state=="pending" and not R.busy(),"须读档并结束存读档操作")
    T.load()
    local c=assert(R.first("BP_CharacterSubsystem_C"),"请先读档")
    local dialogue=assert(R.first("BP_DialogueSubsystem_C"),"对话系统未就绪")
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
            assert(count(c,item)==0,"物品清理失败，请勿保存")
        end
        if R.same(c.CurrentIndulgence,item) then c.CurrentIndulgence=nil end
        if map and existing(map,item) then map:Remove(item) end
        assert((not map or not existing(map,item)) and not R.same(c.CurrentIndulgence,item),"清理未完成，请勿保存")
        R.log("cleaned "..tea.key..", count="..num)
    end
    return "当前档已清理，请另存并逐档处理。退出游戏后运行 EXE 卸载。"
end
return T
