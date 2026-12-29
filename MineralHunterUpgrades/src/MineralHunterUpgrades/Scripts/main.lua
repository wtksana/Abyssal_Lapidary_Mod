local dir=assert(debug.getinfo(1,"S").source:match("^@(.+[/\\])"))
local function module(name,...) return assert(loadfile(dir..name..".lua"))(...) end
local R=module("core/runtime")
local K=module("core/compat",R)
local C=module("core/rules")
local U=module("gameplay/cooperation",R,C,K)
local G=module("generation/ore",R,C,U)
local O=module("orders/contracts",R,C,U,G)
local W=module("ui/widgets",R)
local L=module("ui/catalog",R,C)
local A=module("ui/window",R,C,U,W,L,O)
local S=module("ui/settings",R,W,U,module("management/reset",R,U,O),C,L,O)
local function slow()
    R.try("cleanup",G.cleanup)
    R.try("language",R.refreshLanguage)
    if not R.problem then
        local ok,err=pcall(U.tick)
        if not ok then
            U.ready=false
            R.problem="Hunter"
            R.log("Compatibility / "..tostring(err))
            O.cancel()
        end
    end
    R.try("settings",S.tick,R.first("BP_GCMCPlayerController_C") or R.first("PlayerController"))
    if U.ready and not R.busy() then R.try("rows",A.rows) end
end
local function capture(ctx)
    if U.ready and R.same(ctx:get(),U.h) then R.try('basket',O.capture) end
end
K.check("Hunter",function()
    K.hooks()
    RegisterHook("/Script/GCMC.MineralHunterManager:PlaceInBasket",function()end,capture)
    RegisterHook("/Script/GCMC.MineralHunterManager:TakeBasketOre",capture)
end)
LoopInGameThreadWithDelay(250,slow)
LoopInGameThreadWithDelay(25,function()
    if U.job then R.try("search",O.tick) end
    if U.ready or U.delivery then R.try("delivery",O.deliver) end
    if U.ready then R.try("window",A.tick) end
end)
R.log("v1.0.6 loaded")
