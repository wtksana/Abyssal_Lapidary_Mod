local C={
    ids={"Speed","Grade","Mass","Variant","Scale","Sources","Leads","Discount"},
    prices={{4000,9000,17500,32500},{15000,45000},{2500,6500,12500,22500,37500},{6500,25000},
        {2500,6500,11500,19000,31500},{5000,10000,20000,40000},{4000,7500,15000,30000},
        {6500,12500,25000,44000,62500}},
    -- Saves through v1.0.2 only recorded levels. Use those prices up to the first new purchase.
    legacyPrices={{3000,7000,14000,26000},{12000,36000},{2000,5000,10000,18000,30000},
        {5000,20000},{2000,5000,9000,15000,25000},{4000,8000,16000,32000},
        {3000,6000,12000,24000},{5000,10000,20000,35000,50000}},
    cooldown={{3,4,5,4},{2,3,4,3},{1,2,3,2},{1,1,1,1},{0,0,0,0}},
    -- Per attempt, mutually exclusive. Index 1 is a standard order.
    surveyOdds={{0,0,0},{6,7,1},{12,9,2},{18,11,3},{24,13,4},{30,15,5}},
    surveyRange={small={2,4},medium={4,8},rare={8,12}},
    coreScale={small={110,124},medium={125,160},rare={180,240}},
    surveyFee={0,50,100,200,350,500},
    quality={0,20,50,100,200,400}, license={1,1,3,5,7,9}, active={0,20,100},
    orders={0,1,2,3,4,6}, leads={0,1,2,3,5},
    sources={
        {"BlueChromavore","R4_蓝食色者",4,8000,"吞噬蓝色的矿物","A mineral hungry for blue"},
        {"Boltglass","R4_闪电水晶",4,10000,"闪电凝结的晶体","A crystal of trapped lightning"},
        {"RockCrystalBroodstone","R4_丰饶晶母白水晶",6,18000,"孕育白水晶的晶母","A mother of rock crystals"},
        {"DormantGold","R4_蛰金",6,24000,"沉睡的黄金","Gold in slumber"},
        {"MimicStone","R5_模仿者",6,30000,"善于模仿的奇石","A stone that imitates"},
        {"Abyssmaw","R7_深渊之喉",7,45000,"仿佛深渊张开的巨口","The open jaws of the abyss"},
        {"LeadenKingsTear","R8_铅王泪",8,65000,"沉重的王者之泪","A king's heavy tear"},
        {"BreathOfHuanyin","R8_寰茵之息",8,80000,"岩层中的寰茵气息","Huanyin's breath in stone"}
    }
}
function C.progress(levels,prices)
    local n,sum=0,0
    for i,list in ipairs(prices or C.prices) do
        local l=levels[i]
        assert(l>=0 and l<=#list and l%1==0,"Invalid cooperation level")
        n=n+l
        for j=1,l do sum=sum+list[j] end
    end
    return n,sum
end
function C.quote(base,q,m,a,discount)
    local p,w,v=C.quality[q],C.surveyFee[m+1],C.active[a+1]
    local full=base*(100+p+w+v)
    local total=math.floor((full*(100-5*discount)+5000)/10000)
    return {base=base,quality=base*p//100,weight=base*w//100,active=base*v//100,
        total=total,off=full//100-total}
end
function C.accept(s,name,weight,grade,count,activated)
    if s.name~=name or grade<s.q or weight<1 then return false end
    -- All voxels of this species are set together. Require an exact count, even for multiple groups.
    return s.a==0 or count>=weight and activated==(s.a==2 and count or 0)
end
-- Keep the roll and exact multiplier with the candidate. Drafting the winner must never reroll it.
function C.rollSurvey(level,random)
    if level==0 then return end
    local small,medium,rare=table.unpack(C.surveyOdds[level+1])
    local roll=random(1,100)
    if roll<=rare then return "rare" end
    if roll<=rare+medium then return "medium" end
    if roll<=rare+medium+small then return "small" end
end
function C.surveyUpper(upper,tier,random)
    if not tier or upper<1 or upper>=150 then return upper end
    local multiplier=random(table.unpack(C.surveyRange[tier]))
    return math.min(upper*multiplier,1200)
end
function C.surveyScale(radius,tier,random)
    if not tier or radius<=0 or radius>=4 then return end
    return random(table.unpack(C.coreScale[tier]))/100
end
function C.record(job,w,q)
    job.samples=(job.samples or 0)+1
    if not job.best or w>job.best.grams then
        job.best={grams=w,grade=q,seed=job.seed,choice=job.choice,rock=job.rock,expand=job.expand}
    end
    return job.samples==job.spec.m+1
end
function C.encode(s)
    return s.q*100+s.m*10+s.a
end
function C.decode(n)
    return {q=n//100,m=n//10%10,a=n%10}
end
return C
