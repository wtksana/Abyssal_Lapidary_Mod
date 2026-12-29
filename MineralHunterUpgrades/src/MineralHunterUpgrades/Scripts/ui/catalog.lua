local R,C=...
local tr=R.tr
local L={}
L.rows={
{"寻矿效率","Search speed","缩短常规与特殊委托的冷却。满级可重复常规委托，特殊线索仍限每天每种一次。","Shorten both cooldowns. Max level allows repeat regular orders. Each special lead is limited to once a day."},
{"品质甄选","Quality","辨识稀有原石。完美需要执照 7，绝品需要执照 9。","Unlock higher quality guarantees. Perfect needs license 7, exquisite needs 9."},
{"大晶体勘探","Crystal size","选取单颗目标原石最重的一份。每份独立判定，倍率仅扩大适用小晶体的生成上限，重量仍随机。","Keep the heaviest single target. Each eligible sample can roll a higher size limit. Weight is random."},
{"活化甄别","Activation","甄别目标晶体的活化状态。指定活化仍可能产生负面效果。","Choose a fully active or inactive crystal. Active gems can have negative effects."},
{"委托规模","Order capacity","增加每日可委托次数。常规和特殊委托共享次数，天赋额外叠加。","Raise the shared daily limit for regular and special orders. Stacks with talents."},
{"特殊寻矿渠道","New sources","扩展特殊线索池。新线索按执照解锁，每日随机出现。","Add special leads to the daily draw. License requirements apply."},
{"特殊线索数量","Daily leads","增加每日抽取的特殊线索数量。保留天赋与额外线索。","Draw more special leads each day. Talent bonuses still apply."},
{"长期合作","Loyalty","常规与特殊委托均享受折扣，包含品质、勘探和活化加价。升级费用不打折。","Save on regular and special orders, including premiums. Upgrade costs are excluded."}}
local sources={{"蓝食色者、闪电水晶","Blue Chromavore, Boltglass"},{"丰饶晶母·白水晶、蛰金","Rock Crystal Broodstone, Dormant Gold"},{"模仿者、深渊之喉","Mimic Stone, Abyssmaw"},{"铅王泪、寰茵之息","Leaden King's Tear, Breath of Huanyin"}}
function L.cash(n)
    return '$'..(tostring(math.floor(n)):reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,',''))
end
function L.mass(l)
    return l==0 and tr('常规','Standard') or ('Lv.'..l..' · '..(l+1)..tr('份',' picks'))
end
function L.active(l)
    return l==0 and tr('不限','Any') or l==1 and tr('非活化','Inactive') or tr('活化','Active')
end
function L.compare(i,level)
    local nextLevel=level+1
    local more=C.prices[i][nextLevel]
    local rows={}
    local function add(title,read)
        rows[#rows+1]={title,read(level),more and read(nextLevel) or '—'}
    end
    if i==3 then
        add(tr('候选数量','Samples'),function(l)return tostring(l+1) end)
        for k,key in ipairs({'small','medium','rare'}) do
            local range=C.surveyRange[key]
            local name=tr(({'小型','中等','稀有'})[k],({'Small','Medium','Rare'})[k])
            add(name..'  '..range[1]..'–'..range[2]..'×',function(l)return C.surveyOdds[l+1][k]..'%' end)
        end
        add(tr('委托加价','Premium'),function(l)return '+'..C.surveyFee[l+1]..'%' end)
    elseif i==1 then
        for k=1,4 do
            local title=k==4 and tr('仓储额外冷却','Storage delay') or tr('执照 ','License ')..(k*3-2)..'–'..(k*3)
            add(title,function(l)return C.cooldown[l+1][k]..tr(' 天',' d') end)
        end
    elseif i==6 then
        add(tr('特殊货源','Sources'),function(l)return tostring(14+2*l) end)
    elseif i==2 or i==4 then
        add(i==2 and tr('最高保底','Quality') or tr('活化要求','Activation'),function(l)
            return i==2 and ({tr('卓越','Superb'),tr('完美','Perfect'),tr('绝品','Exquisite')})[l+1] or L.active(l)
        end)
        add(tr('委托加价','Premium'),function(l)return '+'..(i==2 and C.quality[4+l] or C.active[1+l])..'%' end)
    else
        add(i==5 and tr('每日委托','Daily orders') or i==7 and tr('每日线索','Daily leads') or tr('合作折扣','Discount'),
            function(l)
                if i==8 then return (5*l)..'%' end
                if i==5 then return tostring(2+C.orders[l+1]) end
                local base=2+C.leads[l+1]
                return base..'–'..(base+1)
            end)
    end
    return rows
end
function L.source(l)
    return l>0 and tr(table.unpack(sources[l])) or ''
end
return L
