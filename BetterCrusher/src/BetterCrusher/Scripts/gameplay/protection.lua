local R,U=...
local P={}
function P.range(level)
    if level==4 then return 0.2,0.35 end
    if level==5 then return 0,0 end
end
local function apply(actor,facility,low,high)
    if not U.ready() or not R.same(U.actor,actor:get()) or facility:get():ToString()~="粉碎机" then return end
    local min,max=P.range(U.actor:GetUpgradeLevel(U.key(3)))
    if min then low:set(min);high:set(max) end
end
function P.install()
    -- Override the two output parameters after the game's own level resolution.
    RegisterHook("/Script/GCMC.HouseUpgradeSaveActor:ResolveOreCrusherEffects",function()end,
        function(actor,facility,_,low,high)
            R.try("damage",apply,actor,facility,low,high)
        end)
end
return P
