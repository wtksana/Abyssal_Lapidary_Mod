local R,T=...
local P={revision=0}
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
function P.afterScrub(ctx,station,target,ore,details,count,dt,updated,remaining,repaired)
    local old=original
    original=nil
    if not old then return end
    R.try("restore whetstone",restore,details:get(),old)
    restore(updated:get(),old)
    if repaired and repaired:get()>0 then P.revision=P.revision+1 end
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
-- 原版注射横截面半径约 1.5 格。每四次覆盖中心和三个方向，四组扫完一圈。
-- 复用原有处理次数，不额外调用注射或改动耗材、穿透和品质参数。
local sweep={false,0,4,8,false,6,10,2,false,3,7,11,false,9,1,5}
local function spread(world,point,normal,sector)
    if not sector or not normal then return end
    local p=world:GlobalToLocalFloatBP(point)
    local tip=world:GlobalToLocalFloatBP({X=point.X+normal.X,Y=point.Y+normal.Y,Z=point.Z+normal.Z})
    local x,y,z=tip.X-p.X,tip.Y-p.Y,tip.Z-p.Z
    local len=math.sqrt(x*x+y*y+z*z)
    if len<0.001 then return end
    x,y,z=x/len,y/len,z/len
    -- 在局部切平面取正交基，使旋转后的宝石也按体素单位计算。
    local a,b,c=-y,x,0
    if math.abs(z)>0.9 then a,b,c=0,-z,y end
    local r=math.sqrt(a*a+b*b+c*c)
    a,b,c=a/r,b/r,c/r
    local angle=math.pi*sector/6
    local u,v=1.5*math.cos(angle),1.5*math.sin(angle)
    local dx,dy,dz=a*u+(y*c-z*b)*v,b*u+(z*a-x*c)*v,c*u+(x*b-y*a)*v
    local px,py,pz=p.X,p.Y,p.Z
    -- 落点下方或侧向路径为空时退回中心，避免移到相邻的独立碎片。
    local path,values={},{}
    for i=1,3 do
        local t=i/3
        path[i]={X=math.floor(px+t*dx-0.6*x+0.5),Y=math.floor(py+t*dy-0.6*y+0.5),
            Z=math.floor(pz+t*dz-0.6*z+0.5)}
    end
    StaticFindObject("/Script/Voxel.Default__VoxelDataTools"):GetVoxelsValueAndMaterial(values,world,path)
    if #values~=#path then return end
    for _,s in ipairs(values) do if s:get().Value>=0 then return end end
    return world:LocalToGlobalFloatBP({X=px+dx,Y=py+dy,Z=pz+dz})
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
        stroke={id=world:GetAddress(),limit=limit,origin=copy(here),layer=0,phase=1,finished={}}
    end
    local pos
    if stroke.layer>0 then
        pos=offset(world,point,pc.PlayerCameraManager:GetCameraLocation(),stroke.layer)
        if not pos then stroke.layer,stroke.phase,stroke.finished=0,1,{} end
    end
    pos=spread(world,pos or point,h.ImpactNormal,sweep[stroke.phase]) or pos
    if pos then
        contact={impact=point,location=copy(h.Location)}
        h.ImpactPoint=copy(pos)
        h.Location=copy(pos)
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
    if rep:get()>0 then P.revision=P.revision+1 end
    if not did:get() or not cont:get() then P.reset();return end
    -- 已达到修复极限的方向不再消耗后续脉冲，全部完成才深入。
    if rep:get()==0 then stroke.finished[sweep[stroke.phase]]=true end
    for i=1,#sweep do
        stroke.phase=stroke.phase%#sweep+1
        if not stroke.finished[sweep[stroke.phase]] then break end
        if i==#sweep then
            stroke.layer=stroke.layer>=64 and 0 or stroke.layer+2
            stroke.phase,stroke.finished=1,{}
        end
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
