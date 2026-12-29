local R,C,K=...
local U={levels={}}
local id='MineralHunterUpgrades'
local function spentKey() return FName('MHU_CooperationSpent',EFindName.FNAME_Add) end
function U.spent()
    local meta=U.h.State.TopicIndices
    local k=spentKey()
    if meta:Contains(k) then return meta:Find(k):get() end
    local _,spent=C.progress(U.levels,C.legacyPrices)
    return spent
end
local function key(i)
    return {FacilityId=FName(id,EFindName.FNAME_Add),FieldId=FName(C.ids[i],EFindName.FNAME_Add)}
end
function U.level(i) return U.house:GetUpgradeLevel(key(i)) end
local function modifier(attr,amount)
    local c=U.character
    c:ClearAttributeModifiersBySource(attr,id)
    if amount>0 then
        c:AddOrRemoveModifier(true,attr,{Source=id,Operation=0,Value=amount,Duration=-1,
            RemainingTime=-1,bStackable=false,bDestroyNextDay=false},false)
    end
end
local function supplement(h,count)
    local state=h.State
    if count<=0 or state.LeadDay~=h:GetToday() then return end
    local seen,pool={},{}
    for i=1,#state.DrawnLeads do seen[state.DrawnLeads[i]:ToString()]=true end
    local list=h.Config.Specials
    for i=1,#list do
        local x=list[i]
        local allowed=x.RequiredLicense<=h:ReadLicenseLevel() and not seen[x.MineralName:ToString()]
        if allowed and not x.bRepeatable then
            for j=1,#state.Orders do
                local o=state.Orders[j]
                if o.bSpecial and o.MineralName:ToString()==x.MineralName:ToString() then allowed=false end
            end
        end
        if allowed and h:GetCooldownLeft(x.MineralName,true,x.RequiredLicense)==0 then
            pool[#pool+1]=x.MineralName
        end
    end
    for _=1,math.min(count,#pool) do
        state.DrawnLeads[#state.DrawnLeads+1]=table.remove(pool,math.random(#pool))
    end
end
function U.apply()
    local h,d=U.h,U.config
    local l={}
    for i=1,8 do l[i]=U.level(i) end
    C.progress(l)
    local times=C.cooldown[l[1]+1]
    for i=1,9 do d.CooldownDaysByLicense[i]=times[math.ceil(i/3)] end
    d.StorageEffectExtraCooldown=times[4]
    for i=5,6 do
        d.QualityOptions[i]={Quality=i,RequiredLicense=i<=4+l[2] and C.license[i] or 999,PremiumMultiplier=C.quality[i]/100}
    end
    for i,a in ipairs(C.sources) do
        local ore=assert(R.load(R.asset("OreAndGem/DAs_Ore/Special/Ore_"..a[2])),a[1])
        d.Specials[14+i]={MineralName=FName(a[1]),Ore=ore,CodeName=FText(R.tr(a[5],a[6])),
            Price=a[4],RequiredLicense=i<=l[6]*2 and a[3] or 999,bGuaranteedUntilOrdered=false,bRepeatable=true,Weight=1}
    end
    h.Config=d
    modifier(d.DailyOrdersAttribute,C.orders[l[5]+1])
    modifier(d.DailyLeadsAttribute,C.leads[l[7]+1])
    U.levels=l
    U.language=R.language
    U.ready=true
end
function U.live()
    return not R.problem and U.ready and not R.busy() and R.valid(U.h) and R.valid(U.house) and R.valid(U.character)
        and R.same(U.h,R.first('BP_MineralHunterMgr_C')) and R.same(U.house,R.first('BP_HouseUpgradeSaveActor_C'))
end
function U.tick()
    if R.busy() then U.ready=false;return end
    local h=R.first('BP_MineralHunterMgr_C')
    local house=R.first('BP_HouseUpgradeSaveActor_C')
    local c=R.first('BP_CharacterSubsystem_C')
    if not h or not house or not c or not R.valid(h.Config) or not R.valid(h.Time) then U.ready=false;return end
    local changed=not R.same(h,U.h) or not R.same(house,U.house) or not R.same(c,U.character)
    if changed then U.ready=false;U.retiring=false;U.removed=false end
    if U.removed then return end
    if not changed and U.ready and U.language==R.language then return end
    U.ready=false
    K.manager(h,c)
    U.h,U.house,U.character=h,house,c
    U.base=assert(R.load(R.asset('Narrative/InteractiveEntities/MineralHunter/DA_MineralHunterConfig')))
    U.config=assert(R.load(R.asset('Narrative/InteractiveEntities/MineralHunter/DA_MHU_ContractsConfig')))
    assert(#U.base.Specials==14 and #U.base.QualityOptions==4 and #U.base.CooldownDaysByLicense==9
        and (#U.config.Specials==14 or #U.config.Specials==22)
        and (#U.config.QualityOptions==4 or #U.config.QualityOptions==6) and #U.config.CooldownDaysByLicense==9,'Unexpected hunter configuration')
    U.apply()
    R.log("levels "..table.concat(U.levels,"/"))
end
function U.upgrade(i)
    assert(U.live() and not U.retiring and not U.lock and not U.job,"Unavailable")
    local h,l=U.h,U.level(i)
    local price=C.prices[i][l+1]
    assert(price and l==U.levels[i] and h:ReadBalance()>=price,"Insufficient funds or stale level")
    local meta,k=h.State.TopicIndices,spentKey()
    local spent,recorded=U.spent(),meta:Contains(k)
    U.lock=true
    local paid=false
    local ok,err=pcall(function()
        assert(h:DebitPayment(price),"Payment failed")
        paid=true
        U.house:SetUpgradeLevel(key(i),l+1)
        assert(U.level(i)==l+1,"Upgrade failed")
        meta:Add(k,spent+price)
        assert(U.spent()==spent+price,"Investment record failed")
        U.apply()
        if i==7 then supplement(h,C.leads[l+2]-C.leads[l+1]) end
    end)
    if not ok and paid then
        U.house:SetUpgradeLevel(key(i),l)
        assert(h:DebitPayment(-price),"Upgrade refund failed")
        if recorded then meta:Add(k,spent)
        elseif meta:Contains(k) then meta:Remove(k) end
        U.apply()
    end
    U.lock=false
    if not ok then error(err,0) end
end
function U.reset()
    local h=U.h
    assert(U.live() and not U.job and not U.lock and not U.delivery and not h.bClaiming)
    for i=1,8 do U.house:SetUpgradeLevel(key(i),0);assert(U.level(i)==0) end
    modifier(h.Config.DailyOrdersAttribute,0)
    modifier(h.Config.DailyLeadsAttribute,0)
    local names,keep={},{}
    for _,a in ipairs(C.sources) do names[a[1]]=true end
    local drawn=h.State.DrawnLeads
    for i=1,#drawn do if not names[drawn[i]:ToString()] then keep[#keep+1]=drawn[i]:ToString() end end
    drawn:Empty()
    for i,k in ipairs(keep) do drawn[i]=FName(k) end
    local meta,k=h.State.TopicIndices,spentKey()
    if meta:Contains(k) then meta:Remove(k) end
    h.Config=U.base
    U.ready=false;U.removed=true
end
return U
