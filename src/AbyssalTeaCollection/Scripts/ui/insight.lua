local R,W,T=...
local V={}
local grades={{0.66,0.66,0.66},{0.28,0.93,0.45},{0.35,0.68,1},{0.82,0.53,1},{1,0.84,0.22},{1,0.35,0.34}}
local preview=R.asset("OreAndGem/FacetTable/WBP_FacetEstimateInfo").."_C"
local shown
local function gradeColor(q,pc)
    return R.try("quality color",function()
        local lib=StaticFindObject("/Game/AGCMC/Misc/FunctionLibraryGCMC.Default__FunctionLibraryGCMC_C")
        if not R.valid(lib) then return end
        local c=lib:GetMineralQualityColor(q,pc)
        return {c.R,c.G,c.B,c.A}
    end) or grades[q]
end
local function money(value)
    local t=("%.0f"):format(math.abs(value)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return (value<0 and "−$" or "$")..t
end
function V.close()
    if R.valid(shown) then shown:RemoveFromParent() end
    shown=nil
end
function V.clear() return not R.valid(shown) or not (shown:IsInViewport() or R.valid(shown:GetParent())) end
local function estimateWidget(pc)
    return R.widget(pc,R.load(preview),pc)
end
-- 价格统一用 ≈ 标记。按中文全角、数字半角估算行宽，长名称仍允许换行。
local function compactSize(s)
    local _,wide=s:gsub("[\194-\244]","")
    local _,ascii=s:gsub("[ -~]","")
    local units=wide+ascii*0.54
    return units>19 and 10 or units>16 and 11 or 12
end
local function heading(row,text)
    row(text,W.gold,13,6)
end
local function plain(value)
    if not value then return "" end
    local s=type(value)=="string" and value or value:ToString()
    return (s:gsub("%s+"," "):match("^%s*(.-)%s*$"))
end
local function abilities(pc,r,estimate)
    if not r.majorName then return end
    -- 只借用原版计算和本地化文本，不将原版标题、装饰或面板挂到卡片上。
    local panel=estimateWidget(pc)
    local children=panel.EstimateRows
    children:ClearChildren()
    panel:AppendEstimatedAbilities(estimate.power,FName(r.majorName),r.activation)
    local entries={}
    for i=0,children:GetChildrenCount()-1 do
        local child=children:GetChildAt(i)
        if R.valid(child) and R.name(child:GetClass())=="WBP_DetailItem_C" then
            local name=plain(child.MainText)
            local value=plain(child.Num):gsub("^([+%-])%s+","%1"):gsub("%s+%%","%%")
            if name~="" then
                local activation=child.CodexStringID and child.CodexStringID:ToString()=="Process_MineralProperty_Activation"
                entries[#entries+1]={name=name,value=value,warning=child.RedText,activation=activation}
            end
        end
    end
    return entries
end
function V.abilityRows(pc,r,estimate,row)
    local entries=R.try("abilities",abilities,pc,r,estimate) or {}
    local purified=r.activation and T.active(R.first("BP_CharacterSubsystem_C"),"purification")
    local anomaly=false
    row(R.tr("预估能力：","Estimated effects:"),nil,12,4,4)
    for _,entry in ipairs(entries) do
        local value=entry.value~="" and ("    "..entry.value) or ""
        local line=entry.name..value
        if purified and entry.activation then
            if not anomaly then row(R.tr("活化异常已抑制","Quickening Anomaly suppressed"),W.green,12,2) end
            anomaly=true
        elseif entry.warning and entry.value=="" then
            anomaly=true
            row(line,W.red,compactSize(line),2)
        else
            row(line,nil,compactSize(line),2,5)
        end
    end
    if #entries==0 then row(R.tr("暂无明细","No details"),W.muted) end
    if r.activation and not anomaly then
        if purified then row(R.tr("活化异常已抑制","Quickening Anomaly suppressed"),W.green)
        else row(R.tr("活化可能产生随机负面效果","Quickening may cause a random penalty"),W.red) end
    end
end
function V.describe(r,inline,eligible,estimate,message,row)
    local n=#r.groups
    local single=inline and n==1 and (eligible or r.pure)
    if n>0 and not single then
        if n>1 then
            local total=r.complete and "   ≈"..money(r.total) or ""
            local header=(R.tr("矿物感知 · %d颗   %dg%s","Mineral Sense · %d stones   %dg%s")):format(n,r.weight,total)
            heading(row,header)
        end
        for _,x in ipairs(r.groups) do
            local name=(x.active and R.tr("活化 ","Quickened ") or "")..x.quality.." "..x.name
            local price=x.price and "  ≈"..money(x.price) or ""
            local damage=x.damage and x.damage>0 and (R.tr("  损%.1f%%","  Dmg %.1f%%")):format(x.damage*100) or ""
            local line=("%s  %dg%s%s"):format(name,x.weight,price,damage)
            row(line,nil,compactSize(line),3,x.grade)
        end
    elseif n==0 and not eligible then
        row(R.tr("未识别到原石","No raw gems identified"),W.muted,12,4)
    end
    if message then row(message,W.muted,12,4) end
    if not estimate then return end
    heading(row,R.tr("推荐 · ","Recommended · ")..estimate.method)
    local rank=estimate.rank or ""
    if type(rank)~="string" then rank=rank:ToString() end
    local retained=estimate.retention and (R.tr("   保留%.1f%%","   Retain %.1f%%")):format(estimate.retention*100) or ""
    local weight=R.tr("%d分 %s   %.1fg%s","%d pts %s   %.1fg%s"):format(estimate.score,rank,estimate.weight,retained)
    row(weight,W.white,compactSize(weight),2)
    local delta=estimate.delta
    local change=delta and ("   ("..(delta>0 and "+" or "")..money(delta)..")") or ""
    local quote=R.tr("成品 ≈","Finished ≈")..money(estimate.price)..change
    row(quote,delta and delta<0 and W.red or W.green,compactSize(quote),2)
end
function V.show(pc,card,r,estimate,message,eligible)
    V.close()
    local inline=R.valid(card) and R.valid(card.VerticalBox_Details)
    local owner=inline and card or estimateWidget(pc)
    local body=W.make(owner,"VerticalBox")
    local scroll=W.make(owner,"ScrollBox")
    local frame=W.make(owner,"SizeBox")
    frame:SetMaxDesiredHeight(inline and 320 or 505)
    if not inline then frame:SetWidthOverride(346) end
    scroll:AddChild(body)
    scroll:SetConsumeMouseWheel(1)
    frame:AddChild(scroll)
    local function row(value,color,size,top,grade)
        local label=W.text(owner,value,size or 12,grade and gradeColor(grade,pc) or color)
        body:AddChildToVerticalBox(label):SetPadding({Left=5,Right=5,Top=top or 2,Bottom=1})
    end
    V.describe(r,inline,eligible,estimate,message,row)
    if estimate then V.abilityRows(pc,r,estimate,row) end
    if inline then
        shown=frame
        card.VerticalBox_Details:AddChildToVerticalBox(frame)
    else
        shown=owner
        owner.EstimateRows:ClearChildren()
        owner.EstimateRows:AddChildToVerticalBox(W.background(owner,frame,0.68))
        owner:AddToViewport(45)
        local lib=StaticFindObject("/Script/UMG.Default__WidgetLayoutLibrary")
        local viewport=lib:GetViewportSize(pc)
        if R.valid(pc.Pawn) and R.name(pc.Pawn:GetClass())=="BP_WorkPawn_Auction_C" then
            -- 右下角留给拍卖倒计时和出价按钮。
            owner:SetAlignmentInViewport({X=1,Y=0})
            owner:SetPositionInViewport({X=viewport.X-30,Y=viewport.Y*0.065},true)
        else
            owner:SetAlignmentInViewport({X=1,Y=0.5})
            owner:SetPositionInViewport({X=viewport.X-30,Y=viewport.Y*0.5},true)
        end
        owner:SetVisibility(4)
    end
end
return V
