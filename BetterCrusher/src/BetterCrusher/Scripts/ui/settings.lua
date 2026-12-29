local R,W,U,T=...
local S={}
local tr=R.tr
local state,hooked
local hook="/Game/AGCMC/MenuAndSetting/WBP_MenuButton.WBP_MenuButton_C:BndEvt__WBP_MenuButton_WBP_GCMCButton_K2Node_ComponentBoundEvent_1_Click__DelegateSignature"
local function display(st,msg,error)
    local status=tr("读档后可查看等级和回退当前存档。","Load a save to view levels and reset upgrades.")
    if U.ready() and not R.busy() then
        local l=U.levels()
        local b=U.machine
        local extra=l[3]==5 and tr("无损分离","Lossless separation") or l[3]==4 and tr("精密破碎","Precision crushing") or tr("原版损伤","Standard damage")
        status=string.format(tr("最大容量   Lv.%d    %.0f kg\n材料获取量   Lv.%d    %.0f%%\n粉碎强度   Lv.%d    最大硬度 %d    ·    %s",
            "Capacity   Lv.%d    %.0f kg\nMaterial yield   Lv.%d    %.0f%%\nStrength   Lv.%d    Max hardness %d    ·    %s"),
            l[1],b.MaxWeightGrams/1000,l[2],b.MaterialYieldMultiplier*100,l[3],b.MaxPulverizeHardness,extra)
    end
    st.status:SetText(FText(status))
    st.problem=R.problem
    if R.problem then
        msg=tr("接口不兼容，相关功能已暂停。详见 UE4SS.log · ","Incompatible interface. See UE4SS.log · ")..R.problem
        error=true
    end
    st.note:SetText(FText(msg or tr("卸载前请备份存档，清空破碎机并收取全部产物。","Back up your saves, empty the crusher and collect all results before uninstalling.")))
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
    local title=tr("破碎机拓展升级","Crusher Upgrades")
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
    W.line(menu,body,title.."    v1.0.4",W.gold,22,12)
    st.status=W.line(menu,body,"",W.green,16)
    W.line(menu,body,tr("宝石保护","Gem protection"),W.gold,20,20)
    W.line(menu,body,tr("四级将额外损伤减半，五级不再造成额外损伤。两种模式下都只保护保留的宝石。",
        "Lv.4 halves added damage. Lv.5 prevents it. Both modes protect only retained gems."),W.muted)
    W.line(menu,body,tr("卸载准备","Prepare to uninstall"),W.gold,20,20)
    W.line(menu,body,tr("仅回退当前存档超出原版上限的等级，容量、材料、强度上限分别为 3、2、3。已消耗的金钱、材料与时间不返还。",
        "Reset this save to the original caps of 3 / 2 / 3. Lower levels stay unchanged. No refunds of money, materials or time."),W.muted)
    st.note=W.line(menu,body,"",W.green,16,14)
    local line=row()
    control(line,tr("回退当前存档","Reset this save"),function()
        st.confirm=T.check()
        display(st,tr("请确认已备份。此次回退不可撤销，不会自动保存。","Back up first. This cannot be undone and will not auto-save."),true)
    end,function()return not st.confirm end)
    control(line,tr("已备份，确认回退","Backed up. Reset"),function()
        local actor=st.confirm
        st.confirm=nil
        display(st,T.restore(actor))
    end,function()return st.confirm~=nil end)
    control(line,tr("取消","Cancel"),function() st.confirm=nil;display(st) end,function()return st.confirm~=nil end)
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
