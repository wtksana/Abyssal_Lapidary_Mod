-- Exercise the real order state machine without spawning any game objects.
local dir='src/MineralHunterUpgrades/Scripts/'
local C=dofile(dir..'core/rules.lua')
local realClock=os.clock
local now=0
os.clock=function()return now end
local balance,day,live,opened=50000,12,true,true
local meta={}
function meta:Contains(key)return self[key]~=nil end
function meta:Remove(key)self[key]=nil end
function meta:Add(key,v)self[key]=v end
function meta:Find(key)return {get=function()return self[key]end}end
local h={State={Orders={},TopicIndices=meta}}
function h:GetQuote()return {bValid=true,BasePrice=2200}end
function h:ReadLicenseLevel()return 9 end
function h:GetToday()return day end
function h:GetDailyOrderLimit()return 9 end
function h:GetOrdersToday()return #self.State.Orders end
function h:GetCooldownLeft()return 0 end
function h:ReadBalance()return balance end
function h:DebitPayment(n)
    assert(n<=balance)
    balance=balance-n
    return true
end
function h:RefreshBasket()end
local U={h=h,levels={4,2,5,2,5,4,4,5},live=function()return live end}
local R={tr=function(a)return a end,same=function(a,b)return a==b end,log=function()end}
local guid={A=1,B=2,C=3,D=4}
function StaticFindObject()return {NewGuid=function()return guid end}end
local names={}
function FName(a)
    names[a]=names[a] or {ToString=function()return a end}
    return names[a]
end
EFindName={}
local valid=true
local G={catalog=function()return {}end,options=function()return {1}end}
function G.start(j)
    j.attempt=j.attempt+1
    j.seed=j.attempt
    j.actor=true
end
function G.dispose(j)j.actor=nil end
function G.poll(j)return valid,({19,17,113,8,22,30})[j.attempt],6 end
function G.draft(j)return {Seed=j.seed,MineralName={ToString=function()return j.spec.name end}}end
local O=assert(loadfile(dir..'orders/contracts.lua'))(R,C,U,G)
local spec={name='Ruby',m=5,a=2,q=6,license=3}
local function begin()O.begin(spec,18150,function()return opened end,function()end)end
local function ticks(n)for _=1,n do O.tick() end end
local function unchanged()
    assert(not U.job and not U.lock and #h.State.Orders==0 and balance==50000)
    for k in pairs(meta) do assert(type(k)=='string') end
end
begin()
assert(not pcall(begin))
O.cancel()
unchanged()
begin()
now=6
ticks(1)
unchanged()
begin()
valid=false
ticks(25)
unchanged()
valid=true
begin()
ticks(11)
balance=1
ticks(1)
assert(balance==1)
balance=50000
unchanged()
begin()
day=13
ticks(1)
unchanged()
begin()
live=false
ticks(1)
live=true
unchanged()
begin()
opened=false
ticks(1)
opened=true
unchanged()
setmetatable(h.State.Orders,{__newindex=function()error('cannot append')end})
begin()
ticks(12)
unchanged()
setmetatable(h.State.Orders,nil)
begin()
ticks(12)
local o=assert(h.State.Orders[1])
assert(balance==31850 and o.PricePaid==18150 and o.Seed==3 and o.DueDay==14 and O.pending()==1)
local read=O.read(o)
assert(read.m==5 and read.a==2 and read.q==6 and read.grams==113)
o.State=1
U.delivery={h=h,failed=true,guid='MHU_00000001000000020000000300000004'}
O.refund()
assert(balance==50000 and not pcall(O.refund) and O.pending()==0 and O.read(o)==nil)
os.clock=realClock
print('OK order cancellation, limits, late balance checks, rollback, winner metadata and single refund')


-- Existing saves had levels but no historical total. Record the transition only on purchase.
local upgrades=assert(loadfile(dir..'gameplay/cooperation.lua'))(R,C)
upgrades.h=h
upgrades.live=function()return true end
upgrades.levels={4,0,5,0,0,0,0,0}
upgrades.house={}
function upgrades.house:GetUpgradeLevel(k)
    assert(k.FieldId==FName("Grade"))
    return upgrades.levels[2]
end
function upgrades.house:SetUpgradeLevel(k,l) upgrades.levels[2]=l end
local fail=false
function upgrades.apply()
    if fail then fail=false;error("simulated") end
end
assert(upgrades.spent()==115000)
balance=14999
assert(not pcall(upgrades.upgrade,2) and upgrades.spent()==115000)
balance=60000
fail=true
assert(not pcall(upgrades.upgrade,2) and balance==60000 and upgrades.spent()==115000)
assert(not meta:Contains(FName("MHU_CooperationSpent")))
upgrades.upgrade(2)
assert(upgrades.spent()==130000 and balance==45000)
fail=true
assert(not pcall(upgrades.upgrade,2) and balance==45000 and upgrades.spent()==130000)
upgrades.upgrade(2)
assert(upgrades.spent()==175000 and balance==0)
print("OK legacy investment, insufficient funds, upgrade rollback and mixed pricing")
