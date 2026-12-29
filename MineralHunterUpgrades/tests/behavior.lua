local C=dofile('src/MineralHunterUpgrades/Scripts/core/rules.lua')
local caps={4,2,5,2,5,4,4,5}
local n,total=C.progress(caps)
assert(n==31 and total==589000)
local _,old=C.progress(caps,C.legacyPrices)
assert(old==469000)
local sums={63000,60000,81500,31500,71000,75000,56500,150500}
for i,a in ipairs(C.prices) do
    local sum=0
    assert(#a==caps[i])
    for k,v in ipairs(a) do
        assert(v>C.legacyPrices[i][k] and v%500==0)
        sum=sum+v
    end
    assert(sum==sums[i])
end
local base={600,1200,2200,3800,6000,9000,13000,18000,25000}
local count=0
for _,p in ipairs(base) do
    for auction=1,2 do for q=1,6 do for m=0,5 do for a=0,2 do for l=0,5 do
        local b=p*auction
        local price=C.quote(b,q,m,a,l)
        local sum=b+price.quality+price.weight+price.active
        assert(price.total==math.floor((sum*(100-5*l)+50)/100))
        assert(price.total==sum-price.off)
        local t=C.decode(C.encode({q=q,m=m,a=a}))
        assert(t.m==m and t.a==a and t.q==q)
        count=count+1
    end end end end end
end
assert(C.quote(13000,6,3,2,5).total==78000)
assert(C.quote(13000,6,5,2,5).total==107250)
assert(C.quote(50000,6,5,2,5).total==412500)
local s={name='Ruby',q=6,m=3,a=2}
for _,args in ipairs{{'Ruby',0,6,95,95},{'Ruby',90,5,90,90},
    {'Ruby',90,6,90,89},{'Ruby',90,6,90,0},{'Sapphire',90,6,90,90}} do assert(not C.accept(s,table.unpack(args))) end
assert(C.accept(s,'Ruby',1,6,1,1))
for m=0,5 do
    local job={spec={m=m}}
    local samples={12,25,8,12,26,15}
    for i=1,m+1 do
        job.seed=i
        assert(C.record(job,samples[i],6)==(i==m+1))
    end
    assert(job.best.grams==({12,25,25,25,26,26})[m+1])
    assert(job.best.seed==({1,2,2,2,5,5})[m+1])
end
s.a=1
assert(C.accept(s,'Ruby',80,6,80,0) and not C.accept(s,'Ruby',80,6,80,1))
assert(#C.sources==8 and C.cooldown[5][4]==0)
print('OK 31 upgrades, 589000 total, '..count..' prices and order round trips, single crystal checks')

local L=assert(loadfile("src/MineralHunterUpgrades/Scripts/ui/catalog.lua"))({tr=function(z)return z end},C)
for level=0,5 do
    local counts={small=0,medium=0,rare=0,normal=0}
    for roll=1,100 do
        local tier=C.rollSurvey(level,function(a,b)
            assert(a==1 and b==100 and level>0)
            return roll
        end) or "normal"
        counts[tier]=counts[tier]+1
    end
    local medium=level==0 and 0 or 5+2*level
    assert(counts.small==6*level and counts.medium==medium and counts.rare==level and counts.normal==100-medium-7*level)
    local rows=L.compare(3,level)
    for i,tier in ipairs({"small","medium","rare"}) do assert(rows[i+1][2]==counts[tier].."%") end
    for i,cap in ipairs(caps) do
        if level<=cap then
            for _,row in ipairs(L.compare(i,level)) do
                assert(#row==3 and (row[3]=="—")== (level==cap))
            end
        end
    end
end
local function min(a,b)return a end
local function max(a,b)return b end
assert(C.surveyUpper(23,nil)==23)
assert(C.surveyUpper(23,"small",min)==46 and C.surveyUpper(23,"small",max)==92)
assert(C.surveyUpper(23,"medium",min)==92 and C.surveyUpper(23,"medium",max)==184)
assert(C.surveyScale(3,"small",min)==1.10 and C.surveyScale(3,"small",max)==1.24)
assert(C.surveyUpper(23,"rare",min)==184 and C.surveyUpper(23,"rare",max)==276)
assert(C.surveyUpper(101,"rare",max)==1200)
assert(C.surveyUpper(150,"rare")==150 and C.surveyUpper(1418,"rare")==1418)
assert(C.surveyScale(3,"medium",min)==1.25 and C.surveyScale(3,"medium",max)==1.60)
assert(C.surveyScale(3,"rare",min)==1.80 and C.surveyScale(3,"rare",max)==2.40)
assert(not C.surveyScale(4,"rare") and not C.surveyScale(0,"medium") and not C.surveyScale(3,nil))
local job={spec={m=1},seed=1,expand={tier="rare",upper=253}}
assert(not C.record(job,213,6))
job.seed=2; job.expand={tier="small",upper=69}
assert(C.record(job,12,6) and job.best.expand.upper==253 and job.best.seed==1)
print("OK per-tier odds, UI, scale bounds, large templates and winner replay parameters")

local G=assert(loadfile("src/MineralHunterUpgrades/Scripts/generation/ore.lua"))({
    valid=function(x) return x and x.valid end, name=function(x) return x.name end
})
local clock,now=os.clock,0
os.clock=function()return now end
local destroyed=0
local function candidate()
    local actor={valid=true,name="candidate",Initial_OreInfoSet=true,
        CustomDestroy=function() destroyed=destroyed+1 end}
    local j={actor=actor}
    G.dispose(j)
    assert(not j.actor)
    G.dispose(j)
    return actor
end
local busy=candidate()
busy.Calculating=true
candidate().valid=false
candidate().name="reused"
for i=1,6 do candidate() end
assert(G.cleanup()==7 and destroyed==0)
now=0.25
assert(G.cleanup()==1 and destroyed==6)
busy.Calculating=false
assert(G.cleanup()==0 and G.cleanup()==0 and destroyed==7)
os.clock=clock
print("OK deferred candidate cleanup and invalid or reused actors")
