-- BetterCrusher 1.0.4
local dir=assert(debug.getinfo(1,"S").source:match("^@(.+[/\\])"))
local function module(name,...) return assert(loadfile(dir..name..".lua"))(...) end
local R=module("core/runtime")
local K=module("core/compat",R)
local U=module("gameplay/upgrade",R,K)
K.check("Crusher",function()
    K.hooks()
    module("gameplay/protection",R,U).install()
end)
local W=module("ui/widgets",R)
local labels=module("ui/labels",R,U,W)
local settings=module("ui/settings",R,W,U,module("management/rollback",R,U))
LoopInGameThreadWithDelay(250,function()
    R.try("language",R.refreshLanguage)
    if R.busy() then U.last=nil
    elseif not R.problem then
        local ok,err=pcall(U.tick)
        if not ok then
            U.actor,U.machine=nil,nil
            R.problem="Crusher"
            R.log("Compatibility / "..tostring(err))
        elseif U.ready() then R.try("labels",labels) end
    end
    R.try("settings",settings.tick,R.first("BP_GCMCPlayerController_C") or R.first("PlayerController"))
end)
R.log("v1.0.4 loaded")
