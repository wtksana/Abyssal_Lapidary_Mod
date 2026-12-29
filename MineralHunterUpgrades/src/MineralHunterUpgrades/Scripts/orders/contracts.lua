local R,C,U,G=...
local O={}
local tr=R.tr
local function token(o)
    local g=o.OrderGuid
    return FName(('MHU_%08X%08X%08X%08X'):format(g.A&0xffffffff,g.B&0xffffffff,g.C&0xffffffff,g.D&0xffffffff),EFindName.FNAME_Add)
end
function O.read(o)
    local m=U.h.State.TopicIndices
    local k=token(o)
    if m:Contains(k) then
        local value=m:Find(k):get()
        local s=C.decode(value%1000)
        s.grams=value//1000
        s.name=o.MineralName:ToString()
        s.special=o.bSpecial
        return s
    end
end
function O.pending(clean)
    local n=0
    local st=U.h.State
    for i=1,#st.Orders do
        local o=st.Orders[i]
        if O.read(o) then
            if o.State~=2 then n=n+1
            elseif clean then st.TopicIndices:Remove(token(o)) end
        elseif o.State~=2 and o.bSpecial then
            for _,a in ipairs(C.sources) do if a[1]==o.MineralName:ToString() then n=n+1 end end
        end
    end
    return n
end
local function now() return os.clock() end
O.special=G.special
function O.available(s,source)
    local h=U.h
    if s.special then
        if not source or source.license~=s.license or h:ReadLicenseLevel()<source.license
            or (s.q>1 and not source.quality) or (s.a>0 and not source.activation) then return false end
        local leads=h:GetTodayLeads()
        local found=false
        for i=1,#leads do
            if leads[i]:get():ToString()==s.name then found=true;break end
        end
        if not found then return false end
        -- Zero cooldown still permits just one purchase of each lead per day.
        local orders,today=h.State.Orders,h:GetToday()
        for i=#orders,1,-1 do
            local o=orders[i]
            if o.bSpecial and (not source.repeatable or o.OrderDay==today)
                and o.MineralName:ToString()==s.name then return false end
        end
    end
    return h:GetCooldownLeft(FName(s.name),s.special==true,s.license)==0
end
function O.quote(s)
    local qt=U.h:GetQuote(FName(s.name),s.special==true,s.special and 0 or s.q-1)
    assert(qt.bValid and qt.BasePrice>0,tr("货源已变化，请刷新。","Source changed. Refresh the list."))
    s.auction=qt.bAuctionSource
    return C.quote(qt.BasePrice,s.q,s.m,s.a,U.levels[8])
end
local function check(j)
    local s,h=j.spec,U.h
    assert(U.live() and not U.retiring and R.same(h,j.h) and h:GetToday()==j.day and j.open(),tr("委托已取消","Order cancelled"))
    assert(not U.lock and s.m<=U.levels[3] and s.a<=U.levels[4] and s.q<=4+U.levels[2])
    assert(h:ReadLicenseLevel()>=math.max(s.license,C.license[s.q]),tr("执照等级不足","License required"))
    local source=s.special and G.special(s.name)
    assert(O.available(s,source),tr("线索不可用或寻矿冷却中","Lead unavailable or cooling down"))
    if s.special and j.choice then assert(R.same(source.ore,j.choice.ore),"Source changed") end
    assert(h:GetOrdersToday()<h:GetDailyOrderLimit(),tr("今日委托已满","Daily limit reached"))
    assert(O.quote(s).total==j.total and h:ReadBalance()>=j.total,tr("请核对报价及余额","Check price and funds"))
end
function O.begin(s,total,open,notify)
    assert(not U.job)
    local j={spec=s,h=U.h,day=U.h:GetToday(),total=total,open=open,notify=notify,attempt=0}
    check(j)
    j.cat=G.catalog(s.special)
    j.options=G.options(j.cat,s)
    j.start=now()
    U.job=j
    notify(tr("正在寻找符合条件的矿石…","Searching for matching ore…"))
end
function O.cancel(msg)
    local j=U.job
    U.job=nil
    if j then
        G.dispose(j)
        if msg and j.open() then j.notify(msg) end
    end
end
local function commit(j)
    check(j)
    local h=U.h
    local o=G.draft(j)
    o.OrderGuid=StaticFindObject('/Script/Engine.Default__KismetGuidLibrary'):NewGuid()
    o.bSpecial=j.spec.special==true;o.OrderDay=j.day;o.DueDay=j.day+1;o.PricePaid=j.total;o.State=0
    local k=token(o)
    local st=h.State
    local n=#st.Orders
    assert(not st.TopicIndices:Contains(k))
    U.lock=true
    local paid=false
    local ok,err=pcall(function()
        st.TopicIndices:Add(k,j.grams*1000+C.encode(j.spec))
        assert(h:DebitPayment(j.total),tr('付款失败','Payment failed'))
        paid=true
        st.Orders[n+1]=o
    end)
    if not ok then
        if paid then assert(h:DebitPayment(-j.total),'Refund failed') end
        if st.TopicIndices:Contains(k) then st.TopicIndices:Remove(k) end
    end
    U.lock=false
    if not ok then error(err,0) end
    U.job=nil
    R.log(('order %s seed=%d cost=%d day=%d'):format(j.spec.name,j.seed,j.total,j.day))
    j.notify(tr('委托成功，次日领取。','Order placed. Collect tomorrow.'),true)
end
local function search(j)
    if not U.live() or not j.open() or U.retiring or not R.same(j.h,U.h) or U.h:GetToday()~=j.day then O.cancel();return end
    if (not j.actor and (j.attempt>=12 or #j.options==0)) or now()-j.start>5 then
        O.cancel(tr('寻矿失败，未扣款或占用次数。可重试或降低要求。','No match. No charge or quota used. Retry or relax requirements.'))
        return
    end
    if not j.actor then G.start(j);return end
    local result,w,q=G.poll(j)
    if result==nil then return end
    G.dispose(j)
    if result then
        R.log(('verified %s %dg Q%d mode=%d attempt=%d expanded=%s'):format(j.spec.name,w,q,j.spec.a,j.attempt,j.expand and j.expand.tier or "none"))
        if C.record(j,w,q) then
            local best=j.best
            j.grams,j.choice,j.seed,j.rock,j.expand=best.grams,best.choice,best.seed,best.rock,best.expand
            R.log(('survey %s %d candidates, selected %dg'):format(j.spec.name,j.samples,j.grams))
            commit(j)
        end
    end
end
function O.tick()
    if not U.job then return end
    local ok,err=pcall(search,U.job)
    if not ok then
        R.log('search '..tostring(err))
        O.cancel(tostring(err):gsub('^.-%.lua:%d+: ',''))
    end
end
-- The native basket spawner and the search spawner consume different random draws.
-- Hold the basket until a replay through the search path has passed verification.
local function find(j)
    local orders=j.h.State.Orders
    for i=1,#orders do
        local o=orders[i]
        if o.State==1 and token(o):ToString()==j.guid then return o end
    end
end
function O.capture()
    if U.delivery or not U.ready or not R.valid(U.h) then return end
    local h=U.h
    local old=h.BasketOre
    if not R.valid(old) or (R.same(old,O.approved) and R.name(old)==O.identity) or not U.live() then return end
    local o=h.PendingOrder
    local s=O.read(o)
    if not s or not R.same(old,h.PendingCtl) then return end
    local j={h=h,guid=token(o):ToString(),spec=s,start=now()}
    if not find(j) then return end
    U.delivery=j
    h.BasketOre=nil;h.bClaiming=true
    G.dispose({actor=old})
end
local function replay(j)
    local h=j.h
    if not R.same(U.h,h) or not R.valid(h) then U.delivery=nil;return end
    if not U.live() then return end
    local o=find(j)
    if not o then G.dispose(j);U.delivery=nil;h.bClaiming=false;return end
    if not j.actor then
        j.cat=G.catalog(j.spec.special)
        G.spawn(j,o)
        return
    end
    local ok,w,q=G.poll(j)
    if ok and j.spec.grams>0 and w~=j.spec.grams then ok=false end
    if ok then
        h.PendingCtl=j.actor
        h.bClaiming=false
        O.approved=j.actor;O.identity=R.name(j.actor)
        if not h:PlaceInBasket(j.actor,o.OrderGuid) then
            h.bClaiming=true;O.approved=nil;error('Cannot place verified ore')
        end
        U.delivery=nil
        R.log(('delivery %s %dg Q%d mode=%d seed=%d'):format(j.spec.name,w,q,j.spec.a,o.Seed))
    elseif now()-j.start>15 then error('Delivery timeout')
    elseif ok==false then
        j.retry=(j.retry or 0)+1
        if j.retry>=6 then error('Order replay failed validation') end
        G.dispose(j)
        j.modified=false
    end
end
function O.deliver()
    O.capture()
    local j=U.delivery
    if j and (not R.valid(j.h) or not R.same(U.h,j.h)) then U.delivery=nil;O.approved=nil;return end
    if not j or j.failed then return end
    local ok,err=pcall(replay,j)
    if not ok then
        j.failed=true
        R.log('Delivery blocked. Refund available in settings. '..tostring(err))
        G.dispose(j)
    end
end
function O.refund()
    local j=U.delivery
    assert(U.live() and j and j.failed and not U.lock and R.same(j.h,U.h))
    local o=assert(find(j))
    local h=U.h
    U.lock=true
    local price=o.PricePaid
    o.State=2
    local ok,paid=pcall(function()return h:DebitPayment(-price)end)
    if not ok or not paid then o.State=1;U.lock=false;error('Refund failed') end
    h.State.TopicIndices:Remove(token(o))
    o.PricePaid=0
    U.delivery=nil;U.lock=false;h.bClaiming=false
    h:RefreshBasket()
    return tr('已全额退款。','Full refund issued.')
end
return O
