local R=...
local W={gold={0.96,0.79,0.52},white={0.89,0.85,0.75},muted={0.65,0.66,0.63},
    green={0.51,0.89,0.77},red={1,0.48,0.34}}
function W.color(c)
    return {R=c[1],G=c[2],B=c[3],A=c[4] or 1}
end
function W.make(owner,name)
    local class=StaticFindObject("/Script/UMG."..name)
    assert(R.valid(class) and R.valid(owner.WidgetTree),"UMG 类未加载 "..name)
    local w=StaticConstructObject(class,owner.WidgetTree)
    assert(R.valid(w),"无法创建 "..name)
    return w
end
function W.text(owner,value,size,c)
    local w=W.make(owner,"TextBlock")
    w:SetText(FText(value))
    w:SetColorAndOpacity({SpecifiedColor=W.color(c or W.white),ColorUseRule=0})
    local font=w.Font
    font.Size=size or 16
    w:SetFont(font)
    w:SetAutoWrapText(true)
    return w
end
function W.add(box,child,space)
    box:AddChildToVerticalBox(child):SetPadding({Left=10,Right=10,Top=space or 4,Bottom=3})
    return child
end
function W.line(owner,box,value,color,size,space)
    return W.add(box,W.text(owner,value,size,color),space)
end
function W.background(owner,child,opacity)
    local w=W.make(owner,"Border")
    w:SetBrushColor(W.color({0.027,0.019,0.015,opacity or 0.96}))
    w:SetPadding({Left=9,Right=9,Top=9,Bottom=9})
    w:AddChild(child)
    return w
end
function W.button(menu,pc,label)
    local w=R.widget(menu,menu.Button_Setting_Others:GetClass(),pc)
    w.ButtonText=FText(label)
    return w
end
return W
