local R = {language="zh"}
function R.tr(zh,en)
    if R.language=="zh" then return zh end
    return en
end
function R.refreshLanguage()
    local lib=StaticFindObject("/Script/Engine.Default__KismetInternationalizationLibrary")
    if not R.valid(lib) then return false end
    local code=lib:GetCurrentLanguage()
    if type(code)~="string" then code=code:ToString() end
    if code=="" or code==R.culture then return false end
    R.culture=code
    R.language=code:lower():match("^zh") and "zh" or "en"
    R.log("language="..code.." / "..R.language)
    return true
end
function R.valid(x)
    return x ~= nil and x:IsValid()
end
function R.same(a,b)
    return R.valid(a) and R.valid(b) and a:GetAddress()==b:GetAddress()
end
function R.name(o)
    if R.valid(o) then return o:GetFName():ToString() end
end
function R.first(class)
    local x=FindFirstOf(class)
    if R.valid(x) then return x end
end
function R.load(path)
    local obj=StaticFindObject(path)
    if not R.valid(obj) then obj=LoadAsset(path) end
    if R.valid(obj) then return obj end
    -- IoStore additions may be mounted without entries in the base game's AssetRegistry.bin.
    local pkg,name=path:match("^(.+)%.([^%.]+)$")
    local lib=StaticFindObject("/Script/AssetRegistry.Default__AssetRegistryHelpers")
    if pkg and R.valid(lib) then
        obj=lib:GetAsset({PackageName=FName(pkg,EFindName.FNAME_Add),AssetName=FName(name,EFindName.FNAME_Add)})
    end
    if R.valid(obj) then return obj end
end
function R.log(s)
    print("[AbyssalTeaCollection] "..s.."\n")
end
local seen={}
function R.try(key,fn,...)
    local ok,result=pcall(fn,...)
    if ok then return result end
    local msg=tostring(result)
    if seen[key]~=msg then R.log(key.." / "..msg); seen[key]=msg end
end
function R.busy()
    local save=R.first("BP_SaveSubsystem_C")
    if not save then return true end
    if type(save.InSaving)~="boolean" or type(save.InLoading)~="boolean" then
        if not R.problem then R.log("Compatibility / missing save status") end
        R.problem="Save"
        return true
    end
    return save.InSaving or save.InLoading
end
function R.shown(w)
    return R.valid(w) and w:IsVisible() and w:IsInViewport()
end
function R.numberMap(map)
    local t={}
    map:ForEach(function(k,v) t[k:get()]=v:get() end)
    return t
end
function R.asset(short)
    return "/Game/AGCMC/"..short.."."..short:match("[^/]+$")
end
function R.widget(owner,cls,player)
    local lib=StaticFindObject("/Script/UMG.Default__WidgetBlueprintLibrary")
    assert(R.valid(lib) and R.valid(cls) and R.valid(owner) and R.valid(player),"控件依赖未加载")
    local w=lib:Create(owner,cls,player)
    assert(R.valid(w),"构建控件失败")
    return w
end
return R
