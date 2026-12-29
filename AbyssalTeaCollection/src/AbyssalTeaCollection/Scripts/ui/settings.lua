local R,W,C,T=...
local S={}
local tr=R.tr
local state,hooked
local hook="/Game/AGCMC/MenuAndSetting/WBP_MenuButton.WBP_MenuButton_C:BndEvt__WBP_MenuButton_WBP_GCMCButton_K2Node_ComponentBoundEvent_1_Click__DelegateSignature"
local function display(st,msg,error)
    local labels=R.language=="zh" and {on="已启用",off="已停用",pending="待卸载"}
        or {on="Enabled",off="Disabled",pending="Pending uninstall"}
    st.status:SetText(FText(tr("模组状态   ","Mod status   ")..labels[C.state].."      ·      "
        ..tr("固定预估评分 ","Fixed estimate score ")..C.score))
    st.problem=R.problem
    if R.problem then
        msg=tr("接口不兼容，相关功能已暂停。详见 UE4SS.log · ","Incompatible interface. See UE4SS.log · ")..R.problem
        error=true
    end
    st.note:SetText(FText(msg or tr("只影响售价和能力预估，不改变实际刻面得分。所有存档共用。",
        "Applies to estimates in all saves. Your actual score is unaffected.")))
    st.note:SetColorAndOpacity({SpecifiedColor=W.color(error and W.red or W.green),ColorUseRule=0})
    for _,a in pairs(st.actions) do
        if a.visible then a.button:SetVisibility(a.visible() and 0 or 1) end
    end
end
local function act(st,fn)
    local ok,result=pcall(fn)
    if not ok then
        R.log("settings / "..tostring(result))
        display(st,tostring(result),true)
    end
end
local function mount(menu,pc,previous)
    local title=tr("更多嗜好品·地渊茗百道","More Indulgences · Abyssal Tea Collection")
    local sw=menu.WidgetSwitcher_Settings
    local src=menu.Button_Setting_Others
    local st={menu=menu,actions={},language=R.language,previous=previous and previous.previous}
    local body=W.make(menu,"VerticalBox")
    local scroll=W.make(menu,"ScrollBox")
    scroll:AddChild(body)
    local root=previous and previous.root or W.background(menu,scroll)
    local caption=tr(title,"More Indulgences")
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
    W.line(menu,body,title.."    v1.4.0",W.gold,22,12)
    st.status=W.line(menu,body,"",W.green,16)
    W.line(menu,body,tr("茗百道·杨枝甘露 · 刻面预测","Mingbaidao · Mango Pomelo Sago · Facet preview"),W.gold,20,20)
    local line=row()
    line:AddChildToHorizontalBox(W.text(menu,tr("固定预估评分     ","Fixed estimate score     "),17)):SetVerticalAlignment(2)
    local size=W.make(menu,"SizeBox")
    size:SetWidthOverride(140);size:SetHeightOverride(42)
    local entry=W.make(menu,"EditableTextBox")
    entry.WidgetStyle.TextStyle.Font.Size=18
    entry:SetForegroundColor(W.color({0.08,0.05,0.035}))
    entry:SetText(FText(tostring(C.score)))
    size:AddChild(entry)
    line:AddChildToHorizontalBox(size)
    line:AddChildToHorizontalBox(W.text(menu,tr("     0 – 205 分","     0–205 points"),16,W.muted)):SetVerticalAlignment(2)
    local function save(value,mode,message)
        local ok,msg=C.save(value,mode)
        if ok then
            entry:SetText(FText(tostring(C.score)))
            st.confirm=nil
        end
        display(st,ok and (message or msg) or msg,not ok)
    end
    line=row()
    control(line,tr("保存设置","Save settings"),function() save(entry:GetText():ToString(),C.state) end)
    control(line,tr("恢复默认","Restore default"),function() save("205",C.state) end)
    st.note=W.line(menu,body,"",W.green,16,14)
    W.line(menu,body,tr("茗百道·伯牙绝弦 · 活化净化","Mingbaidao · Boya Juexian · Purification"),W.gold,20,20)
    W.line(menu,body,tr("饮用当日完成刻面的活化宝石永久免除活化异常，保留正面能力和售价加成。",
        "Quickened gems faceted today stay free of Quickening Anomalies. Positive effects and price bonuses remain."),W.muted)
    W.line(menu,body,tr("茗百道·芋泥麻薯牛乳茶 · 抛光与深层修补","Mingbaidao · Taro Mochi Milk Tea · Polishing and deep repair"),W.gold,20,20)
    W.line(menu,body,tr("手持抛光石来回摩擦，速度与半径翻倍，表面可修至 0%。",
        "Move the polishing stone back and forth. Speed and radius are doubled. Surface damage can reach 0%."),W.muted)
    W.line(menu,body,tr("修补脂注射速度翻倍。持续注射可扩大覆盖半径至约两倍并深入修复，下限由脂罐品质决定。",
        "Repair Grease injects twice as fast. Hold steady to reach deeper and roughly double the radius. Canister limits remain."),W.muted)
    W.line(menu,body,tr("茗百道·四季春 · 矿物催化","Mingbaidao · Four Seasons Spring · Mineral Catalysis"),W.gold,20,20)
    W.line(menu,body,tr("今日所有仓库内的特殊矿物以 10 倍速度转化，吞食、损耗与腐化传播也会同步加速。",
        "Special minerals in all storage transform at 10× speed today, including feeding, material loss and corruption spread."),W.muted)
    W.line(menu,body,tr("四种茶每天各可享用一次，效果可叠加，不占用原版普通嗜好品名额。",
        "Enjoy each drink once per day alongside one regular Indulgence. All four effects stack."),W.muted)
    W.line(menu,body,tr("模组管理","Mod management"),W.gold,20,20)
    W.line(menu,body,tr("停用后不再供应新茶，保留已购库存。变更供货后请重新打开商店。",
        "Disabling stops new supply and keeps purchased stock. Reopen the shop after changing supply."),W.muted)
    local function change(mode,msg) save(tostring(C.score),mode,msg) end
    line=row()
    control(line,tr("停用模组","Disable mod"),function() change("off",tr("玩法已停用，已购库存保留。","Mod disabled. Purchased stock is kept.")) end,function()return C.state=="on" end)
    control(line,tr("启用模组","Enable mod"),function() change("on",tr("玩法已启用。","Mod enabled.")) end,function()return C.state=="off" end)
    control(line,tr("卸载模组","Uninstall mod"),function()
        st.previous=C.state
        change("pending",tr("已停止供货。请备份存档，分别读档清理，再退出游戏运行安装器。",
            "Supply stopped. Back up each save, clean it in-game, then quit and run the installer."))
    end,function()return C.state~="pending" end)
    control(line,tr("撤销卸载","Cancel uninstall"),function() change(st.previous or "on",tr("已撤销。已清理的库存需从备份恢复。",
        "Uninstall cancelled. Cleared stock must be restored from a backup.")) end,function()return C.state=="pending" end)
    line=row()
    control(line,tr("清理当前档","Clean current save"),function()
        assert(R.valid(R.first("BP_ReceptionTable_C")) and not R.busy(),tr("请读档并等待存读档完成。","Load a save and wait until loading is complete."))
        st.confirm=R.first("BP_CharacterSubsystem_C")
        display(st,tr("仅移除当前档的四种茶、当天茶效和对应茶商库存，操作不可撤销。请先备份。",
            "This removes the four Mod teas, today's effects and their shop stock from this save. Back up first. This cannot be undone."),true)
    end,function()return C.state=="pending" and not st.confirm end)
    control(line,tr("确认已备份并清理","Backed up. Clean now"),function()
        assert(R.same(st.confirm,R.first("BP_CharacterSubsystem_C")),tr("存档已改变，请重新确认","The save changed. Confirm again."))
        local result=T.clean()
        st.confirm=nil
        display(st,result)
    end,function()return st.confirm~=nil end)
    control(line,tr("取消清理","Cancel cleaning"),function() st.confirm=nil;display(st,tr("已取消清理。","Cleaning cancelled.")) end,function()return st.confirm~=nil end)
    W.line(menu,body,tr("卸载时请先备份，逐档清理并另存。退出后用安装器移除文件，旧存档未清理时保留资源包。",
        "Back up first. Save each cleaned slot separately. Quit and use the installer to remove files. Keep the asset pack for uncleared saves."),W.muted,15,12)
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
