local R,C=...
local F={interval=16}
local batchLimit,softBudget=4,0.002
local clock=os and os.clock
local asset="Data_17_B034672D4F65A1A6CEF7DFB95097F2B0"
local inventory="ItemDatas_3_28F8F1D544E3D5116DBFFAA42FE6A953"
local slot="Voxel World Ctl"
local job,curve
local function methods(c)
    local names={}
    c.Items:ForEach(function(category,v)
        if category:get()~=9 then return end
        v:get()[inventory]:ForEach(function(_,p)
            local a=p:get()[asset]
            if R.valid(a) and R.name(a:GetClass())=="BPPDA_Item_FacetMethod_C" then
                names[#names+1]=a:GetFullName()
            end
        end)
    end)
    table.sort(names)
    return table.concat(names,"|")
end
function F.rank(score,config)
    local thresholds=R.numberMap(config.ScoreToRank)
    local keys={}
    for k,value in pairs(thresholds) do
        if type(value)~="string" then thresholds[k]=value:ToString() end
        keys[#keys+1]=k
    end
    local native=R.try("rank",function()
        local lib=StaticFindObject("/Script/GCMC.Default__GCMCFunctionLibrary")
        if not R.valid(lib) then return end
        -- The Blueprint casts the double-keyed source map to a float-keyed map.
        local result=lib:GetStringByFloatThresholdMap(thresholds,score)
        return type(result)=="string" and result or result:ToString()
    end)
    if native and native~="" then return native end
    table.sort(keys)
    for _,k in ipairs(keys) do
        if score<=k then return thresholds[k] end
    end
    return thresholds[keys[#keys]]
end
function F.project(price,power,weight,base,goal,raw)
    assert(base>0 and goal>=0 and weight>0,"刻面预估数据异常")
    if raw and math.floor(raw*base+0.5)==price then
        return math.floor(raw*goal+0.5),power*goal
    end
    return math.floor(price*goal/base+0.5),power*goal
end
local function free(t)
    -- 退出选法后原版仍会保留 Voxel World Ctl。它是上次的选择，不是占用标记。
    return R.valid(t) and not R.valid(t.FacetStone) and not t.FacetEstimatePending
        and not R.shown(t.WBP_Facet_SelectMethod) and not R.shown(t.WBP_Faceting)
        and not R.shown(t.WBP_FreeFacet)
end
local function available(t)
    return free(t) and not R.valid(t.EstimateStone)
end
function F.available()
    return available(R.first("BP_FacetingTable_C"))
end
local function owned(j)
    return j and j.preview and free(j.t) and R.valid(j.t.EstimateStone)
        and j.t.EstimateStone:GetAddress()==j.preview and R.same(j.t.EstimateOre,j.ore)
end
function F.cancel()
    local prev=job
    job=nil
    if owned(prev) then
        prev.t:ResetFacetEstimates()
        prev.t.EstimateWarmNext=prev.cursor
    end
end
function F.reset() F.cancel();curve=nil end
function F.pending() return job~=nil end
local function withTarget(j,fn)
    -- 每次调用结束即还原旧引用，包括计算抛错的路径。
    local original=j.t[slot]
    j.t[slot]=j.ore
    local ok,res=pcall(fn,j.t)
    j.t[slot]=original
    if not ok then error(res,0) end
    return res
end
function F.signature(c)
    return methods(c)
end
function F.begin(ore,key,signature)
    F.cancel()
    if not ore:IsValidFacetTarget() then return end
    if signature=="" then return R.tr("暂无已解锁的标准切法","No standard facet methods unlocked") end
    local t=R.first("BP_FacetingTable_C")
    if not t then return R.tr("刻面台尚未加载","Facet table is not ready") end
    if not R.valid(curve) then curve=R.load(R.asset("OreAndGem/FacetTable/Curve_ScoreToSellPrice")) end
    assert(R.valid(curve),"评分曲线尚未加载")
    local cfg=assert(R.first("BP_ConfigSubsystem_C"))
    local allowed={}
    for name in signature:gmatch("[^|]+") do allowed[name]=true end
    job={t=t,ore=ore,key=key,index=1,
        allowed=allowed,score=C.score,rank=F.rank(C.score,cfg),ticks=0,
        base=curve:GetFloatValue(100),factor=curve:GetFloatValue(C.score)}
    return R.tr("正在计算推荐切法…","Calculating the recommended cut…")
end
local function evaluate(t,j)
    local list=t.EstimateWarmItems
    local i=j.index
    if #list==0 then return R.tr("当前没有可用切法","No usable facet methods") end
    if i>#list then return true end
    if t.EstimateWarmNext<i then t:AdvanceFacetEstimateQueue() end
    if t.EstimateWarmNext<i then return end
    local method=list[i][asset]
    j.index=i+1
    if not R.valid(method) or not j.allowed[method:GetFullName()] then return end
    local result={}
    t:ComputeFacetSortEstimate(method,result,result,result)
    if not result.Valid or not result.Price or not result.Power then return end
    -- 排序价已四舍五入。连上界都无法追平时，跳过二次报价和重量调用。
    -- 同价仍需对比重量，切勿按排序价直接选冠军。
    if j.best and j.base>0 and j.factor>=0 then
        local upper=math.floor((result.Price+0.5)*j.factor/j.base+0.5)
        if upper<j.best.price then return end
    end
    local weight=t:GetEstimateWeight(method,t.EstimateStone)
    if not weight or weight<=0 then return end
    -- The sort key is already rounded at 100 points. Validate the pre-round value before using it.
    local raw=R.try("raw quote",function()
        local out={}
        t:GetVoxelWorldGemSellPriceAndPower(true,method,t.EstimateStone,out,out)
        return out.FinalPrice
    end)
    local price,power=F.project(result.Price,result.Power,weight,j.base,j.factor,raw)
    if not j.best or price>j.best.price or (price==j.best.price and weight>j.best.weight) then
        j.best={price=price,power=power,weight=weight,method=method.Name:ToString(),
            rank=j.rank,score=j.score}
    end
end
local function evaluateBatch(t,j)
    local start=clock and clock()
    for _=1,batchLimit do
        local index=j.index
        local done=evaluate(t,j)
        if done then return done end
        -- 原版预热队列没有推进时等待下次回调。
        if index==j.index then return end
        if j.index>#t.EstimateWarmItems then return true end
        if not start or clock()-start>=softBudget then return end
    end
end
function F.quote(ore)
    local store=R.first("BP_OreStorage_C")
    if store then
        local q={}
        store:GetArrangeQuote(ore,0,q,q)
        if q.HasPrice then return q.Quote end
    end
end
local function finish(j,res)
    local msg=type(res)=="string" and res or nil
    local best=not msg and j.best or nil
    if not msg and best then
        local net={}
        j.ore:GetNetWeight(net)
        local config=R.first("BP_ConfigSubsystem_C")
        local density=config and config.DefaultVoxelDensity
        if net.Value and net.Value>0 and density and density>0 then best.retention=best.weight/(net.Value*density) end
        best.quote=F.quote(j.ore)
        if best.quote then best.delta=best.price-best.quote end
    end
    F.cancel()
    if best then
        R.log(("facet / %s / score=%d / price=%d / weight=%.3f / power=%.4f / ticks=%d"):format(
            best.method,best.score,best.price,best.weight,best.power,j.ticks))
    else
        R.log("facet / "..(msg or "没有适用的切法"))
    end
    return j.key,best,msg or (not best and R.tr("没有适用的切法","No suitable facet method") or nil)
end
function F.tick()
    local j=job
    if not j then return end
    local t=j.t
    if not R.valid(j.ore) or not R.valid(t) or j.ore.Calculating or C.state~="on" or C.score~=j.score
        or not j.ore:IsValidFacetTarget() then F.cancel();return j.key,nil,R.tr("预览已取消","Preview cancelled") end
    j.ticks=j.ticks+1
    if j.ticks*F.interval>15000 then return finish(j,R.tr("估价超时，请重新选中原石","Estimate timed out. Select the raw gem again.")) end
    if not j.preview then
        if not available(t) then
        if j.ticks*F.interval>1500 then
                R.log(("waiting / state=%s stone=%s preview=%s pending=%s"):format(
                    tostring(t.State),tostring(R.valid(t.FacetStone)),tostring(R.valid(t.EstimateStone)),tostring(t.FacetEstimatePending)))
                F.cancel()
                return j.key,nil,R.tr("等待刻面台空闲…","Waiting for the facet table…"),true
            end
            return
        end
        j.cursor=t.EstimateWarmNext
        withTarget(j,function(actor) actor:StartFacetEstimateQueue() end)
        if R.valid(t.EstimateStone) then j.preview=t.EstimateStone:GetAddress() end
        if not j.preview then return finish(j,R.tr("暂时无法生成刻面预览","Unable to create facet preview")) end
        return
    end
    if not owned(j) then return finish(j,R.tr("刻面台已切换目标","Facet table target changed")) end
    local done=withTarget(j,function(actor) return evaluateBatch(actor,j) end)
    if done then return finish(j,done) end
end
return F
