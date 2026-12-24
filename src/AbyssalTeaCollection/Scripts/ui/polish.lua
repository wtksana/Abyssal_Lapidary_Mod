local R,W,P=...
local V={}
local view
local X,Y=4294967296,65536
local function key(x,y,z) return (x*65536+y)*65536+z end
local faces={{1,0,0,X},{-1,0,0,-X},{0,1,0,Y},{0,-1,0,-Y},{0,0,1,1},{0,0,-1,-1}}

-- 从包围盒外侧填充空气，密闭空腔的内壁不属于可以从外面接触的表面。
local function classify(cells)
    local a,b,c,d,e,f=math.huge,math.huge,math.huge,-math.huge,-math.huge,-math.huge
    for _,p in pairs(cells) do
        a,b,c=math.min(a,p.x),math.min(b,p.y),math.min(c,p.z)
        d,e,f=math.max(d,p.x),math.max(e,p.y),math.max(f,p.z)
    end
    local nx,ny,nz=d-a+3,e-b+3,f-c+3
    if nx*ny*nz>100000 then return end
    local start=key(a-1,b-1,c-1)
    local air,queue={[start]=true},{start}
    local function visit(k)
        if not cells[k] and not air[k] then air[k]=true;queue[#queue+1]=k end
    end
    local i=1
    while i<=#queue do
        local k=queue[i]
        local delta=k-start
        local x,y,z=delta//X,(delta//Y)%65536,delta%65536
        if x>0 then visit(k-X) end
        if x<nx-1 then visit(k+X) end
        if y>0 then visit(k-Y) end
        if y<ny-1 then visit(k+Y) end
        if z>0 then visit(k-1) end
        if z<nz-1 then visit(k+1) end
        i=i+1
    end
    for k,p in pairs(cells) do
        for _,face in ipairs(faces) do
            if air[k+face[4]] then
                p.faces=p.faces or {}
                table.insert(p.faces,face)
            end
        end
    end
    return math.max(nx,ny,nz)
end
function V.sample(ore,last)
    local world,d=ore.CurrentVoxelWorld,ore["Output Data"]
    local data=StaticFindObject("/Script/Voxel.Default__VoxelDataTools")
    local lib=StaticFindObject("/Script/Voxel.Default__VoxelGCMC")
    local cells,count,total={},0,0
    local same=last and last.count==d.TotalVoxelNum
    local function read(arr)
        if #arr==0 then return end
        local r={}
        data:GetVoxelsValueAndMaterial(r,world,arr)
        for _,v in ipairs(r) do
            local sample=v:get()
            if sample.Value<0 then
                local pos=sample.Position
                local x,y,z=pos.X,pos.Y,pos.Z
                local k=key(x,y,z)
                if not cells[k] then
                    local value=lib:GetVoxelMaterialDamagedFromUV2X(sample.Material)
                    cells[k]={x=x,y=y,z=z,k=k,d=value}
                    count=count+1
                    total=total+value
                    if same and not last.occupied[k] then same=false end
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
    local span
    if count==d.TotalVoxelNum and count>0 then
        if same then
            span=last.span
            for k,p in pairs(cells) do p.faces=last.occupied[k].faces end
        else
            span=classify(cells)
        end
    end
    if not span then
        local result={}
        ore:GetDamagedRatio(result)
        return {ratio=result.Value,points={},occupied={}}
    end
    local surface,inside,ns,points=0,0,0,{}
    for _,p in pairs(cells) do
        if p.faces then
            surface,ns=surface+p.d,ns+1
            if p.d>0 then points[#points+1]=p end
        else
            inside=inside+p.d
        end
    end
    table.sort(points,function(a,b)
        if a.d==b.d then return a.k<b.k end
        return a.d>b.d
    end)
    return {ratio=total/count,surface=surface/ns,inside=count>ns and inside/(count-ns) or nil,
        count=count,points=points,occupied=cells,span=span}
end

-- 从暴露面中心沿视线逐格检查遮挡。按穿越网格边界的顺序前进，斜视时不会跨过薄壁。
local function axis(dir,offset,stride)
    if dir==0 then return math.huge,math.huge,0 end
    local sign=dir>0 and 1 or -1
    return (0.5-sign*offset)/math.abs(dir),1/math.abs(dir),sign*stride
end
function V.visible(p,eye,occupied,span)
    local dx,dy,dz=eye.X-p.x,eye.Y-p.y,eye.Z-p.z
    local best,face=0.18*math.sqrt(dx*dx+dy*dy+dz*dz)
    for _,n in ipairs(p.faces) do
        local facing=dx*n[1]+dy*n[2]+dz*n[3]-0.5
        if facing>best then face,best=n,facing end
    end
    if not face then return end
    local a,b,c=face[1]*0.5,face[2]*0.5,face[3]*0.5
    local tx,sx,kx=axis(dx-a,a,X)
    local ty,sy,ky=axis(dy-b,b,Y)
    local tz,sz,kz=axis(dz-c,c,1)
    local k=p.k
    for _=1,span*3 do
        local t=math.min(tx,ty,tz)
        if t>=1 then break end
        if tx==t then k=k+kx;tx=tx+sx end
        if ty==t then k=k+ky;ty=ty+sy end
        if tz==t then k=k+kz;tz=tz+sz end
        if occupied[k] then return end
    end
    return {X=p.x+a,Y=p.y+b,Z=p.z+c},face
end
-- 用实际工具命中点附近的外层格读数，保留已修复格，避免吸附到旁边的高损伤点。
function V.aim(sample,world,handling)
    if not R.valid(handling) or not handling:HasExactOreHit() then return end
    local hit=handling:GetToolTraceHit()
    if not hit.bBlockingHit then return end
    local p,n=hit.ImpactPoint,hit.ImpactNormal
    local q=world:GlobalToLocalFloatBP({X=p.X,Y=p.Y,Z=p.Z})
    local tip=world:GlobalToLocalFloatBP({X=p.X-n.X,Y=p.Y-n.Y,Z=p.Z-n.Z})
    local x,y,z=tip.X-q.X,tip.Y-q.Y,tip.Z-q.Z
    local len=math.sqrt(x*x+y*y+z*z)
    if len<0.001 then return end
    local function index(pos,delta) return math.floor(pos+0.45*delta/len+0.5) end
    local cell=sample.occupied[key(index(q.X,x),index(q.Y,y),index(q.Z,z))]
    if cell and cell.faces then return cell.d end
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
    return {w=w,canvas=canvas,ore=ore,kind=kind,world=ore.CurrentVoxelWorld,tiles={},status=status,note=note,age=0}
end
local function appearance(damage)
    local fill={0.04+0.96*damage,0.84-0.72*damage,1-0.08*damage,0.60+0.16*damage}
    local outline={0.012,0.025,0.035,0.96}
    local edge={0.92,0.98,1,0.98}
    return fill,outline,edge
end
V.appearance=appearance
local function layer(v)
    local w=W.make(v.w,"Border")
    w:SetPadding({Left=0,Right=0,Top=0,Bottom=0})
    local slot=v.canvas:AddChildToCanvas(w)
    slot:SetAutoSize(false)
    slot:SetAlignment({X=0.5,Y=0.5})
    return {w=w,slot=slot}
end
local function place(tile,x,y,size,color)
    tile.w:SetBrushColor(W.color(color))
    tile.slot:SetPosition({X=x,Y=y})
    tile.slot:SetSize({X=size,Y=size})
    tile.w:SetVisibility(3)
end
local function paint(v,i,x,y,size,damage)
    local tile=v.tiles[i]
    if not tile then
        tile={outline=layer(v),edge=layer(v),fill=layer(v)}
        v.tiles[i]=tile
    end
    local fill,outline,edge=appearance(damage)
    place(tile.outline,x,y,size+5,outline)
    place(tile.edge,x,y,size+2,edge)
    place(tile.fill,x,y,size,fill)
end
local function screenPoint(pc,scale,world,pos)
    local out={}
    if not pc:ProjectWorldLocationToScreen(world:LocalToGlobalFloatBP(pos),out,false) then return end
    return {X=out.X/scale,Y=out.Y/scale}
end
local function patchSize(pc,scale,world,pos,face,center)
    local x,y,z=pos.X,pos.Y,pos.Z
    local a,b
    if face[1]~=0 then
        a=screenPoint(pc,scale,world,{X=x,Y=y+0.5,Z=z})
        b=screenPoint(pc,scale,world,{X=x,Y=y,Z=z+0.5})
    elseif face[2]~=0 then
        a=screenPoint(pc,scale,world,{X=x+0.5,Y=y,Z=z})
        b=screenPoint(pc,scale,world,{X=x,Y=y,Z=z+0.5})
    else
        a=screenPoint(pc,scale,world,{X=x+0.5,Y=y,Z=z})
        b=screenPoint(pc,scale,world,{X=x,Y=y+0.5,Z=z})
    end
    if not a or not b then return 8 end
    local da=math.sqrt((a.X-center.X)^2+(a.Y-center.Y)^2)*2
    local db=math.sqrt((b.X-center.X)^2+(b.Y-center.Y)^2)*2
    return math.max(4,math.min(24,math.min(da,db)*0.76))
end
function V.draw(v,pc)
    local used,worst=0
    local layout=StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
    local scale=layout:GetViewportScale(pc)
    local camera=v.world:GlobalToLocalFloatBP(pc.PlayerCameraManager:GetCameraLocation())
    local eye={X=camera.X,Y=camera.Y,Z=camera.Z}
    for _,p in ipairs(v.sample.points) do
        if used>=800 then break end
        local face,normal=V.visible(p,eye,v.sample.occupied,v.sample.span)
        if face then
            local screen=screenPoint(pc,scale,v.world,face)
            if screen then
                used=used+1
                paint(v,used,screen.X,screen.Y,patchSize(pc,scale,v.world,face,normal,screen),p.d)
                if not worst or p.d>worst then worst=p.d end
            end
        end
    end
    for i=used+1,#v.tiles do
        v.tiles[i].outline.w:SetVisibility(1)
        v.tiles[i].edge.w:SetVisibility(1)
        v.tiles[i].fill.w:SetVisibility(1)
    end
    return worst
end
local function pct(d)
    if not d then return "—" end
    if d>0 and d<0.00005 then return "<0.01%" end
    return ("%.2f%%"):format(d*100)
end
function V.status(sample)
    if not sample.surface then return "凝玉  ·  总破损率  "..pct(sample.ratio) end
    return "表面 "..pct(sample.surface).."   内部 "..pct(sample.inside).."   总计 "..pct(sample.ratio)
end
function V.hint(kind,sample,worst,aim)
    if kind=="grease" then
        if P.limit then
            return ((P.depth or 0)>0 and "深入修补中" or "修补中")..("  ·  脂罐下限 %.0f%%"):format(P.limit*100)
        end
        return "持续注射可深入修补"
    end
    if not sample.surface then return "当前仅能读取总破损率" end
    if sample.surface==0 then return "表面已完好" end
    if not worst then return "转动宝石查看其他面" end
    local label="可见表面热区由淡黄到红表示轻重"
    return aim and ("准星落点 "..pct(aim).."   "..label) or label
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
    local large=ore["Output Data"].TotalVoxelNum>2000
    local changed=v.revision~=P.revision
    if v.age<=0 or (changed and v.elapsed>=(large and 5 or 2)) then
        v.sample=V.sample(ore,v.sample)
        v.age,v.elapsed,v.revision=large and 12 or 4,0,P.revision
        local status=V.status(v.sample)
        if status~=v.text then v.status:SetText(FText(status));v.text=status end
    end
    v.age,v.elapsed=v.age-1,v.elapsed+1
    local worst,aim
    if kind=="stone" then
        worst=V.draw(v,pc)
        if worst then aim=R.try("polish aim",V.aim,v.sample,v.world,pc.Pawn.ToolHandling) end
    elseif not tool.Pressing then P.reset() end
    local note=V.hint(kind,v.sample,worst,aim)
    if note~=v.hint then v.note:SetText(FText(note));v.hint=note end
end
return V
