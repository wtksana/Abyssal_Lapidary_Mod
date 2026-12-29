local R,W,U,T,C,L,O=...
local S={}
local tr=R.tr
local state,hooked
local hook="/Game/AGCMC/MenuAndSetting/WBP_MenuButton.WBP_MenuButton_C:BndEvt__WBP_MenuButton_WBP_GCMCButton_K2Node_ComponentBoundEvent_1_Click__DelegateSignature"
local function display(st,msg,error)
    local status=tr("读档后可查看合作等级并准备卸载。","Load a save to view levels and reset upgrades.")
    if U.live() then
        local n,spent=C.progress(U.levels),U.spent()
        local h=U.h
        status=tr("合作升级进度","Upgrade progress").."    "..n.." / 31      "..tr("累计投入","Invested").."  "..L.cash(spent)
            .."\n"..tr("今日委托","Today's orders").."    "..h:GetOrdersToday().." / "..h:GetDailyOrderLimit()
            .."      "..tr("今日线索","Today's leads").."    "..#h:GetTodayLeads()
            .."\n"..tr("待交付的扩展订单","Pending expanded orders").."    "..O.pending()
        if U.delivery and U.delivery.failed then
            msg=tr("交付校验失败。可在此全额退款。","Delivery check failed. A full refund is available below.")
        end
    end
    st.status:SetText(FText(status))
    st.problem=R.problem
    if R.problem then
        msg=tr("接口不兼容，相关功能已暂停。详见 UE4SS.log · ","Incompatible interface. See UE4SS.log · ")..R.problem
        error=true
    end
    st.note:SetText(FText(msg or tr("卸载前请备份并领取全部扩展订单。","Back up your saves and collect expanded orders first.")))
    st.note:SetColorAndOpacity({SpecifiedColor=W.color(error and W.red or W.green),ColorUseRule=0})
    for _,a in pairs(st.actions) do
        if a.visible then a.button:SetVisibility(a.visible() and 0 or 1) end
    end
end
local function act(st,fn)
    local ok,result=pcall(fn)
    if not ok then
        R.log("settings / "..tostring(result))
        display(st,tostring(result):gsub("^.-%.lua:%d+: ",""),true)
    end
end
local function mount(menu,pc,previous)
    local title=tr("矿物猎人拓展升级","Mineral Hunter Upgrades")
    local sw=menu.WidgetSwitcher_Settings
    local src=menu.Button_Setting_Others
    local st={menu=menu,actions={},language=R.language,previous=previous and previous.previous}
    local body=W.make(menu,"VerticalBox")
    local scroll=W.make(menu,"ScrollBox")
    scroll:AddChild(body)
    local root=previous and previous.root or W.background(menu,scroll)
    local caption=title
    local button=previous and previous.button or W.button(menu,pc,caption)
    st.root,st.button=root,button
    local function add(b,fn,visible)
        st.actions[b:GetAddress()]={button=b,run=fn,visible=visible}
    end
    local function row()
        return W.add(body,W.make(menu,"HorizontalBox"),10)
    end
    local function control(line,text,fn,visible)
        local w=W.button(menu,pc,text)
        local slot=line:AddChildToHorizontalBox(w)
        slot:SetPadding({Left=0,Right=12,Top=3,Bottom=4})
        slot:SetSize({Value=1,SizeRule=1})
        add(w,fn,visible)
    end
    W.line(menu,body,title.."    v1.1.0",W.gold,22,12)
    st.status=W.line(menu,body,"",W.green,16)
    W.line(menu,body,tr("合作升级","Cooperation"),W.gold,20,20)
    W.line(menu,body,tr("在矿物猎人窗口中升级。定向寻矿失败不会扣费或占用次数。","Upgrade at the hunter window. Failed searches cost no money or quota."),W.muted)
    W.line(menu,body,tr("卸载准备","Prepare to uninstall"),W.gold,20,20)
    W.line(menu,body,tr("仅清理当前存档的合作等级和扩展记录。不退还升级费用，已获得矿石不受影响。",
        "Reset upgrades for this save only. Investments are not refunded. Collected ore is kept."),W.muted)
    st.note=W.line(menu,body,"",W.green,16,14)
    local line=row()
    control(line,tr("准备卸载","Prepare to uninstall"),function()
        st.confirm=T.check()
        display(st,tr("请确认已备份。此次清理不可撤销，不会自动保存。","Back up first. This cannot be undone and will not auto-save."),true)
    end,function()return not st.confirm and not U.removed end)
    control(line,tr("已备份，确认清理","Backed up. Reset"),function()
        local actor=st.confirm
        st.confirm=nil
        display(st,T.restore(actor))
    end,function()return st.confirm~=nil end)
    control(line,tr("取消","Cancel"),function() U.retiring=false;st.confirm=nil;display(st) end,function()return st.confirm~=nil end)
    control(line,tr("取消卸载","Resume"),function()
        U.retiring=false;st.confirm=nil;display(st)
    end,function()return U.retiring and not U.removed and not st.confirm end)
    control(line,tr("异常订单退款","Refund order"),function()
        display(st,O.refund())
    end,function()return U.delivery and U.delivery.failed end)
    add(button,function()
        st.confirm=nil
        menu:SelectSettingField(button,root)
        sw:SetActiveWidget(root)
        display(st)
    end)
    display(st)
    if previous then
        root:SetContent(scroll)
        button.ButtonText=FText(caption)
        button.WBP_GCMCText.TextBlock:SetText(button.ButtonText)
        state=st
        return
    end
    local ok,err=pcall(function()
        assert(R.valid(sw:AddChild(root)),"无法添加设置页面")
        assert(R.valid(src:GetParent():AddChild(button)),"无法添加设置按钮")
        menu.SettingsFieldButtons[#menu.SettingsFieldButtons+1]=button
    end)
    if not ok then
        root:RemoveFromParent()
        button:RemoveFromParent()
        error(err,0)
    end
    state=st
    R.log("settings mounted")
end
function S.tick(pc)
    if not R.valid(pc) then return end
    if state and R.valid(state.menu) and R.valid(state.root) and R.valid(state.root:GetParent()) and state.menu:IsInViewport() then
        if state.problem~=R.problem then display(state) end
        if state.language~=R.language then
            mount(state.menu,pc,state)
            return
        end
        if state.confirm and (R.busy() or not state.menu:IsVisible() or not R.same(state.menu.WidgetSwitcher_Settings:GetActiveWidget(),state.root)) then
            state.confirm=nil
            display(state)
        end
        return
    end
    if state then state.confirm=nil end
    local menu
    for _,w in ipairs(FindAllOf("WBP_PauseMenu_C") or {}) do
        if R.shown(w) and R.valid(w.WidgetSwitcher_Settings) and R.valid(w.Button_Setting_Others) then menu=w;break end
    end
    if not menu then return end
    if state and R.same(state.menu,menu) and R.valid(state.root) and R.valid(state.root:GetParent()) then return end
    if not hooked then
        RegisterHook(hook,function(ctx)
            local st=state
            local w=ctx:get()
            if not st or not R.valid(st.menu) or not R.valid(w) then return end
            local a=st.actions[w:GetAddress()]
            if a and R.same(a.button,w) and (not a.visible or a.visible()) then act(st,a.run) end
        end)
        hooked=true
    end
    mount(menu,pc)
end
function S.reset() state=nil end
return S
