local R,U,W=...
local tr=R.tr
local previous,lang,owner,status
local function update()
    local function set(i,l,title,description)
        local level=U.unit.Fields[i].Levels[l+1]
        level.DetailText_CurrentState=FText(title)
        level.DetailText=FText(description)
    end
    local function pair(i,l,old,new)
        local stat=i==2 and tr("最大容量","Capacity") or tr("材料获取量","Material yield")
        set(i,l,stat.."  "..new,stat.."   "..old.."  →  "..new)
    end
    pair(2,4,"60 kg","90 kg")
    pair(2,5,"90 kg","120 kg")
    pair(3,3,"90%","105%")
    pair(3,4,"105%","120%")
    pair(3,5,"120%","150%")
    set(4,4,tr("精密破碎 · 硬度 9 · 额外损伤减半","Precision · Hardness 9 · Half added damage"),
        tr("精密破碎 · 改良破碎机的传动结构，使其能够更精确地分离岩石与宝石。保留宝石的额外损伤降低 50%。最大硬度仍为 9。",
           "Precision crushing · Halves added damage to retained gems in both modes. Maximum hardness stays at 9."))
    set(4,5,tr("无损分离 · 硬度 9 · 无额外损伤","Lossless · Hardness 9 · No added damage"),
        tr("无损分离 · 采用精密晶体识别技术，在破碎岩石时完整保留宝石结构。保留的宝石不再受到额外损伤。最大硬度仍为 9。",
           "Lossless separation · Retained gems take no extra damage in either mode. Existing damage remains. Maximum hardness stays at 9."))
    U.unit.Description=FText(tr("将原矿的岩石破碎，留下宝石的自动机器。","Extracts gems and materials from ore."))
    previous,lang=U.unit,R.language
end
return function()
    if not U.ready() then return end
    if not R.same(previous,U.unit) or lang~=R.language then update() end
    if R.busy() then return end
    local w=U.machine.WBP_OreCrusher
    if not R.shown(w) then return end
    local level=U.actor:GetUpgradeLevel(U.key(3))
    local text=level==4 and tr("精密破碎","Precision crushing") or level==5 and tr("无损分离","Lossless separation")
    if not R.same(owner,w) or not R.valid(status) then
        if not text then return end
        local box=w["Text_当前重量与总重量"]:GetParent()
        if R.name(box:GetClass())~="VerticalBox" then return end
        status=W.line(w,box,text,W.gold,14,2)
        status:SetJustification(2)
        owner=w
    end
    status:SetVisibility(text and 4 or 1)
    if text and status:GetText():ToString()~=text then status:SetText(FText(text)) end
end
