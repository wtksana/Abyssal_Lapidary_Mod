local R,C,U,W,L,O=...
local tr,cash=R.tr,L.cash
local A={}
local function label(t,s)
    if t:GetText():ToString()~=s then t:SetText(FText(s)) end
end
local function box(w,child,width,height)
    local b=W.make(w,'SizeBox')
    if width then b:SetWidthOverride(width) end
    if height then b:SetHeightOverride(height) end
    b:SetContent(child)
    return b
end
local function cell(row,child,fill)
    local slot=row:AddChildToHorizontalBox(child)
    if fill then slot:SetSize({SizeRule=1,Value=fill}) end
    slot:SetVerticalAlignment(2)
    slot:SetPadding({Left=3,Right=3,Top=2,Bottom=2})
end
local gold={0.716,0.597,0.423}
local pale={0.92,0.79,0.58}
local ink={0.09,0.055,0.03}
local faint={0.42,0.34,0.235}
local function text(w,value,size,color,align)
    local t=W.text(w,value,size,color or gold)
    t:SetFont((color==ink and w.Text_Total_0 or w.Text_QualityLabel_0).TextBlock.Font)
    local font=t.Font
    font.Size=size
    t:SetFont(font)
    t:SetAutoWrapText(false)
    t:SetJustification(align or 0)
    return t
end
local function image(w,src)
    local a=W.make(w,'Image')
    a:SetBrush(src.Brush)
    a:SetColorAndOpacity(src.ColorAndOpacity)
    a:SetVisibility(3)
    return a
end
local function add(col,child,top,bottom,fill)
    local s=col:AddChildToVerticalBox(child)
    s:SetPadding({Left=0,Right=0,Top=top or 0,Bottom=bottom or 0})
    if fill then s:SetSize({SizeRule=1,Value=1}) end
    return child
end
local function line(w,col,top,bottom)
    add(col,box(w,image(w,w.Line_Head_0.Image),nil,1),top,bottom)
end
local function bind(st,b,action,hold,target)
    local item={b=b,run=action,hold=hold,target=target or b}
    st.buttons[#st.buttons+1]=item
end
local function button(st,caption,action,hold)
    local w=st.w
    local b=R.widget(w,w.Button_TabOrders_0:GetClass(),w:GetOwningPlayer())
    b.Text=FText(caption)
    b.EnableFrame=true
    b.EnableIcon=false
    b.TextWithButton=true
    b.ShowNameSlot=false
    b:Refresh_1()
    b.Button.IsFocusable=false
    bind(st,b,action,hold,b.Button)
    return b,b.WBP_GCMCText_1.TextBlock
end
-- Overlay slots default to the child's desired size at the top left.
local function cover(overlay,child)
    local slot=overlay:AddChildToOverlay(child)
    slot:SetHorizontalAlignment(0)
    slot:SetVerticalAlignment(0)
end
local function holdControl(st,button)
    local w=st.w
    local overlay=W.make(w,'Overlay')
    cover(overlay,button)
    local bar=W.make(w,'Border')
    bar:SetBrushColor(W.color(pale))
    local meter=box(w,bar,0,3)
    meter:SetVisibility(3)
    local slot=overlay:AddChildToOverlay(meter)
    slot:SetHorizontalAlignment(1)
    slot:SetVerticalAlignment(3)
    slot:SetPadding({Left=6,Bottom=3})
    st.buttons[#st.buttons].meter=meter
    return overlay
end
local function flat(st,action,child)
    local w=st.w
    local b=W.make(w,'Button')
    b.IsFocusable=false
    b:SetStyle(w.Button_TabOrders_0.Button.WidgetStyle)
    b:SetBackgroundColor(W.color({1,1,1,0}))
    local slot=b:AddChild(child)
    slot:SetPadding({Left=0,Right=0,Top=0,Bottom=0})
    slot:SetHorizontalAlignment(0)
    slot:SetVerticalAlignment(0)
    bind(st,b,action)
    return b
end
local function caption(b,t,value)
    if t:GetText():ToString()~=value then
        b.Text=FText(value)
        t:SetText(b.Text)
    end
end
local function highlight(v,selected)
    local state=selected and 2 or v.b:IsHovered() and 1 or 0
    if state==v.state then return end
    v.state=state
    v.b:SetBackgroundColor(W.color({1,1,1,state==2 and 1 or state==1 and 0.55 or 0}))
    v.text:SetColorAndOpacity({SpecifiedColor=W.color(state>0 and pale or gold),ColorUseRule=0})
    v.mark:SetRenderOpacity(state==2 and 1 or 0)
end
local function paint(st)
    local i,l=st.index,U.levels[st.index]
    local row=L.rows[i]
    local price=C.prices[i][l+1]
    for k,v in ipairs(st.branches) do
        local level=U.levels[k]
        label(v.text,tr(L.rows[k][1],L.rows[k][2]))
        label(v.level,('◆ '):rep(level)..('◇ '):rep(#C.prices[k]-level))
        highlight(v,k==i)
    end
    local n=C.progress(U.levels)
    label(st.progress,n.." / 31")
    label(st.title,tr(row[1],row[2]))
    label(st.desc,tr(row[3],row[4]))
    label(st.current,tr('当前  ','Current  ')..'Lv.'..l)
    label(st.next,price and tr('下一级  ','Next  ')..'Lv.'..(l+1) or tr('已满级','Max level'))
    local rows=L.compare(i,l)
    for k,v in ipairs(st.effects) do
        local data=rows[k]
        v.row:SetVisibility(data and 0 or 1)
        if data then
            label(v.title,data[1]);label(v.current,data[2]);label(v.next,data[3])
        end
    end
    st.sources:SetVisibility(i==6 and 0 or 1)
    if i==6 then
        label(st.sources,(price and tr('下级新增  ','Next unlocks  ') or tr('已解锁  ','Unlocked  '))..L.source(price and l+1 or l))
    end
    local funds=U.h:ReadBalance()
    label(st.funds,tr('持有  ','Balance  ')..cash(funds))
    label(st.costTitle,price and tr('升级费用','Upgrade cost') or tr('合作等级','Level'))
    st.coin:SetVisibility(price and 0 or 1)
    label(st.price,price and cash(price):sub(2) or 'Lv.'..l)
    caption(st.up,st.upText,price and (price>funds and tr('还差 ','Short by ')..cash(price-funds) or tr('长按升级','Hold to upgrade')) or tr('已满级','Max level'))
    st.up:SetIsEnabled(price~=nil and funds>=price and not U.retiring)
end
local function notice(st,msg)
    st.message=msg
    st.note:SetText(FText(msg or ''))
    st.note:SetVisibility(msg and 0 or 1)
end
local function page(st,on)
    st.page=on
    if on then
        st.w.Switcher_Content_0:SetActiveWidget(st.root)
        paint(st)
    else
        st.w:RefreshView()
    end
end
local arrowHook='/Game/AGCMC/UIMisc/WBPs/WBP_GCMCButton.WBP_GCMCButton_C:BndEvt__WBP_Button_Button_K2Node_ComponentBoundEvent_0_OnButtonClickedEvent__DelegateSignature'
local hooked=false
local function onArrow(st,button,arrow)
    local w=st.w
    if not R.same(arrow.button,button) or not R.shown(w) or w.bClosing or not R.valid(w.Model)
        or w.Model:GetTab()~=st.orderTab or R.same(w.Switcher_Content_0:GetActiveWidget(),st.root)
        or not st.custom:IsVisible() or U.job or U.retiring or U.removed or not U.live() then return end
    local cap=st.caps[arrow.key]
    if not arrow.enabled or cap==0 then return end
    st[arrow.key]=(st[arrow.key]+arrow.delta)%(cap+1)
    notice(st,nil)
    st.t=nil
end
local function hookArrows()
    if hooked then return end
    RegisterHook(arrowHook,function(ctx)
        local st=A.st
        if not st then return end
        local button=ctx:get()
        local arrow=st.arrows[button:GetAddress()]
        if arrow then R.try('filter click',onArrow,st,button,arrow) end
    end)
    hooked=true
end
local function filters(st,key,title)
    local w=st.w
    local row=W.make(w,'HorizontalBox')
    cell(row,text(w,title,13),1)
    local function arrow(delta,source)
        local overlay=W.make(w,'Overlay')
        local arrowImage=image(w,source)
        arrowImage:SetRenderScale(source.RenderTransform.Scale)
        local slot=overlay:AddChildToOverlay(box(w,arrowImage,32,32))
        slot:SetHorizontalAlignment(2)
        slot:SetVerticalAlignment(2)
        -- Match the native quality arrows. Only the button receives input.
        local b=R.widget(w,w.Button_QPrev_0:GetClass(),w:GetOwningPlayer())
        b:SetRenderOpacity(0)
        cover(overlay,b)
        st.arrows[b:GetAddress()]={button=b,image=arrowImage,key=key,delta=delta}
        cell(row,box(w,overlay,40,34))
    end
    arrow(-1,w.Image_QPrev_0)
    local t=text(w,'',14,gold,1)
    cell(row,box(w,t,158))
    arrow(1,w.Image_QNext_0)
    st.custom:AddChild(row)
    return t,row
end
local function confirm(st)
    if U.job then O.cancel(tr('已取消，未扣款。','Cancelled. No charge.'));return end
    local w=st.w
    local spec,tab=st.spec,st.orderTab
    if not spec or w.Model:GetTab()~=tab then return end
    local function open()
        if not R.shown(w) or w.bClosing or w.Model:GetTab()~=tab or st.page then return false end
        local v=w.CurrentView
        return v.bHasDetail and not v.bDetailLocked and R.valid(v.SelectedItem)
            and v.SelectedItem.Row.MineralName:ToString()==spec.name
    end
    O.begin(st.spec,st.quote.total,open,function(msg,success)
        if success then w:RefreshView() end
        notice(st,msg)
    end)
end
local function mount(w)
    hookArrows()
    local st={w=w,buttons={},arrows={},branches={},index=1,m=0,a=0,page=false,lang=R.language}
    st.totalLabel=w.Text_TotalLabel_0.TextBlock:GetText():ToString()
    local tab,tt=button(st,tr('合作升级','Upgrades'),function()page(st,not st.page)end)
    st.tab=tab;st.tabText=tt
    -- Keep the original daily counter and close button at the far right.
    local tabs=w.Button_TabOrders_0:GetParent()
    local group=W.make(w,'HorizontalBox')
    tabs:SetContent(group)
    tabs:SetWidthOverride(208)
    group:AddChildToHorizontalBox(box(w,w.Button_TabOrders_0,100,44)):SetPadding({Right=8})
    group:AddChildToHorizontalBox(box(w,tab,100,44))
    local body=W.make(w,'HorizontalBox')
    local left=W.make(w,'VerticalBox')
    local right=W.make(w,'VerticalBox')
    local function panel(child,fill,pad)
        local slot=body:AddChildToHorizontalBox(child)
        if fill then slot:SetSize({SizeRule=1,Value=1}) end
        slot:SetPadding(pad)
    end
    panel(box(w,left,393),false,{Left=12,Right=16,Top=5,Bottom=7})
    panel(box(w,image(w,w.Image_VSep_0),1),false,{Top=4,Bottom=7})
    panel(right,true,{Left=21,Right=14,Top=2,Bottom=6})
    local heading=W.make(w,'HorizontalBox')
    cell(heading,text(w,tr('合作升级','Partnership'),19),1)
    st.progress=text(w,'',15,gold,2)
    cell(heading,st.progress)
    add(left,box(w,heading,nil,44),0,3)
    line(w,left,0,4)
    for i=1,8 do
        local row=W.make(w,'HorizontalBox')
        local mark=image(w,w.Image_QNext_0)
        local title=text(w,'',15)
        local level=W.text(w,'',14,gold)
        level:SetAutoWrapText(false)
        cell(row,box(w,mark,15,15))
        cell(row,title,1)
        cell(row,level)
        cell(row,box(w,W.make(w,'Spacer'),8))
        local b=flat(st,function()st.index=i;paint(st)end,row)
        st.branches[i]={b=b,text=title,level=level,mark=mark}
        add(left,box(w,b,nil,45),1,1)
        if i<8 then line(w,left) end
    end
    add(left,W.make(w,'Spacer'),0,0,true)
    line(w,left,3,6)
    local leftFoot=W.make(w,'HorizontalBox')
    st.funds=text(w,'',14,gold)
    cell(leftFoot,st.funds,1)
    local titleRow=W.make(w,'HorizontalBox')
    st.title=text(w,'',23)
    cell(titleRow,st.title,1)
    add(right,box(w,titleRow,nil,48))
    line(w,right,5,8)
    st.desc=text(w,'',14,{0.65,0.56,0.43})
    st.desc:SetAutoWrapText(true)
    add(right,box(w,st.desc,nil,81))
    local function effect(head)
        local row=W.make(w,'HorizontalBox')
        local title=text(w,head and tr('合作效果','Benefit') or '',14,head and faint or gold)
        local cur=text(w,'',14,gold,1)
        local nxt=text(w,'',14,pale,1)
        cell(row,title,1)
        cell(row,box(w,cur,146))
        cell(row,box(w,nxt,146))
        local outer=box(w,row,nil,36)
        add(right,outer)
        return {row=outer,title=title,current=cur,next=nxt}
    end
    local header=effect(true)
    st.current,st.next=header.current,header.next
    line(w,right,0,3)
    st.effects={}
    for i=1,5 do st.effects[i]=effect(false) end
    st.sources=text(w,'',14,pale)
    st.sources:SetAutoWrapText(true)
    add(right,st.sources,10)
    add(right,W.make(w,'Spacer'),0,0,true)
    local ticket=W.make(w,'Border')
    ticket:SetBrush(w.Border_Ticket_0.Background)
    ticket:SetPadding({Left=32,Right=26,Top=16,Bottom=16})
    local footer=W.make(w,'HorizontalBox')
    local cost=W.make(w,'VerticalBox')
    st.costTitle=text(w,'',14,ink)
    add(cost,st.costTitle)
    local amount=W.make(w,'HorizontalBox')
    st.coin=box(w,image(w,w.Image_TotalCoin),32,32)
    cell(amount,st.coin)
    st.price=text(w,'',23,ink)
    cell(amount,st.price)
    add(cost,amount)
    cell(footer,cost,1)
    st.up,st.upText=button(st,tr('长按升级','Hold to upgrade'),function()
        U.upgrade(st.index)
        w:RefreshView()
        page(st,true)
    end,true)
    cell(footer,box(w,holdControl(st,st.up),175,46))
    ticket:SetContent(footer)
    add(right,box(w,ticket,nil,116),7)
    local back=button(st,tr('返回委托','Back to orders'),function()page(st,false)end)
    cell(leftFoot,box(w,back,138,42))
    add(left,leftFoot)
    st.root=body
    w.Switcher_Content_0:AddChild(st.root)
    st.custom=W.make(w,'VerticalBox')
    st.grade,st.gradeRow=filters(st,'gradeIndex',tr('保底品质','Min. quality'))
    st.gradeIndex=0
    st.mass=filters(st,'m',tr('勘探强度','Survey effort'))
    st.active=filters(st,'a',tr('活化要求','Activation'))
    st.cost=add(st.custom,text(w,'',12),2)
    st.cost:SetAutoWrapText(true)
    st.note=add(w.Text_OrderNote_1:GetParent(),text(w,'',13,pale),1)
    st.note:SetAutoWrapText(true)
    notice(st,nil)
    w.VBox_Quality_0:GetParent():AddChild(st.custom)
    st.order,st.orderText=button(st,tr('长按委托','Hold to order'),function()confirm(st)end,true)
    local overlay=w.Button_Order_0:GetParent()
    st.orderWrap=holdControl(st,st.order)
    cover(overlay,st.orderWrap)
    st.orderWrap:SetVisibility(1)
    A.st=st
    R.log("window mounted")
    return st
end
local function update(st)
    local w=st.w
    if not R.valid(w.Model) then return end
    st.page=R.same(w.Switcher_Content_0:GetActiveWidget(),st.root)
    if st.tab.Selected~=st.page then
        st.tab:SetSelected(st.page)
    end
    if st.page then
        for _,v in ipairs({w.Button_TabRegular_0,w.Button_TabSpecial_0,w.Button_TabOrders_0}) do
            if v.Selected then v:SetSelected(false) end
        end
        for k,v in ipairs(st.branches) do highlight(v,st.index==k) end
    end
    st.tab:SetIsEnabled(not U.job and not U.retiring)
    local v=w.CurrentView
    local selected=v.SelectedItem
    local tab=w.Model:GetTab()
    local special=tab==1
    local detail=(tab==0 or special) and R.valid(selected) and v.bHasDetail and not v.bDetailLocked
    st.custom:SetVisibility(detail and 0 or 1)
    if U.retiring then
        w.Button_Order_0:SetVisibility(1)
        st.orderWrap:SetVisibility(1)
        return
    end
    if not detail or U.removed then
        st.orderTab=nil
        label(w.Text_TotalLabel_0.TextBlock,st.totalLabel)
        st.spec,st.quote=nil,nil
        st.orderWrap:SetVisibility(1)
        w.Detail_Delivery_0:SetVisibility(4)
        st.note:SetVisibility(1)
        if not U.removed then w.Button_Order_0:SetVisibility(0) end
        return
    end
    local row=selected.Row
    local name=row.MineralName:ToString()
    local source=special and O.special(name)
    if special and (not source or not row.bSpecial) then
        st.spec,st.quote=nil,nil
        st.custom:SetVisibility(1)
        st.note:SetVisibility(1)
        w.Detail_Delivery_0:SetVisibility(4)
        label(w.Text_TotalLabel_0.TextBlock,st.totalLabel)
        st.orderWrap:SetVisibility(1)
        w.Button_Order_0:SetVisibility(row.bSpecial and 0 or 1)
        label(w.Text_Total_0.TextBlock,v.TotalText:ToString())
        return
    end
    if tab~=st.orderTab or (special and name~=st.selected) then
        st.m,st.a,st.gradeIndex=0,0,0
        st.orderTab=tab
        notice(st,nil)
    end
    local license=U.h:ReadLicenseLevel()
    local maxGrade=source and source.quality and 4+U.levels[2] or 1
    while maxGrade>1 and license<C.license[maxGrade] do maxGrade=maxGrade-1 end
    st.caps={gradeIndex=maxGrade-1,m=U.levels[3],a=special and not source.activation and 0 or U.levels[4]}
    for key,cap in pairs(st.caps) do if st[key]>cap then st[key]=0 end end
    st.gradeRow:SetVisibility(special and 0 or 1)
    for _,arrow in pairs(st.arrows) do
        local enabled=not U.job and st.caps[arrow.key]>0
        if arrow.enabled~=enabled then
            arrow.enabled=enabled
            arrow.button:SetIsEnabled(enabled)
        end
        local opacity=enabled and (arrow.button.Button:IsHovered() and 1 or 0.87) or 0.3
        if arrow.opacity~=opacity then
            arrow.opacity=opacity
            arrow.image:SetRenderOpacity(opacity)
        end
    end
    local q=1
    if special then
        q=st.gradeIndex+1
        label(st.grade,not source.quality and tr('固定规格','Fixed') or
            q==1 and tr('不限','Any') or U.h:GetQualityText(q):ToString())
    elseif v.bShowQuality then
        local grade=v.QualityLabel:ToString()
        for i=1,6 do if U.h:GetQualityText(i):ToString()==grade then q=i end end
    end
    if name~=st.selected or q~=st.quality then
        if U.job then O.cancel() end
        st.selected=name;st.quality=q;notice(st,nil)
    end
    w.Detail_Delivery_0:SetVisibility(1)
    label(w.Text_TotalLabel_0.TextBlock,tr('合计    ·    次日送达','Total    ·    Tomorrow'))
    local s={name=name,q=q,m=st.m,a=st.a,license=row.LicenseLevel,special=special}
    label(st.mass,U.levels[3]>0 and L.mass(s.m) or tr('需勘探 Lv.1','Survey Lv.1'))
    label(st.active,special and not source.activation and tr('不适用','N/A') or
        U.levels[4]>0 and L.active(s.a) or tr('需甄别 Lv.1','Activation Lv.1'))
    if q>4+U.levels[2] or (not special and v.bQualityLocked) or license<C.license[q] then
        st.spec,st.quote=nil,nil
        st.cost:SetVisibility(1)
        st.orderWrap:SetVisibility(1)
        w.Button_Order_0:SetVisibility(1)
        label(w.Text_Total_0.TextBlock,'—')
        if q>4+U.levels[2] then
            label(w.Text_QNeed_0.TextBlock,tr('需要品质甄选 Lv.','Requires Quality Lv.')..(q-4))
        end
        return
    end
    local custom=s.a>0 or s.m>0 or U.levels[8]>0 or (special and q>1)
        or (not special and (q>4 or U.levels[1]==4))
    local quote=O.quote(s)
    st.spec=s;st.quote=quote
    local lines={}
    local function item(title,n,prefix)
        if n>0 then lines[#lines+1]=title..' '..prefix..cash(n) end
    end
    if special then item(tr('品质','Quality'),quote.quality,'+') end
    item(tr('勘探','Survey'),quote.weight,'+')
    item(tr('活化','Activation'),quote.active,'+')
    item(tr('折扣','Discount')..' '..U.levels[8]*5 ..'%',quote.off,'-')
    if special and #lines>2 then
        label(st.cost,table.concat(lines,'   ',1,2)..'\n'..table.concat(lines,'   ',3))
    else
        label(st.cost,table.concat(lines,'   '))
    end
    st.cost:SetVisibility(#lines>0 and 0 or 1)
    st.orderWrap:SetVisibility(custom and 0 or 1)
    w.Button_Order_0:SetVisibility(custom and 1 or 0)
    if custom then
        -- Check order history at search start and commit, not on each UI refresh.
        local allowed=not v.bDailyFull and not (special and row.bOrderedToday)
            and U.h:GetCooldownLeft(row.MineralName,special,s.license)==0 and U.h:ReadBalance()>=quote.total
        st.order:SetIsEnabled(U.job~=nil or allowed)
        caption(st.order,st.orderText,U.job and tr('长按取消','Hold to cancel') or tr('长按委托','Hold to order'))
        label(w.Text_Total_0.TextBlock,cash(quote.total):sub(2))
    else
        label(w.Text_Total_0.TextBlock,v.TotalText:ToString())
    end
end
local function input(st)
    for _,e in ipairs(st.buttons) do
        local pressed=e.target:IsPressed() and e.b:GetIsEnabled() and e.b:IsVisible()
        if pressed then
            e.start=e.start or os.clock()
            if e.meter then e.meter:SetWidthOverride(math.min(1,(os.clock()-e.start)/0.55)*162) end
            if not e.done and (not e.hold or os.clock()-e.start>=0.55) then
                e.done=true
                st.t=nil
                local ok,err=pcall(e.run)
                if not ok then
                    R.log(err)
                    if st.page then label(st.funds,tr('升级失败，请重新打开。','Upgrade failed. Reopen window.'))
                    else notice(st,tostring(err):gsub('^.-%.lua:%d+: ','')) end
                end
            end
        elseif e.start then
            if e.meter then e.meter:SetWidthOverride(0) end
            e.start=nil;e.done=false
        end
    end
end
local function rows()
    for _,row in ipairs(FindAllOf('WBP_MineralHunterOrderRow_C') or {}) do
        if R.valid(row) and row:IsVisible() and R.valid(row.Item) and row.Item.bIsOrder then
            local s=O.read(row.Item.Order)
            if s then
                local parts={s.special and s.q==1 and tr('不限','Any') or U.h:GetQualityText(s.q):ToString()}
                if s.m>0 then parts[#parts+1]=L.mass(s.m) end
                if s.a>0 then parts[#parts+1]=L.active(s.a) end
                row.Text_Quality_0.TextBlock:SetText(FText(table.concat(parts,' · ')))
            end
        end
    end
end
function A.tick()
    if not U.live() then return end
    local st=A.st
    if not st or not R.shown(st.w) then
        if A.check and os.clock()<A.check then return end
        A.check=os.clock()+0.15
        local w
        for _,candidate in ipairs(FindAllOf('WBP_MineralHunterWindow_C') or {}) do
            if R.shown(candidate) then w=candidate;break end
        end
        if not R.shown(w) then A.st=nil;return end
        if not R.valid(w.Model) then return end
        if A.previous and R.same(w,A.previous.w) then
            st=A.previous
            st.m,st.a,st.gradeIndex=0,0,0
            notice(st,nil)
            A.st=st
        else
            st=mount(w)
            A.previous=st
        end
    end
    if not st.t or os.clock()-st.t>=0.09 then
        st.t=os.clock()
        update(st)
    end
    input(st)
end
A.rows=rows
return A
