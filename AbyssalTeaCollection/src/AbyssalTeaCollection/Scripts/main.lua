-- AbyssalTeaCollection 1.4.0
local dir=assert(debug.getinfo(1,"S").source:match("^@(.+[/\\])"))
local function module(name,...) return assert(loadfile(dir..name..".lua"))(...) end
local R=module("core/runtime")
local K=module("core/compat",R)
local C=module("management/config",dir.."../tea.local.ini",R)
local T=module("gameplay/tea",R,C,module("core/drinks"))
local target=module("gameplay/target",R)
local M=module("estimation/minerals",R)
local F=module("estimation/facets",R,C)
local W=module("ui/widgets",R)
local P=module("gameplay/purification",R,T,W)
local polish=module("gameplay/polish",R,T)
local catalysis=module("gameplay/catalysis",R,T,K)
local marks=module("ui/polish",R,W,polish)
local S=module("ui/settings",R,W,C,T)
local V=module("ui/insight",R,W,T)
T.blocked=true
local current,pc,signature,lastCharacter,dirty,lastActive,primed
-- 只缓存已完成的数值和文本，不持有游戏对象或界面控件。
local recent={}
local function invalidate(address)
    for i=#recent,1,-1 do
        if recent[i].address==address then table.remove(recent,i) end
    end
end
local function remember(entry)
    invalidate(entry.address)
    table.insert(recent,1,{address=entry.address,key=entry.key,best=entry.best})
    if #recent>12 then table.remove(recent) end
end
local function lookup(entry)
    for _,cached in ipairs(recent) do
        if cached.address==entry.address then
            if cached.key==entry.key and F.quote(entry.ore)==cached.best.quote then
                return cached.best
            end
            invalidate(entry.address)
            return
        end
    end
end
local function close()
    current=nil
    R.try("close",V.close)
    R.try("cancel",F.cancel)
end
local function clearSession()
    close()
    recent={}
    signature,lastCharacter,dirty,lastActive=nil,nil,nil,nil
    R.try("polish close",marks.close)
    M.reset()
    T.reset()
    T.blocked=true
end
local function reset()
    clearSession()
    pc,primed=nil,nil
    S.reset()
    R.try("reset",F.reset)
end
local function player()
    if not R.valid(pc) then pc=R.first("BP_GCMCPlayerController_C") or R.first("PlayerController") end
    return pc
end
local hooks={}
local function watch()
    for _,name in ipairs({"RecalculateOreInfoAndGroups","CalculateOreInfo"}) do
        if not hooks[name] then
            local path="/Game/AGCMC/OreAndGem/BP_VoxelWorldCtl.BP_VoxelWorldCtl_C:"..name
            if R.valid(StaticFindObject(path)) then
                RegisterHook(path,function(ctx)
                    local changed=ctx:get()
                    if not R.valid(changed) then return end
                    invalidate(changed:GetAddress())
                    if current and R.same(changed,current.ore) then dirty=true end
                end)
                hooks[name]=true
            end
        end
    end
end
local function show()
    V.show(player(),current.card,current.result,current.best,current.message,current.eligible)
end
local function update()
    local controller=player()
    if not controller or controller.InPauseMenu or C.state~="on" or R.busy() then
        if current then close() end
        signature=nil
        return
    end
    local char=R.first("BP_CharacterSubsystem_C")
    if not T.active(char) then
        if current then close() end
        if #recent>0 then recent={} end
        signature=nil
        return
    end
    local ore,card=target(controller)
    if not R.valid(ore) or ore.Calculating or not R.valid(ore["Output Data"]) then
        if R.valid(ore) then invalidate(ore:GetAddress()) end
        if current then close() end
        return
    end
    local output=ore["Output Data"]
    local eligible=ore:IsValidFacetTarget()
    if eligible and (not signature or not current or not R.same(current.ore,ore)) then signature=F.signature(char) end
    local address=ore:GetAddress()
    local cardId=card and card:GetAddress() or 0
    local key=table.concat({char:GetAddress(),address,output:GetAddress(),output.TotalVoxelNum,
        output.TotalAnomalyVariantVoxelNum,output.ImpurityRate,output.CorruptedRatio,
        tostring(eligible),tostring(T.active(char,"purification")),C.revision,C.score,eligible and signature or ""},":")
    if not dirty and current and current.key==key and current.cardId==cardId then
        if V.clear() then show() end
        return
    end
    close()
    dirty=false
    local result=M.scan(ore)
    if not result then return end
    current={ore=ore,address=address,card=card,cardId=cardId,key=key,result=result,eligible=eligible}
    if eligible then
        current.best=R.try("estimate lookup",lookup,current)
        if current.best then
            remember(current)
            R.log("facet cache / "..current.best.method)
        else
            current.message=R.try("estimate start",F.begin,ore,key,signature) or R.tr("暂时无法预估","Estimate unavailable")
            current.pending=F.pending()
        end
    else
        invalidate(address)
    end
    show()
    R.try("watch",watch)
end
RegisterLoadMapPreHook(reset)
LoopInGameThreadWithDelay(240,function()
    if R.try("language",R.refreshLanguage) then
        close()
        recent,signature={},nil
        M.reset()
        primed=nil
    end
    if not T.blocked then
        R.try("tea hook",T.watch)
        if not T.disabled.polish then R.try("polish hook",polish.watch) end
        if not T.disabled.purification then R.try("purification",P.watch) end
    end
    R.try("settings",S.tick,player())
end)
LoopInGameThreadWithDelay(600,function()
    if not primed and player() then
        primed=R.try("preload",function()
            T.prime()
            R.log("tea loaded")
            return true
        end)
    end
    R.try("merchant",function()
        if R.busy() then clearSession();return end
        local c=R.first("BP_CharacterSubsystem_C")
        if not c or not R.first("BP_ReceptionTable_C") then return end
        if lastCharacter~=c:GetAddress() then
            clearSession()
            R.problem=nil
            T.blocked=not K.check("Tea",function()
                K.merchant(c)
                T.checkSupply()
                T.watch()
            end)
            T.disabled={}
            for _,key in ipairs({"insight","purification","polish"}) do
                T.disabled[key]=not K.check(key,K[key])
            end
            T.disabled.catalysis=not K.check("catalysis",catalysis.watch)
            lastCharacter=c:GetAddress()
            lastActive=nil
            R.log("character ready")
        end
        if T.blocked then return end
        local ok,err=pcall(T.sync)
        if not ok then
            T.blocked=true
            R.problem="Supply"
            R.log("Compatibility / "..tostring(err))
            return
        end
        local active=T.effect(c) or "none"
        if lastActive~=active then
            R.log("tea effect="..tostring(active))
            lastActive=active
        end
        if current and signature and T.active(c) then signature=F.signature(c) end
    end)
end)
LoopInGameThreadWithDelay(50,function()
    local ok,err=pcall(marks.tick,pc)
    if not ok then
        R.try("polish close",marks.close)
        R.try("polish view",error,err,0)
    end
end)
LoopInGameThreadWithDelay(120,function()
    local ok,err=pcall(update)
    if not ok then
        close()
        R.try("scan",error,err,0)
    end
end)
LoopInGameThreadWithDelay(F.interval,function()
    if not current or not current.pending then return end
    local ok,key,best,message=pcall(function()
        if dirty or not R.valid(pc) or pc.InPauseMenu or R.busy() or not T.active(R.first("BP_CharacterSubsystem_C")) then
            close();return
        end
        return F.tick()
    end)
    if not ok then
        R.try("preview",error,key,0)
        R.try("cancel",F.cancel)
        if current then current.pending=false;current.message=R.tr("暂时无法预估","Estimate unavailable");R.try("render",show) end
    elseif current and key==current.key then
        current.best,current.message,current.pending=best,message,false
        if best and not dirty and hooks.RecalculateOreInfoAndGroups and hooks.CalculateOreInfo then
            remember(current)
        end
        R.try("render",show)
    end
end)
R.log("v1.4.0 loaded / score="..C.score.." / "..C.state)
