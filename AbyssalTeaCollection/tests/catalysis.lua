local hooks={}
function RegisterHook(path,fn)
    local key=path:match(":(.+)$")
    assert(not hooks[key])
    hooks[key]=fn
end
local function ref(v)
    return {get=function()return v end,set=function(_,n)v=n end}
end
local day,minute,taken,busy=51,900,51,false
local clock={
    GetCurrentTotalDays=function()return day end,
    GetTimeOfDayInMinutes=function()return minute end
}
local R={first=function()return clock end,valid=function(x)return x~=nil end,
    busy=function()return busy end,log=function()end}
local T={disabled={},takenDay=function(k)assert(k=="catalysis");return taken end}
local K={signature=function(path)assert(not path:find("ConsumeMother"))end}
local A=assert(loadfile("src/AbyssalTeaCollection/Scripts/gameplay/catalysis.lua"))(R,T,K)
assert(not pcall(A.watch) and not next(hooks))
K.signature=function()end
A.watch();A.watch()
local inside,storage=true,{}
local function advance(n)
    local dt=ref(n)
    hooks.AdvanceStorageMineral(nil,ref(storage),nil,ref(inside),nil,dt)
    return dt:get()
end
local ore={MotherCorruptionSpreadProgressMinutes=0}
function ore:GetMotherStorageContext(r) r.IsInStorage=inside;r.StorageMgr=storage end
local ctl={OwnerVoxelWorldCtl=ore,credit=120}
function ctl:UpdateGameTime(n,now)
    self.credit=self.credit+n
    hooks.UpdateGameTime(ref(self),ref(n),ref(now))
end
local function spread(n)
    -- 模拟蓝图已写回的余量和原版分段求商。
    local r=(ore.MotherCorruptionSpreadProgressMinutes+n)%60
    ore.MotherCorruptionSpreadProgressMinutes=r
    local cycles=ref(math.floor((r+n)/60))
    hooks.ConsumeMotherCorruptionSpreadCycles(ref(ore),ref(n),cycles)
    return cycles:get()
end
assert(advance(60)==600 and advance(0)==0 and advance(-1)==-1 and advance(math.huge)==math.huge)
ctl:UpdateGameTime(6,900)
assert(ctl.credit==180)
assert(spread(5)==0 and spread(1)==1 and spread(6)==1 and spread(60)==10)
assert(spread(15)==2 and spread(15)==3)
for _,step in ipairs({0.25,1,2,3,5,6,10,12,15,30,60,90,120,180}) do
    ore.MotherCorruptionSpreadProgressMinutes=55
    local count=0
    for i=1,360/step do count=count+spread(step) end
    assert(count==60 and ore.MotherCorruptionSpreadProgressMinutes==55,step)
end
print("OK 催化仅放大新增进度，腐化之母按分段保留余量")
day,minute=52,10
assert(advance(18)==90 and advance(10)==10)
ctl:UpdateGameTime(18,1450)
assert(ctl.credit==270)
ore.MotherCorruptionSpreadProgressMinutes=0
assert(spread(18)==1 and ore.MotherCorruptionSpreadProgressMinutes==30)
day=53
assert(advance(60)==60 and advance(3000)==3000+9*1440)
day=51
assert(advance(18)==108)
day,minute=50,900
assert(advance(60)==60)
day=51
inside=false
assert(advance(60)==60 and spread(6)==0 and ore.MotherCorruptionSpreadProgressMinutes==36)
ctl:UpdateGameTime(6,900)
assert(ctl.credit==276)
inside=true
taken=nil;assert(advance(1)==1);taken=51
busy=true;assert(advance(1)==1);busy=false
T.blocked=true;assert(advance(1)==1);T.blocked=false
T.disabled.catalysis=true;assert(advance(1)==1);T.disabled.catalysis=false
print("OK 跨日只累计服用日交集，仓外、无记录、存读档和停用时不加速")
local original=ctl.UpdateGameTime
ctl.UpdateGameTime=function()error("changed")end
hooks.UpdateGameTime(ref(ctl),ref(1),ref(900))
assert(T.disabled.catalysis and R.problem=="catalysis" and advance(1)==1)
ctl.UpdateGameTime=original
T.disabled.catalysis=false
ctl:UpdateGameTime(1,900)
assert(ctl.credit==286)
print("OK 兼容检查先于注册，重复注册幂等，晶母回调异常后释放重入保护")
