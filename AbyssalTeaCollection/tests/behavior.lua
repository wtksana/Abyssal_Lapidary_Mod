local root="src/AbyssalTeaCollection/Scripts/"
local function load(name,...) return assert(loadfile(root..name..".lua"))(...) end
local R=load("core/runtime")
local function check(x,s) assert(x,s);print("OK "..s) end
local C=load("management/config",tmpFile,R)
check(C.score==205 and C.state=="on","首次默认值")
for _,input in ipairs({"-1","206","4.2","","1e2","abc","NaN"," "}) do
    assert(not C.save(input,"on") and C.score==205)
end
check(C.save("105","off") and load("management/config",tmpFile,R).state=="off","设置持久化及非法输入")
assert(C.save("205","on"))
local function obj(name,t)
    local o=t or {}
    function o:GetAddress() return name end
    function o:GetFName() return {ToString=function() return name end} end
    function o:GetFullName() return name end
    function o:IsValid() return not self.deleted end
    function o:GetClass() return obj(self.class or name) end
    return o
end
local function wrap(x) return {get=function()return x end} end
function LoadAsset() return nil,false,false end
EFindName={FNAME_Add=1}
function FName(x) return x end
function FText(x) return x end
function StaticFindObject(path)
    if path=="/Script/AssetRegistry.Default__AssetRegistryHelpers" then
        return obj("helper",{GetAsset=function(_,a)
            assert(a.PackageName=="/Game/Tea" and a.AssetName=="Tea")
            return obj(a.AssetName)
        end})
    end
end
check(R.name(R.load("/Game/Tea.Tea"))=="Tea","未登记独立资产按包名加载")
local function map(t)
    return {data=t,ForEach=function(self,action)
        for k,v in pairs(t) do if action(wrap(k),wrap(v)) then break end end
    end,Contains=function(_,k) return t[k]~=nil end,Find=function(_,k) return wrap(t[k]) end,
        Add=function(self,k,v)t[k]=v end,Remove=function(self,k)t[k]=nil end}
end
local function array(t)
    return setmetatable(t,{__index={ForEach=function(self,fn)for i,v in ipairs(self)do fn(wrap(i),wrap(v)) end end}})
end
local function typeList(t)
    return {ForEach=function(self,fn)for _,v in ipairs(t) do fn(wrap(v)) end end}
end
local silver=obj("Indulgence_SilverBud",{Tier=4})
local item=obj("Indulgence_AbyssalTea_Insight",{class="BPPDA_Item_Indulgence_C",Tier=4,Icon=obj("icon"),DefaultPrice=5000,["觉知设定比例"]=-1,Modifiers=map({})})
local purity=obj("Indulgence_AbyssalTea_Purification",{class="BPPDA_Item_Indulgence_C",Tier=4,Icon=obj("icon2"),DefaultPrice=5000,["觉知设定比例"]=-1,Modifiers=map({})})
local polishItem=obj("Indulgence_AbyssalTea_Polish",{class="BPPDA_Item_Indulgence_C",Tier=4,Icon=obj("icon3"),DefaultPrice=5000,["觉知设定比例"]=-1,Modifiers=map({})})
local spring=obj("Indulgence_AbyssalTea_Catalysis",{class="BPPDA_Item_Indulgence_C",Tier=4,Icon=obj("icon4"),DefaultPrice=5000,["觉知设定比例"]=-1,Modifiers=map({})})
local shop=obj("ItemMerchant_Tea",{Goods={}})
local merch="AsItemMerchant_Goods_47_CD36ECBA49FA4FB7D9F27E892FD441D4"
local stock="Dyn_StockNum_30_4992D8DB458C9B0DC034A0805BE0595A"
local good="DA_Item_44_1861D4CF4AF694B8437B3CBF8326E5C5"
local init="InitStockNum_41_7459966B4F3B131144B42E851BC0645D"
local chance="ShowPossibility_13_369D5B8C4300AD64300DDEBF9D289A48"
local restock="RestockStrategy_9_D91BA14148D1E76FE6B8DF90A5B142CF"
for i=1,15 do shop.Goods[i]={[good]=i==4 and silver or obj("other"..i)} end
local saved=map({[silver]={[stock]=2}})
local dialog=obj("dialog",{Map_Data_InteractiveEntity=map({[shop]={[merch]=saved}})})
local vars={}
for _,id in ipairs({"Insight","Purification","Polish","Catalysis"}) do
    vars[id]=obj("StoryVar_AbyssalTea_"..id,{class="PDA_StoryVariable_C"})
end
local foreign=obj("StoryVar_Other")
local records=map({[foreign]=7})
dialog.StoryVariables=records
local clock=obj("clock",{day=48,GetCurrentTotalDays=function(self)return self.day end})
local char=obj("char",{num=3,CurrentIndulgence=item})
char.pure=2;char.polish=1;char.spring=2
function char:GetNumOfItem(id,res) if id==spring then res.Num=self.spring;return end;assert(id==item or id==purity or id==polishItem);res.Num=id==item and self.num or id==purity and self.pure or self.polish end
function char:ModifyItemWithNum(id,num,refresh,res)
    if id==spring then assert(num==-2);self.spring=self.spring+num;return end
    if id==polishItem then assert(num==-1);self.polish=self.polish+num;return end
    if id==purity then assert(num==-2);self.pure=self.pure+num;return end
    assert(id==item and num==-3 and refresh);self.num=self.num+num;res.Success=true
end
local save=obj("save",{InLoading=false,InSaving=false})
local cfg=obj("cfg",{ScoreToRank=map({[75]="D",[85]="C",[93]="B",[98]="A",[105]="S",[115]="SS",[130]="SSS"}),DefaultVoxelDensity=1})
local registry={BP_TimeSubsystem_C=clock,BP_SaveSubsystem_C=save,BP_CharacterSubsystem_C=char,BP_DialogueSubsystem_C=dialog,BP_ConfigSubsystem_C=cfg}
function FindFirstOf(k) return registry[k] end
local tableData=obj("table")
local curve=obj("curve")
function curve:GetFloatValue(n) return 0.1+n/100 end
function StaticFindObject(k)
    if k:match("StoryVar_AbyssalTea_") then return vars[k:match("StoryVar_AbyssalTea_(%w+)")] end
    if k:match(":IsIndulgenceBlockedToday$") then return obj(k) end
    if k:find("BP_VoxelWorldCtl_C:",1,true) then return obj(k) end
    if k:match("Indulgence_AbyssalTea_Insight") then return item end
    if k:match("Indulgence_AbyssalTea_Purification") then return purity end
    if k:match("Indulgence_AbyssalTea_Polish") then return polishItem end
    if k:match("Indulgence_AbyssalTea_Catalysis") then return spring end
    if k:match("ItemMerchant_Tea") then return shop end
    if k:match("DT_MineralMaterial") then return tableData end
    if k:match("Curve_Score") then return curve end
    if k=="/Game/AGCMC/WorkPawns/BP_FacetingTable.BP_FacetingTable_C" then return obj("facetClass") end
end
local tea=load("gameplay/tea",R,C,load("core/drinks"))
item.DefaultPrice=3000
check(not pcall(tea.sync) and #shop.Goods==15,"旧版 3000 资源不能与新版脚本混用")
item.DefaultPrice=5000
item.Modifiers=map({bonus=2})
check(not pcall(tea.sync) and #shop.Goods==15,"异常加成阻止供货")
item.Modifiers=map({})
local knownMerchants=dialog.Map_Data_InteractiveEntity
dialog.Map_Data_InteractiveEntity=map({})
tea.sync()
check(#shop.Goods==19 and not saved.data[item],"新档尚无商人库存表时仍有商品")
dialog.Map_Data_InteractiveEntity=knownMerchants
tea.sync();tea.sync()
check(#shop.Goods==19 and shop.Goods[16][good].DefaultPrice==5000 and shop.Goods[16][init]==3 and saved.data[item][stock]==3 and tea.active(char),"新茶 5000、库存 3 及当前效果")
check(shop.Goods[17][good]==purity and saved.data[purity][stock]==3,"伯牙绝弦独立供货")
check(not char.CurrentIndulgence and records.data[vars.Insight]==49,"旧档当日茶效转存后释放原版栏位")
for id,drink in pairs({Insight=item,Purification=purity,Polish=polishItem,Catalysis=spring}) do
    assert(drink["可与其他嗜好品混用"] and drink["混用服用记录"]==vars[id] and drink.DefaultPrice==5000)
end
check(not silver["可与其他嗜好品混用"] and not silver["混用服用记录"],"仅为四种茶绑定各自的服用日")
do
    local original=StaticFindObject
    local code="en-US"
    local lib=obj("locale",{GetCurrentLanguage=function()return {ToString=function()return code end} end})
    function StaticFindObject(path)
        if path:find("InternationalizationLibrary") then return lib end
        return original(path)
    end
    check(R.refreshLanguage() and R.language=="en" and not R.refreshLanguage(),"语言变化时才刷新")
    tea.sync()
    check(item.Name=="Mingbaidao · Mango Pomelo Sago" and purity.Name=="Mingbaidao · Boya Juexian"
        and polishItem.Name=="Mingbaidao · Taro Mochi Milk Tea" and item.Description:find("Mineral Sense")
        and purity.Description:find("Quickening") and polishItem.Description:find("Repair Grease"),"英文饮品名称和描述")
    assert(spring.Name=="Mingbaidao · Four Seasons Spring" and spring.Description:find("10×"))
    local ok,msg=C.save("206","on")
    check(not ok and msg:find("whole number") and C.score==205,"英文评分错误提示不改变设置")
    code="fr";assert(R.refreshLanguage() and R.language=="en")
    code="zh-Hant";assert(R.refreshLanguage() and R.language=="zh")
    tea.sync()
    check(item.Name=="茗百道·杨枝甘露" and purity.Name=="茗百道·伯牙绝弦" and polishItem.Name=="茗百道·芋泥麻薯牛乳茶"
        and tea.active(char) and records.data[vars.Insight]==49 and #shop.Goods==19 and not silver.Name,"语言回退和切换不影响库存、记录和原版饮品")
    StaticFindObject=original
end
clock.day=49
check(not tea.effect(char),"次日失效")
records:Add(vars.Purification,50)
check(tea.effect(char)=="purification" and not tea.active(char),"净化不附带感知")
check(shop.Goods[18][good]==polishItem and saved.data[polishItem][stock]==3,"芋泥麻薯牛乳茶独立供货")
check(shop.Goods[19][good]==spring and saved.data[spring][stock]==3 and spring.Description:find("10 倍"),"四季春独立供货及风险说明")
clock.day=50
records:Add(vars.Polish,51)
check(tea.effect(char)=="polish" and not tea.active(char),"芋泥麻薯牛乳茶仅增强修复")
saved.data[polishItem][stock]=2
saved.data[purity][stock]=1
saved.data[item][stock]=0;tea.reset();tea.sync()
check(saved.data[item][stock]==0 and saved.data[purity][stock]==1 and saved.data[polishItem][stock]==2 and #shop.Goods==19,"重复读档不补库存")
char.CurrentIndulgence=silver
do
    local previous,hook=RegisterHook
    function RegisterHook(_,f) assert(not hook);hook=f end
    tea.watch();tea.watch()
    RegisterHook=previous
    function char:IsAwarenessMaxed() return self.full end
    local function locked(drink)
        local flag=wrap(true)
        function flag:set(v)self.value=v end
        hook(nil,wrap(drink),flag)
        return flag.value~=false
    end
    assert(locked(item))
    char.full=true
    check(not locked(item) and not locked(purity) and locked(polishItem) and locked(silver)
        and locked(obj("Indulgence_NightmareTincture")),"满觉知仅放行当天未饮用的模组茶")
    assert(not locked(spring));records:Add(vars.Catalysis,51);assert(locked(spring))
    save.InSaving=true;assert(locked(item));save.InSaving=false
    C.state="off";assert(locked(item));C.state="on"
    char.full=false
end
records:Add(vars.Insight,51);records:Add(vars.Purification,51)
tea.sync()
check(tea.effect(char)=="insight+purification+polish+catalysis" and char.CurrentIndulgence==silver,"四种茶和原版普通嗜好品共存")
assert(tea.takenDay("catalysis")==50)
tea.disabled.catalysis=true;tea.sync()
assert(tea.effect(char)=="insight+purification+polish" and not tea.takenDay("catalysis") and shop.Goods[19][chance]==0)
tea.disabled.catalysis=false;tea.sync()
assert(shop.Goods[19][chance]==1)
dialog.StoryVariables=map({})
check(not tea.effect(char) and not tea.takenDay("catalysis"),"同日切换存档不串茶效")
dialog.StoryVariables=records
C.state="off";tea.sync()
check(not tea.effect(char) and not tea.takenDay("catalysis") and shop.Goods[19][chance]==0 and shop.Goods[18][chance]==0 and shop.Goods[16][chance]==0 and shop.Goods[16][restock]==2 and char.num==3,"停用保留")
C.state="on";tea.sync()
check(tea.effect(char)=="insight+purification+polish+catalysis" and shop.Goods[16][restock]==1 and saved.data[item][stock]==0,"重新启用后等待正常补货")
C.state="pending";save.InLoading=true
check(not pcall(tea.clean) and char.num==3,"读档保护")
save.InLoading=false;save.InSaving=true
check(not pcall(tea.clean) and char.num==3,"保存保护")
save.InSaving=false;tea.clean();tea.sync()
check(not saved.data[item] and not saved.data[purity] and not saved.data[polishItem] and not saved.data[spring] and char.spring==0 and char.polish==0 and char.pure==0 and saved.data[silver][stock]==2 and char.num==0 and char.CurrentIndulgence==silver,"仅清理当前档自有数据")
check(records.data[foreign]==7 and not records:Contains(vars.Insight) and not records:Contains(vars.Purification)
    and not records:Contains(vars.Polish) and not records:Contains(vars.Catalysis),"移除四条服用日并保留其他剧情变量")
char.CurrentIndulgence=nil
C.state="on"
do
    local P=load("gameplay/polish",R,tea)
    local widgets={color=function(c)return c end}
    local V=load("ui/polish",R,widgets,P)
    R.language="en"
    check(V.status({surface=0,inside=0.12,ratio=0.06})=="Surface 0.00%   Internal 12.00%   Total 6.00%"
        and V.hint("grease",{})=="Hold to reach deeper","英文修复面板")
    R.language="zh"
    local low,mid,high=V.appearance(0.08),V.appearance(0.25),V.appearance(0.26)
    check(low[2]>mid[2] and mid[2]>high[2] and low[1]==1 and high[1]==1
        and V.appearance(0.081)==mid and low[4]>0 and high[4]<1,
        "恢复黄橙红三档，检查 8% 和 25% 分界及半透明填充")
    local function details(t)
        local m=map(t)
        function m:Contains(k) return t[k]~=nil end
        function m:Find(k) return wrap({ToString=function()return t[k] end}) end
        return m
    end
    local scrub=obj("scrub")
    local stone=obj("BP_Tool_Whetstone_C",{Scrubbing=scrub,Holding=true})
    local host=obj("station",{HeldTool=stone})
    local raw=details({RepairMinimumDamage="0.08",AbrasionRadius="1.8",AbrasionSpeedMultiplier="8"})
    local function before()
        P.beforeScrub(wrap(scrub),wrap(host),nil,nil,wrap(raw))
    end
    for _,state in ipairs({"off","pending","on"}) do
        C.state=state;char.CurrentIndulgence=state=="on" and purity or polishItem
        before();assert(raw.data.RepairMinimumDamage=="0.08")
    end
    char.CurrentIndulgence=silver
    for _,id in pairs(vars) do records:Add(id,clock.day+1) end
    save.InSaving=true;before();save.InSaving=false
    host.HeldTool=obj("other");before();host.HeldTool=stone
    check(raw.data.AbrasionSpeedMultiplier=="8","停用、待卸载、其他茶、保存或非抛光石不加速")
    before()
    check(raw.data.AbrasionSpeedMultiplier=="16" and tonumber(raw.data.AbrasionRadius)==3.6
        and raw.data.RepairMinimumDamage=="0","三茶叠加时抛光按升级后数值加倍并解除表面下限")
    local out=details({RepairMinimumDamage="0",AbrasionRadius="3.6",AbrasionSpeedMultiplier="16",Durability="14"})
    P.afterScrub(nil,nil,nil,nil,wrap(raw),nil,nil,wrap(out),nil,wrap(2))
    check(P.revision==1,"原版确认抛光修复后通知界面刷新")
    check(raw.data.AbrasionSpeedMultiplier=="8" and out.data.AbrasionRadius=="1.8"
        and out.data.RepairMinimumDamage=="0.08" and out.data.Durability=="14","还原抛光石输入输出，保留实际消耗")
    local world=obj("world")
    function world:GlobalToLocalFloatBP(p) return p end
    function world:LocalToGlobalFloatBP(p) return p end
    local ctl=obj("ore",{CurrentVoxelWorld=world})
    local tool=obj("BP_Tool_RepairGreaseInjector_C",{Pressing=true,Holding=true})
    local bench=obj("BP_Workbench_C",{["Current Tool"]=tool,CurrentVoxelWorldCtl=ctl})
    registry.BP_GCMCPlayerController_C=obj("pc",{Pawn=bench,PlayerCameraManager={
        GetCameraLocation=function() return {X=-10,Y=0,Z=0} end}})
    local old=StaticFindObject
    local gap=false
    function StaticFindObject(k)
        if k:match("VoxelDataTools") then return {GetVoxelsValueAndMaterial=function(_,r,w,arr)
            assert(w==world)
            for i,v in ipairs(arr) do r[i]=wrap({Position=v,Value=(gap and v.X==1) and 1 or -1,Material=v.d}) end
        end} end
        if k:match("VoxelGCMC") then return {GetVoxelMaterialDamagedFromUV2X=function(_,d)return d end} end
        return old(k)
    end
    local hit={bBlockingHit=true,ImpactNormal={X=-1,Y=0,Z=0},ImpactPoint={X=0,Y=0,Z=0},Location={X=0,Y=0,Z=0}}
    local t=details({RepairMinimumDamage="0.08",RequiredConsumableType="RepairGreaseCan"})
    local can=details({RepairGreaseLimit="0.9"})
    local count,repaired,more,did,corrupt,depth=0,0,true,true,false
    local offsets={}
    function tool:ActualWork()
        count=count+1;assert(count<100)
        local args={false,wrap(world),false,wrap(hit),wrap(t),wrap(can),false,false,false,
            wrap(repaired),wrap(more),wrap(did),wrap(corrupt)}
        P.beforeInjection(table.unpack(args))
        local p=hit.ImpactPoint
        depth=p.X
        offsets[#offsets+1]={x=p.X,y=p.Y,z=p.Z}
        P.afterInjection(table.unpack(args))
        assert(hit.ImpactPoint.X==0 and hit.ImpactPoint.Z==0 and hit.Location.X==0 and hit.Location.Y==0 and hit.Location.Z==0)
        P.afterWork(wrap(tool))
    end
    can.data.RepairMinimumDamage="0.08"
    repaired=1
    for i=1,8 do tool:ActualWork() end
    local dirs,center={},0
    for _,v in ipairs(offsets) do
        assert(v.x==0)
        local r=math.sqrt(v.y*v.y+v.z*v.z)
        if r==0 then center=center+1 else
            assert(math.abs(r-1.5)<1e-6)
            dirs[("%.2f %.2f"):format(v.y,v.z)]=true
        end
    end
    local nr=0
    for _ in pairs(dirs) do nr=nr+1 end
    check(count==16 and nr==12 and center==4,"双速注射的 16 次处理覆盖中心与 12 个方向，最大半径约 3 格")
    P.reset();gap=true;offsets={}
    for i=1,8 do tool:ActualWork() end
    for _,p in ipairs(offsets) do assert(p.y==0 and p.z==0) end
    check(#offsets==16,"侧向空隙阻止扩散")
    P.reset();gap=false;count=0;repaired=0
    for _,n in ipairs({10,8,5,3,0,0}) do
        can.data.RepairMinimumDamage=tostring(n/100)
        can.data.RepairGreaseLimit=tostring(1-n/100)
        local prev=count
        tool:ActualWork()
        assert(count==prev+2 and P.limit==n/100 and depth==0)
        assert(can.data.RepairMinimumDamage==tostring(n/100) and t.data.RepairMinimumDamage=="0.08")
    end
    check(count==12,"六档修补脂只加速一次，跟随罐体下限并还原接触点")
    P.reset();offsets={}
    for i=1,7 do tool:ActualWork() end
    check(offsets[13].x==0 and offsets[14].x==2,"跳过已修好方向，整圈完成后才深入两格")
    gap=true;tool:ActualWork();assert(depth==0)
    gap=false;for i=1,7 do tool:ActualWork() end
    repaired=1;tool:ActualWork();assert(depth>0)
    hit.ImpactPoint.Y=3;tool:ActualWork()
    check(depth==0,"遇空隙停止深入，瞄准新位置从表面开始")
    count=0;more=false;tool:ActualWork();more=true
    did=false;tool:ActualWork();did=true
    corrupt=true;tool:ActualWork();corrupt=false
    tool.Pressing=false;tool:ActualWork();tool.Pressing=true
    for _,id in pairs(vars) do records:Remove(id) end
    char.CurrentIndulgence=nil;tool:ActualWork()
    check(count==5,"耗尽、未生效、腐化、松手和无茶时不追加注射")
    local voxels=array({})
    for x=-1,1 do for y=-1,1 do for z=-1,1 do
        voxels[#voxels+1]={X=x,Y=y,Z=z,d=0.5}
    end end end
    ctl["Output Data"]={TotalVoxelNum=27,Index_ToVoxelPositions=map({a={IntVectorArray=voxels}})}
    local sample=V.sample(ctl)
    local eye={X=30,Y=0,Z=0}
    local function cell(s,x,y,z) return s.occupied[(x*65536+y)*65536+z] end
    local front=V.visible(cell(sample,1,0,0),eye,sample.occupied,sample.span)
    check(sample.ratio==0.5 and sample.surface==0.5 and sample.inside==0.5 and #sample.points==26 and
        front.X==1.5 and not V.visible(cell(sample,-1,0,0),eye,sample.occupied,sample.span),
        "仅投影外露面，排除中心和背面")
    do
        local function mockWidget()
            local w={children={}}
            function w:SetBrushColor(c) self.color=c end
            function w:SetVisibility(n) self.visibility=n end
            function w:AddChildToCanvas(child)
                self.children[#self.children+1]=child
                child.slot={SetAutoSize=function()end,SetAlignment=function()end,
                    SetPosition=function(slot,p)slot.pos=p end,SetSize=function(slot,p)slot.size=p end}
                return child.slot
            end
            return w
        end
        widgets.make=mockWidget
        local find=StaticFindObject
        StaticFindObject=function(k)
            if k:find("WidgetLayoutLibrary") then return {GetViewportScale=function()return 2 end} end
            return find(k)
        end
        local points={}
        for i=1,102 do
            points[i]={x=0,y=i==1 and 14 or (i-1)*15,z=0,d=i==1 and 0.9 or 0.1,
                faces={{1,0,0}},k=i}
        end
        local v={world=world,canvas=mockWidget(),tiles={},sample={points=points,occupied={},span=1}}
        local pc={PlayerCameraManager={GetCameraLocation=function()return {X=10000,Y=0,Z=0} end}}
        function pc:ProjectWorldLocationToScreen(p,out) out.X=2*p.Y;out.Y=50;return true end
        assert(V.draw(v,pc)==0.9)
        local first=v.tiles[1]
        check(#v.tiles==96 and first.slot.pos.X==14 and v.tiles[2].slot.pos.X==30
            and first.slot.size.X==10 and first.slot.size.Y==10 and first.fill.color==high,
            "最多 96 个固定尺寸方块，跨网格重叠时保留较重位置")
        local border=first.w.children
        check(#border==5 and border[1].color[1]<0.02 and border[1].slot.size.Y==1
            and border[3].slot.size.X==1 and first.fill.slot.size.X==8 and first.fill.slot.size.Y==8,
            "四边细描边与透明中心分开绘制")
        v.sample.points={points[3]}
        V.draw(v,pc)
        check(first.fill.color==mid and v.tiles[2].w.visibility==1 and #v.canvas.children==96,
            "复用方块并在损伤减少时隐藏多余标记")
        v.sample.points={}
        assert(not V.draw(v,pc) and first.w.visibility==1)
        StaticFindObject=find
    end
    voxels[14].d=1;voxels[1].d=0
    local cached=V.sample(ctl,sample)
    check(cached.ratio==0.5 and cached.inside==1 and cached.surface==12.5/26 and #cached.points==25,
        "表面和内部各按全部格数平均，保留零损伤格并刷新材质读数")
    local aim=obj("handler",{HasExactOreHit=function()return true end,GetToolTraceHit=function()
        return {ImpactPoint={X=-1.5,Y=-1,Z=-1},ImpactNormal={X=-1,Y=0,Z=0},bBlockingHit=true}
    end})
    check(V.aim(cached,world,aim)==0 and V.hint("stone",cached,0.5,0):find("准星落点 0.00%%"),
        "已修复落点不吸附到邻近的破损处")
    P.reset()
    assert(not V.hint("grease",sample):find("×"))
    P.limit=0.08;P.depth=2
    check(V.hint("grease",sample)=="深入修补中  ·  脂罐下限 8%","修补脂待机和注射只显示提示与下限")
    local function shape(arr)
        ctl["Output Data"]={TotalVoxelNum=#arr,Index_ToVoxelPositions=map({a={IntVectorArray=arr}})}
        return V.sample(ctl)
    end
    local void={}
    for x=-2,2 do for y=-2,2 do for z=-2,2 do
        if x~=0 or y~=0 or z~=0 then
            void[#void+1]={X=x,Y=y,Z=z,d=math.max(math.abs(x),math.abs(y),math.abs(z))==2 and 0 or 1}
        end
    end end end
    local closed=shape(void)
    check(closed.surface==0 and closed.inside==1 and #closed.points==0 and closed.ratio==26/124,
        "密闭空腔的破损归入内部，不生成外层标记")
    local sheet=shape({{X=0,Y=0,Z=0,d=0.9},{X=2,Y=1,Z=0,d=0}})
    check(sheet.inside==nil and V.status(sheet):find("内部 —") and
        not V.visible(cell(sheet,0,0,0),{X=10,Y=3,Z=0},sheet.occupied,sheet.span),
        "无内部时显示横线，斜视遮挡不能穿过前方格子")
    local separated=shape({{X=0,Y=0,Z=0,d=0.6},{X=1,Y=0,Z=0,d=0.8}})
    check(V.visible(cell(separated,0,0,0),{X=0,Y=0,Z=10},separated.occupied,separated.span).Z==0.5,
        "转动视角后外露面随之变化")
    ctl["Output Data"]={TotalVoxelNum=27,Index_ToVoxelPositions=map({a={IntVectorArray=voxels}})}
    ctl["Output Data"].TotalVoxelNum=28
    function ctl:GetDamagedRatio(result) result.Value=0.3 end
    sample=V.sample(ctl)
    check(sample.ratio==0.3 and #sample.points==0,"采样不全时仅显示原版破损率")
    StaticFindObject=old
    registry.BP_GCMCPlayerController_C=nil
end
do
    local P=load("gameplay/purification",R,tea,{green={},color=function(x)return x end})
    local oldName=FName
    function FName(x) return {ToString=function()return x end} end
    local function effects(t)
        return {Contains=function(_,key)return t[key:ToString()]~=nil end,
            Remove=function(_,key)t[key:ToString()]=nil end}
    end
    local actor=obj("facet",{CurrentActivationEffectId=FName("WorkRange"),AnomalyVariantRatio=1})
    local pool={WorkRange=5,Other=10}
    cfg.GemAnomalyVariantDebuffsPool=effects(pool)
    local values={WorkRange=5,OverallSell=66,Other=-2}
    local function finish() P.finish(wrap(actor),nil,nil,wrap(effects(values))) end
    char.CurrentIndulgence=item
    finish()
    assert(values.WorkRange)
    char.CurrentIndulgence=silver
    for _,id in pairs(vars) do records:Add(id,clock.day+1) end
    save.InSaving=true;finish();save.InSaving=false
    C.state="off";finish();C.state="pending";finish();C.state="on"
    check(values.WorkRange==5,"杨枝甘露、保存中和停用时不净化")
    local function id()return actor.CurrentActivationEffectId:ToString()end
    actor.CurrentActivationEffectId=FName("OverallSell")
    assert(not pcall(finish) and values.OverallSell==66)
    actor.CurrentActivationEffectId=FName("WorkRange")
    local fail=effects(values)
    fail.Remove=function() error("readonly") end
    check(not pcall(P.finish,wrap(actor),nil,nil,wrap(fail)) and id()=="WorkRange","输出不可写时还原标识")
    finish();finish()
    check(id()=="None" and not values.WorkRange and pool.WorkRange==5 and values.Other==-2
        and values.OverallSell==66 and actor.AnomalyVariantRatio==1,"仅移除抽中的异常，不按符号或池全量过滤")
    local before=FText
    FText=function(v)return v end
    local text={SetText=function(self,v) self.val=v end,SetColorAndOpacity=function() end}
    local row=obj("row",{class="WBP_DetailItem_C",RedText=true,Text={TextBlock=text},
        CodexStringID=FName("Process_MineralProperty_Activation")})
    local ctx=wrap({EstimateRows={GetChildrenCount=function()return 1 end,GetChildAt=function()return row end}})
    P.preview(ctx,nil,nil,wrap(false));assert(row.RedText)
    P.preview(ctx,nil,nil,wrap(true))
    check(not row.RedText and text.val=="活化异常已抑制","伯牙绝弦原版预览提示")
    for _,id in pairs(vars) do records:Remove(id) end
    char.CurrentIndulgence=nil;FName=oldName;FText=before
end
local gem=obj("gem")
cfg.GemMaterial=typeList({gem})
cfg.MineralQualityFactor_Trade=map({1,1,1,1.8,2.5,6})
function tableData:ForEachRow(f)
    f("Ruby",{MaterialIndex=2,Price=3,PriceExponent=1,OreAsMaterial=gem,GemRank=2,bEnableQuality=true,MineralName="红宝石"})
    f("Iron",{MaterialIndex=3,Price=0,PriceExponent=1,OreAsMaterial=obj("iron"),GemRank=0,MineralName="铁"})
end
local groups={}
for i=1,6 do
    groups[i]={GroupId=i,VoxelPositions={1,2},MineralIdentificationInfo={MineralName="Ruby",MineralQuality=i,bAnomalyVariant=i==6}}
end
local output=obj("data",{Index_MaxVoxelNum=2,Map_IndexToVoxelNum=map({[2]=12,[3]=35}),
    Map_IndexToVoxelDamagedRatio=map({[2]=0.1}),ContinuousMineralVoxelGroups=array(groups)})
local ore=obj("ore",{["Output Data"]=output})
local result=load("estimation/minerals",R).scan(ore)
check(#result.groups==6 and result.weight==12 and result.activation and result.groups[1].damage==nil and not result.other,"全部品质及同矿物破损不误分摊")
local W=load("ui/widgets",R)
local V=load("ui/insight",R,W,tea)
local function lines(data,inline,eligible,best,msg)
    local rows={}
    V.describe(data,inline,eligible,best,msg,function(value,color,size)
        assert(size<=13)
        rows[#rows+1]=value
    end)
    return rows
end
local rock={groups={},weight=36,total=3587,complete=true}
for i,w in ipairs({23,6,7}) do
    rock.groups[i]={quality=i==3 and "普通" or "优良",name="铍铝镁锌石",weight=w,price=({2681,467,439})[i]}
end
local rows=lines(rock,true,false)
check(#rows==4 and rows[1]:find("36g   ≈$3,587",1,true) and rows[2]:find("23g  ≈$2,681",1,true) and rows[4]:find("7g  ≈$439",1,true),"多晶体汇总和单颗估价均标注货币符号")
local single={groups={{quality="完美",name="鸽血红宝石",weight=159,price=110939,damage=0.049,active=true}}}
rows=lines(single,true,true,{method="圆形明亮式切割法",score=205,rank="SSS",price=300000,weight=97,retention=0.61,delta=105532})
check(#rows==3 and rows[1]:find("圆形明亮式") and rows[2]:find("205分 SSS") and rows[3]:find("≈$300,000",1,true) and rows[3]:find("+$105,532",1,true)
    and not table.concat(rows):find("鸽血红"),"单颗详情只追加推荐、成品和差额")
rows=lines(single,true,true,nil,"计算中")
check(#rows==1 and rows[1]=="计算中","等待时不重复原石详情")
rows=lines(single,false,false)
check(#rows==1 and rows[1]:find("活化") and rows[1]:find("损4.9%%") and rows[1]:find("≈$110,939",1,true),"无原版卡片时保留单颗成分与破损")
single.groups[1].price=nil
check(not lines(single,true,false)[1]:find("≈"),"岩石只含一颗晶体也保留条目，未知价格不显示")
local border={}
function border:SetBrushColor(c)self.color=c end
function border:SetPadding()end
function border:AddChild()end
local originalMake=W.make
W.make=function()return border end
check(W.background(nil,nil,0.68).color.A==0.68 and W.background(nil,nil).color.A==0.96,"附加面板半透明，设置背景不变")
W.make=originalMake
do
    local loadAsset,makeWidget=R.load,R.widget
    local details={}
    local children={}
    function children:ClearChildren()self.count=0 end
    function children:GetChildrenCount()return self.count end
    function children:GetChildAt(i)return details[i+1] end
    local panel={EstimateRows=children}
    function panel:AppendEstimatedAbilities(power,name,active)
        assert(power==6.075861 and name=="Ruby" and active==single.activation)
        children.count=#details
    end
    R.load=function()return obj("estimate")end
    R.widget=function()return panel end
    local function detail(title,num,warning)
        return obj("WBP_DetailItem_C",{MainText={ToString=function()return title end},
            Num={ToString=function()return num end},RedText=warning})
    end
    local estimate={method="圆形明亮式切割法",score=205,rank="SSS",price=78885,weight=37.075496,
        retention=0.607795,delta=66815,power=6.075861}
    single.majorName="Ruby"
    single.activation=false
    details={obj("WBP_GCMCTitleDeco_C"),detail("刻面宝石售价","+ 49%")}
    local function render()
        local texts,colors={},{}
        local function append(value,color,size,top,grade)
            texts[#texts+1]=value
            colors[#texts]=grade or color
        end
        V.describe(single,true,true,estimate,nil,append)
        V.abilityRows(nil,single,estimate,append)
        return texts,colors
    end
    local texts,tints=render()
    check(#texts==5 and texts[3]=="成品 ≈$78,885   (+$66,815)" and texts[4]=="预估能力：" and texts[5]=="刻面宝石售价    +49%"
        and tints[4]==4 and tints[5]==5,"预估能力单列，标题用卓越紫，能力用完美黄")
    estimate.delta=-1250
    check(render()[3]=="成品 ≈$78,885   (−$1,250)","负收益的符号在货币符号前")
    local titles={}
    V.describe(rock,true,true,estimate,nil,function(value,color,size,top)
        if value:find("矿物感知") or value:find("推荐") then titles[#titles+1]={color,size,top} end
    end)
    check(#titles==2 and titles[1][1]==titles[2][1] and titles[1][2]==titles[2][2] and titles[1][3]==titles[2][3],"矿物感知与推荐采用相同标题样式")
    single.activation=true
    details[3]=detail("测试属性","- 10 %",true)
    details[4]=detail("存在活化异常","",true)
    local multiple,colors=render()
    check(#multiple==7 and multiple[6]:find("测试属性    -10%",1,true) and colors[6]==5
        and multiple[7]:find("存在活化异常") and colors[7]==W.red,"多能力只标注一次，保留负值和红色活化提示")
    details[4].CodexStringID={ToString=function()return "Process_MineralProperty_Activation" end}
    records:Add(vars.Purification,51);records:Add(vars.Insight,51)
    local mixed,shades=render()
    check(#mixed==7 and mixed[6]==multiple[6] and mixed[7]=="活化异常已抑制" and shades[7]==W.green,
        "感知与净化同用只提示一次已抑制，不改其他负值")
    R.language="en"
    local eng=render()
    check(eng[1]:find("Recommended") and eng[3]:find("Finished") and eng[4]=="Estimated effects:"
        and eng[7]=="Quickening Anomaly suppressed","英文估价与活化异常抑制")
    R.language="zh"
    details={}
    check(render()[6]=="活化异常已抑制","叠加后无明细时不再提示随机异常")
    records:Remove(vars.Purification);records:Remove(vars.Insight)
    local empty=render()
    check(empty[4]=="预估能力：" and empty[5]=="暂无明细" and empty[6]:find("随机负面效果"),"缺少明细时不编造百分比")
    R.load,R.widget=loadAsset,makeWidget
end
local F=load("estimation/facets",R,C)
local ranks={"D","D","S","S","SS","SSS","SSS","SSS","SSS"}
for i,v in ipairs({0,70,100,105,115,130,150,155,205}) do
    assert(C.save(tostring(v),"on"))
    assert(F.rank(v,cfg)==ranks[i])
    local price,power=F.project(110,5,80,1.1,curve:GetFloatValue(v))
    assert(price==10+v and power==5*curve:GetFloatValue(v))
end
check(true,"九档评分、边界和单次倍率（模拟曲线）")
check(F.project(100,5,80,1,2,100.4)==201 and F.project(100,5,80,1,2,101)==200,"未取整价格回验及降级")
function ore:IsValidFacetTarget()return self.ready end
function ore:GetNetWeight(out)out.Value=100 end
local tableActor=obj("table",{State=3,EstimateWarmItems={},EstimateWarmNext=0,FacetEstimatePending=false})
local level=obj("Level")
function ore:GetOuter()return level end
local preview,blueprint,starts=nil,{},0
function StaticConstructObject(cls,outer,name,flags)
    assert(R.name(cls)=="facetClass" and outer==level and name==0 and flags==0x40)
    assert(not R.valid(preview),"上次预览未销毁")
    preview=setmetatable(obj("private"),{__index=blueprint})
    return preview
end
function blueprint:K2_DestroyActor()
    assert(self==preview and not self.EstimateStone)
    self.deleted=true
end
registry.BP_FacetingTable_C=tableActor
local key="Data_17_B034672D4F65A1A6CEF7DFB95097F2B0"
local methods={}
for i=1,2 do
    local name="method"..i
    methods[i]={[key]=obj(name,{class="BPPDA_Item_FacetMethod_C",Name={ToString=function() return name end},price=i*110})}
end
char.Items=map({[9]={ItemDatas_3_28F8F1D544E3D5116DBFFAA42FE6A953=array(methods)}})
function blueprint:StartFacetEstimateQueue()
    starts=starts+1
    self.EstimateWarmNext=0
    self.EstimateOre=self["Voxel World Ctl"]
    self.EstimateStone=obj("preview",{SetOwner=function(stone,t) stone.owner=t end})
    self.EstimateWarmItems=methods
end
function blueprint:AdvanceFacetEstimateQueue()self.EstimateWarmNext=self.EstimateWarmNext+1 end
function blueprint:ComputeFacetSortEstimate(m,out)
    self.scans=(self.scans or 0)+1
    assert(self["Voxel World Ctl"]==ore and self.EstimateStone.owner==self)
    if self.fail then error("模拟预览失败") end
    out.Valid=true;out.Price=m.price;out.Power=1
end
function blueprint:GetEstimateWeight(m)return m.weight or 75 end
function blueprint:GetVoxelWorldGemSellPriceAndPower(preview,m,stone,out)
    assert(preview and stone==self.EstimateStone)
    self.quotes=(self.quotes or 0)+1
    out.FinalPrice=m.raw or m.price/1.1
end
function blueprint:ResetFacetEstimates()self.EstimateStone=nil;self.EstimateOre=nil;self.EstimateWarmItems={} end
local signature=F.signature(char)
local function complete(engine)
    local count=0
    while engine.pending() do
        local id,best,message=engine.tick()
        count=count+1
        if id then return id,best,message,count end
        assert(count<1000)
    end
end
assert(not F.begin(ore,"bad",signature));F.tick()
check(not preview,"不满足条件不模拟")
ore.ready=true
check(F.begin(ore,"none","")=="暂无已解锁的标准切法" and not F.pending(),"无已解锁切法")
tableActor.FacetStone=obj("actual")
F.begin(ore,"busy",signature)
local _,busyBest=complete(F)
check(busyBest.method=="method2" and not R.valid(preview) and not tableActor.EstimateStone
    and R.name(tableActor.FacetStone)=="actual","退出后 State=3 且加工石仍有效，照常推荐")
tableActor.FacetStone=nil
F.begin(ore,"partial","method1")
local _,partial=complete(F)
check(partial.method=="method1","跳过未解锁切法")
F.begin(ore,"score",signature);F.tick();C.score=105;F.tick()
check(not F.pending() and not R.valid(preview),"改变预估评分时取消在途任务")
C.score=205
assert(F.begin(ore,"ok",signature))
local id,best=complete(F)
check(id=="ok" and best.method=="method2" and best.retention==0.75 and not R.valid(preview),"逐帧优选与清理")
assert(F.begin(ore,"fail",signature));F.tick();preview.fail=true
assert(not pcall(F.tick))
F.cancel()
check(not R.valid(preview) and not preview.EstimateStone,"异常时销毁独立预览")
assert(F.begin(ore,"cancel",signature));F.tick()
tableActor.EstimateStone=obj("real")
F.cancel()
check(not R.valid(preview) and tableActor.EstimateStone:GetAddress()=="real","取消只清理自己的预览")
do
    local construct=StaticConstructObject
    StaticConstructObject=function()return nil end
    F.begin(ore,"failed-start",signature)
    local _,best,message=complete(F)
    check(not best and message=="暂时无法生成刻面预览" and R.name(tableActor.EstimateStone)=="real","独立预览创建失败不借用实体台")
    StaticConstructObject=construct
end
local target=load("gameplay/target",R)
local function visible(name,params)
    local w=obj(name,params)
    function w:IsInViewport()return true end
    function w:IsVisible()return true end
    return w
end
local pc=obj("controller")
local function scene(class,params,expected)
    pc.Pawn=obj(class,params)
    assert(target(pc)==expected,class)
end
local card=visible("card",{["Voxel World Ctl"]=ore})
function FindAllOf()return {} end
scene("BP_ReceptionTable_C",{WBP_ReceptionTable_OreMerchant=visible("shop"),CurrentClickedOre=ore},ore)
scene("BP_ReceptionTable_C",{WBP_ReceptionTable_OreMerchant=visible("shop"),QuickPurchaseHoveredOre=ore},ore)
scene("BP_BuyOreWorkPawn_C",{WBP_BazaarHoverOre=visible("hover"),["Hit Actor"]=ore,Ores={ore}},ore)
scene("BP_BuyOreWorkPawn_C",{WBP_BazaarHoverOre=visible("hover"),["Hit Actor"]=obj("desk"),Ores={ore}},nil)
scene("BP_OreStorage_C",{["WBP Storage Click Ore"]=card},ore)
scene("BP_Workbench_C",{WBP_Workbench=visible("work"),CurrentVoxelWorldCtl=ore},ore)
scene("BP_WorkPawn_Auction_C",{SessionSelected=true,WBP_Auction=visible("bid"),CurrentLot={
    Ore_VoxelWorldCtl_5_D0CCD18644847C35E9DA699D56F41C07=ore}},ore)
scene("BP_Monolith_C",{FacilityId={ToString=function()return "催化石碑" end},RitualState=3,
    WBP_Monolith=visible("done"),SelectedOre=ore},ore)
function FindAllOf()return {card} end
scene("BP_FacetingTable_C",{State=2,WBP_Facet_SelectMethod=visible("methods"),EstimateOre=ore},nil)
scene("BP_FacetingTable_C",{State=2,WBP_Facet_SelectMethod=visible("free",{FreeFacetOn=true}),EstimateOre=ore},nil)
scene("BP_FacetingTable_C",{State=1,WBP_Facet_SelectMethod=visible("methods"),EstimateOre=ore},nil)
scene("BP_FacetingTable_C",{State=3,WBP_Faceting=visible("cutting")},nil)
check(true,"切换场景，选法及加工时即使旧卡片可见也不显示感知")
do
    local previous=obj("previous")
    tableActor.State=2
    tableActor.FacetStone=obj("working")
    tableActor.EstimateStone=obj("separate")
    tableActor.EstimateOre=previous
    tableActor["Voxel World Ctl"]=previous
    tableActor.WBP_Facet_SelectMethod=visible("methods")
    tableActor.EstimateWarmNext=2
    tableActor.FacetEstimatePending=true
    local function unchanged()
        return R.name(tableActor.FacetStone)=="working" and R.name(tableActor.EstimateStone)=="separate"
            and tableActor.EstimateOre==previous and tableActor["Voxel World Ctl"]==previous
            and tableActor.EstimateWarmNext==2 and tableActor.FacetEstimatePending
    end
    assert(F.begin(ore,"selected",signature))
    F.tick()
    assert(unchanged() and preview["Voxel World Ctl"]==ore)
    local _,best=complete(F)
    check(unchanged() and best.method=="method2","实体台选法、预览和排队期间独立估价，不改变原队列")
    registry.BP_FacetingTable_C=nil
    F.begin(ore,"no-table",signature)
    local _,independent=complete(F)
    check(independent.method=="method2","无需查找关卡中的实体刻面台")
    registry.BP_FacetingTable_C=tableActor
end
do
    -- 53 种切法中首尾同价，最后一项更重。用逐项报价作基准。
    for i=3,53 do
        local name="method"..i
        methods[i]={[key]=obj(name,{class="BPPDA_Item_FacetMethod_C",Name={ToString=function()return name end},
            price=i==53 and 1100 or 53-i+10,weight=i==53 and 82 or 75})}
    end
    methods[1][key].price=1100
    local all=F.signature(char)
    for _,score in ipairs({0,70,100,105,115,130,150,155,205}) do
        C.score=score
        local expected
        for _,entry in ipairs(methods) do
            local m=entry[key]
            local value,power=F.project(m.price,1,m.weight or 75,1.1,curve:GetFloatValue(score),m.price/1.1)
            if not expected or value>expected.price or (value==expected.price and (m.weight or 75)>expected.weight) then
                expected={method=m:GetFullName(),price=value,power=power,weight=m.weight or 75}
            end
        end
        assert(F.begin(ore,"batch",all))
        local _,winner,_,ticks=complete(F)
        assert(winner.method==expected.method and winner.price==expected.price and winner.power==expected.power and winner.weight==expected.weight)
        assert(preview.scans==53 and preview.quotes==2 and ticks>=15 and ticks<=54)
        if score==205 then print("53 methods: ticks="..ticks.." scans="..preview.scans.." quotes="..preview.quotes) end
    end
    check(true,"九档分数分批推荐与全量报价一致，同价选更重的切法")
    local savedClock=os.clock
    local elapsed=0
    os.clock=function()elapsed=elapsed+0.003;return elapsed end
    local slow=load("estimation/facets",R,C)
    os.clock=savedClock
    slow.begin(ore,"slow",all);slow.tick();slow.tick()
    check(preview.scans==1 and slow.pending(),"耗时超过预算时主动让出本轮")
    slow.cancel()
    for i=53,3,-1 do methods[i]=nil end
    methods[1][key].price=110
end
local hooks={}
function RegisterHook(path,f)hooks[path:match(":(.+)$")]=f end
function RegisterLoadMapPreHook(f)hooks.map=f end
function LoopInGameThreadWithDelay(n,f)hooks[n]=f end
local nativeLoad=loadfile
local view={}
function loadfile(file,...)
    if file:match("core/compat.lua$") then
        return function() return {check=function()return true end} end
    end
    if file:match("ui/insight.lua$") then
        return function()return {
            close=function()view={} end,clear=function()return false end,
            show=function(_,_,_,best,msg)view={best=best,msg=msg} end
        }end
    end
    if file:match("management/config.lua$") then return function()return C end end
    return nativeLoad(file,...)
end
dofile(root.."main.lua")
loadfile=nativeLoad
hooks.map()
check(hooks[240] and hooks[600] and hooks[120] and hooks[50] and hooks[16],"独立入口与事件注册")
pc.Pawn=obj("BP_OreStorage_C",{["WBP Storage Click Ore"]=card})
registry.BP_GCMCPlayerController_C=pc
registry.BP_ReceptionTable_C=obj("reception")
char.CurrentIndulgence=item
output.TotalVoxelNum=47
output.TotalAnomalyVariantVoxelNum=2
output.ImpurityRate=0
output.CorruptedRatio=0
hooks[600]();hooks[120]()
for i=1,4 do hooks[16]() end
check(view.best and view.best.method=="method2" and not view.msg and tableActor.FacetEstimatePending,
    "详情卡直接显示推荐，不等待实体刻面台释放")
pc.Pawn=obj("BP_FacetingTable_C")
hooks[120]()
check(not view.best and not view.msg,"进入刻面台即关闭推荐")
local function reopen()
    pc.Pawn=obj("BP_FacetingTable_C")
    hooks[120]()
    pc.Pawn=obj("BP_OreStorage_C",{["WBP Storage Click Ore"]=visible("new-card",{["Voxel World Ctl"]=ore})})
    hooks[120]()
end
local function recomputed()
    local before=starts
    assert(not view.best)
    for i=1,5 do hooks[16]() end
    return view.best and starts==before+1
end
local before=starts
reopen()
check(view.best and starts==before,"同一原石换卡片命中缓存，无需重建刻面队列")
pc.Pawn=obj("BP_FacetingTable_C")
hooks[120]()
hooks.RecalculateOreInfoAndGroups(wrap(ore))
reopen()
check(recomputed(),"非当前原石加工后清除历史推荐")
hooks.CalculateOreInfo(wrap(ore))
hooks[120]()
check(recomputed(),"当前原石重算时失效")
assert(C.save("105","on"))
reopen()
check(recomputed() and view.best.score==105,"修改分数后不沿用旧结果")
registry.BP_OreStorage_C=obj("store",{GetArrangeQuote=function(_,_,_,out)out.HasPrice=true;out.Quote=100 end})
reopen()
check(recomputed() and view.best.delta==view.best.price-100,"仓库报价变动触发重算")
local third="method3"
methods[3]={[key]=obj(third,{class="BPPDA_Item_FacetMethod_C",Name={ToString=function()return third end},price=330})}
reopen()
check(recomputed() and view.best.method==third,"新切法解锁后重算")
hooks.map();hooks[600]();reopen()
check(recomputed(),"切换地图清除缓存")
