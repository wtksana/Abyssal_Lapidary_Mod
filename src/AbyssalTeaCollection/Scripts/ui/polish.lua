local R,W,P=...
local V={}
local view
local colors={{1,0.84,0.14,0.88},{1,0.43,0.05,0.92},{1,0.09,0.035,0.96}}
local function key(x,y,z) return (x*65536+y)*65536+z end
local steps={1,-1,65536,-65536,4294967296,-4294967296}
-- 只读体素材质。保留所有岩石作为遮挡，避免把内部破损投影到外壳。
function V.sample(ore)
    local world,d=ore.CurrentVoxelWorld,ore["Output Data"]
    local data=StaticFindObject("/Script/Voxel.Default__VoxelDataTools")
    local lib=StaticFindObject("/Script/Voxel.Default__VoxelGCMC")
    local occupied,damage={},{}
    local count,total=0,0
    local minX,minY,minZ,maxX,maxY,maxZ=math.huge,math.huge,math.huge,-math.huge,-math.huge,-math.huge
    local function read(arr)
        if #arr==0 then return end
        local r={}
        data:GetVoxelsValueAndMaterial(r,world,arr)
        for _,v in ipairs(r) do
            local sample=v:get()
            if sample.Value<0 then
                local p=sample.Position
                local x,y,z=p.X,p.Y,p.Z
                local k=key(x,y,z)
                if not occupied[k] then
                    occupied[k]=true
                    minX,minY,minZ=math.min(x,minX),math.min(y,minY),math.min(z,minZ)
                    maxX,maxY,maxZ=math.max(x,maxX),math.max(y,maxY),math.max(z,maxZ)
                    local value=lib:GetVoxelMaterialDamagedFromUV2X(sample.Material)
                    count=count+1
                    total=total+value
                    if value>0 then damage[#damage+1]={x=x,y=y,z=z,d=value,k=k} end
                end
            end
        end
    end
    if d.TotalVoxelNum<=12000 then
        d.Index_ToVoxelPositions:ForEach(function(_,v) read(v:get().IntVectorArray) end)
        if count==0 then
            d.ContinuousMineralVoxelGroups:ForEach(function(_,v) read(v:get().VoxelPositions) end)
        end
    end
    if count~=d.TotalVoxelNum or count==0 then
        local result={}
        ore:GetDamagedRatio(result)
        return {ratio=result.Value,points={},occupied={}}
    end
    local points={}
    for _,p in ipairs(damage) do
        for _,step in ipairs(steps) do
            if not occupied[p.k+step] then points[#points+1]=p;break end
        end
    end
    table.sort(points,function(a,b) return a.d>b.d end)
    return {ratio=total/count,points=points,occupied=occupied,span=math.max(maxX-minX,maxY-minY,maxZ-minZ)}
end
function V.visible(p,eye,occupied,span)
    local x,y,z=eye.X-p.x,eye.Y-p.y,eye.Z-p.z
    local scale=math.max(math.abs(x),math.abs(y),math.abs(z))
    if scale<1 then return false end
    x,y,z=x/scale,y/scale,z/scale
    for i=1,math.min(span,math.floor(scale)) do
        if occupied[key(p.x+math.floor(x*i+0.5),p.y+math.floor(y*i+0.5),p.z+math.floor(z*i+0.5))] then
            return false
        end
    end
    return true
end
local function create(pc,ore,kind)
    local cls=R.load(R.asset("OreAndGem/FacetTable/WBP_FacetEstimateInfo").."_C")
    local w=R.widget(pc,cls,pc)
    local canvas=W.make(w,"CanvasPanel")
    w.WidgetTree.RootWidget=canvas
    local body=W.make(w,"VerticalBox")
    local status=W.line(w,body,"",W.gold,15,1)
    local note=W.line(w,body,"",W.white,12,1)
    status:SetAutoWrapText(false)
    note:SetAutoWrapText(false)
    local slot=canvas:AddChildToCanvas(W.background(w,body,0.74))
    slot:SetAutoSize(true)
    slot:SetAnchors({Minimum={X=0.5,Y=0.15},Maximum={X=0.5,Y=0.15}})
    slot:SetAlignment({X=0.5,Y=0.5})
    slot:SetPosition({X=0,Y=0})
    w:AddToViewport(42)
    w:SetVisibility(3)
    return {w=w,canvas=canvas,ore=ore,kind=kind,world=ore.CurrentVoxelWorld,labels={},status=status,note=note,age=0}
end
local function mark(v,i,x,y,level)
    local dot=v.labels[i]
    if not dot then
        local w=W.text(v.w,"●",11)
        w:SetAutoWrapText(false)
        w:SetShadowOffset({X=1,Y=1})
        w:SetShadowColorAndOpacity(W.color({0.08,0.025,0,0.8}))
        local slot=v.canvas:AddChildToCanvas(w)
        slot:SetAutoSize(true)
        slot:SetAlignment({X=0.5,Y=0.5})
        dot={w=w,slot=slot}
        v.labels[i]=dot
    end
    if dot.level~=level then
        dot.w:SetColorAndOpacity({SpecifiedColor=W.color(colors[level]),ColorUseRule=0})
        dot.level=level
    end
    dot.w:SetVisibility(3)
    dot.slot:SetPosition({X=x,Y=y})
end
local function draw(v,pc)
    local used,grid=0,{}
    local layout=StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    local scale=layout:GetViewportScale(pc)
    local camera=v.world:GlobalToLocalFloatBP(pc.PlayerCameraManager:GetCameraLocation())
    local eye={X=camera.X,Y=camera.Y,Z=camera.Z}
    for _,p in ipairs(v.sample.points) do
        if used>=96 then break end
        if V.visible(p,eye,v.sample.occupied,v.sample.span) then
            local screen={}
            local pos=v.world:LocalToGlobal({X=p.x,Y=p.y,Z=p.z})
            if pc:ProjectWorldLocationToScreen(pos,screen,false) then
                local x,y=screen.X/scale,screen.Y/scale
                local cell=math.floor(x/15)*65536+math.floor(y/15)
                if not grid[cell] then
                    used=used+1
                    mark(v,used,x,y,p.d>0.25 and 3 or p.d>0.08 and 2 or 1)
                    grid[cell]=true
                end
            end
        end
    end
    for i=used+1,#v.labels do v.labels[i].w:SetVisibility(1) end
    return used
end
function V.close()
    local previous=view
    view=nil
    P.reset()
    if previous and R.valid(previous.w) then previous.w:RemoveFromParent() end
end
function V.tick(pc)
    local ore,kind,tool=P.current(pc)
    if not R.valid(ore) or ore.Calculating or not R.valid(ore["Output Data"]) or not R.valid(ore.CurrentVoxelWorld) then
        if view then V.close() end
        return
    end
    if view and (kind~=view.kind or not R.same(view.ore,ore) or not R.same(view.world,ore.CurrentVoxelWorld)
        or not R.valid(view.w) or not view.w:IsInViewport()) then V.close() end
    if not view then view=create(pc,ore,kind) end
    local v=view
    if v.age<=0 then
        v.sample=V.sample(ore)
        v.age=ore["Output Data"].TotalVoxelNum>2000 and 12 or 4
        local ratio=v.sample.ratio
        v.status:SetText(FText("凝玉  ·  总破损率  "..(ratio and ("%.2f%%"):format(ratio*100) or "—")))
    end
    v.age=v.age-1
    local note
    if kind=="stone" then
        local n=draw(v,pc)
        note=n>0 and "黄 → 橙 → 红  ·  表面损伤由轻到重" or "转动查看其他面  ·  总值含深层损伤"
    else
        if not tool.Pressing then P.reset() end
        if P.limit then
            note=((P.depth or 0)>0 and "深入修补中" or "修补中")..("  ·  脂罐下限 %.0f%%  ·  速度 ×2"):format(P.limit*100)
        else
            note="持续注射可深入修补  ·  速度 ×2  ·  覆盖半径约 ×2"
        end
    end
    if note~=v.hint then v.note:SetText(FText(note));v.hint=note end
end
return V
