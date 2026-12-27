-- BetterCrusher 1.0.0
local dir=assert(debug.getinfo(1,"S").source:match("^@(.+[/\\])"))
local function module(name,...) return assert(loadfile(dir..name..".lua"))(...) end
local R=module("core/runtime")
local file=io.open(dir..string.rep("../",9).."appmanifest_3797790.acf","r")
local manifest=file and file:read("a") or ""
if file then file:close() end
if not manifest:match('"appid"%s+"3797790"') or not manifest:match('"buildid"%s+"27480323"') then
    R.log("Unsupported or missing Steam build. Expected 27480323.")
    return
end
local U=module("gameplay/upgrade",R)
module("gameplay/protection",R,U).install()
LoopInGameThreadWithDelay(250,function()
    R.try("language",R.refreshLanguage)
    R.try("registration",U.tick)
end)
R.log("v1.0.0 loaded")
