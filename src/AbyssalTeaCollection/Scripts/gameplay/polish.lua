local R,T=...
local P={}
local scrub="/Script/GCMC.SandpaperScrubComponent:Scrub"
local medium="/Script/GCMC.InjectorLibrary:ProcessMedium"
local work="/Game/AGCMC/OreAndGem/Workbench/Tool/Injector/BP_Tool_InjectorBase.BP_Tool_InjectorBase_C:ActualWork"
local floor,radius,speed="RepairMinimumDamage","AbrasionRadius","AbrasionSpeedMultiplier"
local function active()
    return T.effect(R.first("BP_CharacterSubsystem_C"))=="polish" and not R.busy()
end
function P.kind(tool)
    if not R.valid(tool) then return end
    local cls=R.name(tool:GetClass())
    if cls=="BP_Tool_Whetstone_C" then return "stone" end
    if cls=="BP_Tool_RepairGreaseInjector_C" and not tool.CorruptionInjection then return "grease" end
end
function P.current(pc)
    if not R.valid(pc) or pc.InPauseMenu then return end
    local pawn=pc.Pawn
    if not R.valid(pawn) or R.name(pawn:GetClass())~="BP_Workbench_C" or not active() then return end
    local tool=pawn["Current Tool"]
    local kind=P.kind(tool)
    if kind and tool.Holding then return pawn.CurrentVoxelWorldCtl,kind,tool end
end
local function value(map,k)
    if map:Contains(k) then return map:Find(k):get():ToString() end
    return nil
end
-- Scrub 的输入可能直接引用工具详情。原版也会把输出复制回物品，两个方向均须还原。
local original
local function restore(map,old)
    for k,v in pairs(old) do if map:Contains(k) then map:Add(k,v) end end
end
function P.beforeScrub(ctx,station,target,ore,details)
    original=nil
    local host=station:get()
    if not R.valid(host) then return end
    local tool=host.HeldTool
    if P.kind(tool)~="stone" or not R.same(ctx:get(),tool.Scrubbing) or not active() then return end
    local map=details:get()
    local old={[floor]=value(map,floor),[speed]=value(map,speed),[radius]=value(map,radius)}
    local s,r=tonumber(old[speed]),tonumber(old[radius])
    if not (tonumber(old[floor]) and s and r and s>0 and r>0) then return end
    original=old
    map:Add(floor,"0")
    map:Add(speed,tostring(s*2))
    map:Add(radius,tostring(r*2))
end
function P.afterScrub(ctx,station,target,ore,details,count,dt,updated)
    local old=original
    original=nil
    if not old then return end
    R.try("restore whetstone",restore,details:get(),old)
    restore(updated:get(),old)
end

-- 逐层沿玩家瞄准的射线移动接触点。遇空即止，不能穿越空隙作用于后方另一颗晶体。
local function offset(world,impact,cam,layer)
    local p=world:GlobalToLocalFloatBP(impact)
    local eye=world:GlobalToLocalFloatBP(cam)
    local x,y,z=p.X-eye.X,p.Y-eye.Y,p.Z-eye.Z
    local length=math.sqrt(x*x+y*y+z*z)
    if length<0.01 then return end
    x,y,z=x/length,y/length,z/length
    local arr={}
    for i=1,layer*2 do
        local step=i*0.5
        arr[i]={X=math.floor(p.X+step*x+0.5),Y=math.floor(p.Y+step*y+0.5),Z=math.floor(p.Z+step*z+0.5)}
    end
    local samples={}
    local lib=StaticFindObject("/Script/Voxel.Default__VoxelDataTools")
    lib:GetVoxelsValueAndMaterial(samples,world,arr)
    if #samples~=#arr then return end
    for i,v in ipairs(samples) do if i>1 and v:get().Value>=0 then return end end
    return world:LocalToGlobalFloatBP({X=p.X+x*layer,Y=p.Y+y*layer,Z=p.Z+z*layer})
end
local stroke,pending,extra,contact,processing
local function copy(v) return {X=v.X,Y=v.Y,Z=v.Z} end
local function near(a,b,r)
    return (a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2<r*r
end
function P.reset()
    stroke,pending,contact,processing=nil,nil,nil,nil
    P.depth,P.limit=0,nil
end
function P.beforeInjection(ctx,target,ore,hit,details,defaults,usage,material,updated,rep,cont,did,corrupt)
    pending,contact,processing=nil,nil,nil
    if corrupt:get() then return end
    local pc=R.first("BP_GCMCPlayerController_C")
    local ctl,kind,tool=P.current(pc)
    if kind~="grease" or not tool.Pressing or not R.valid(ctl) or not R.same(ctl.CurrentVoxelWorld,target:get()) then return end
    -- 换罐后工具 Details 可能仍是上一罐的数值。只读取本次原版传入的 CanDefaults。
    local can=defaults:get()
    local limit=tonumber(value(can,floor))
    if not limit or not can:Contains("RepairGreaseLimit")
        or value(details:get(),"RequiredConsumableType")~="RepairGreaseCan" then return end
    local h=hit:get()
    if not h.bBlockingHit then return end
    local world=target:get()
    -- HitResult 使用 FVector_NetQuantize，不能直接作为 FVector 传递。
    local point=copy(h.ImpactPoint)
    local here=world:GlobalToLocalFloatBP(point)
    if not stroke or stroke.id~=world:GetAddress() or stroke.limit~=limit or not near(stroke.origin,here,0.85) then
        stroke={id=world:GetAddress(),limit=limit,origin=copy(here),layer=0}
    end
    local depth=stroke.layer
    if depth>0 then
        local pos=offset(world,point,pc.PlayerCameraManager:GetCameraLocation(),depth)
        if pos then
            contact={impact=point,location=copy(h.Location)}
            h.ImpactPoint=copy(pos)
            h.Location=copy(pos)
        else
            stroke.layer=0
        end
    end
    P.depth,P.limit=stroke.layer,limit
    processing=tool
end
function P.afterInjection(ctx,target,ore,hit,details,defaults,usage,material,updated,rep,cont,did)
    if contact then
        local h=hit:get()
        h.ImpactPoint=contact.impact
        h.Location=contact.location
        contact=nil
    end
    if not processing then return end
    if not did:get() or not cont:get() then P.reset();return end
    if rep:get()==0 then
        -- 每次推进两格，当前层无可修目标时才深入。
        stroke.layer=stroke.layer>=64 and 0 or stroke.layer+2
    end
    pending,processing=processing,nil
end
function P.afterWork(ctx)
    local tool=pending
    pending=nil
    if extra or not tool or not R.same(ctx:get(),tool) or not tool.Pressing or not active() then return end
    -- 由原版检查脂罐、消耗量和品质极限。第二次处理不得再次触发加速。
    extra=true
    R.try("second injection",function() tool:ActualWork() end)
    extra=false
    pending=nil
end
local installed={}
local function watch(path,before,after)
    if installed[path] or not R.valid(StaticFindObject(path)) then return end
    local function safe(fn)
        return function(...) R.try(path,fn,...) end
    end
    if after then RegisterHook(path,safe(before),safe(after)) else RegisterHook(path,safe(before)) end
    installed[path]=true
end
function P.watch()
    watch(scrub,P.beforeScrub,P.afterScrub)
    watch(work,P.afterWork)
    if installed[work] then watch(medium,P.beforeInjection,P.afterInjection) end
end
return P
