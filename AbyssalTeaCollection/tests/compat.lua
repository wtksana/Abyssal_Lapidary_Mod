local root="src/AbyssalTeaCollection/Scripts/core/"
local R=dofile(root.."runtime.lua")
local K=assert(loadfile(root.."compat.lua"))(R)
local signature
local function label(name)
    return {GetFName=function()return {ToString=function()return name end} end}
end
function StaticFindObject()
    if not signature then return end
    return {IsValid=function()return true end,ForEachProperty=function(_,visit)
        for key,kind in signature:gmatch("(%w+):(%w+)") do
            local p=label(key)
            local cls=label(kind.."Property")
            p.GetClass=function()return cls end
            visit(p)
        end
    end}
end
local path="/Script/GCMC.Example:Test"
local expected="Amount:Int ReturnValue:Bool"
assert(not pcall(K.signature,path,expected))
for _,s in ipairs({"Amount:Int","Amount:Float ReturnValue:Bool","ReturnValue:Bool Amount:Int",expected.." Extra:Bool"}) do
    signature=s
    assert(not pcall(K.signature,path,expected))
end
signature=expected
assert(K.check("valid",K.signature,path,expected) and not R.problem)
signature=expected.." Temp:Int"
K.signature("/Game/Blueprint:Test",expected)
local writes=0
R.log=function()end
if K.check("blocked",K.signature,path,expected) then writes=writes+1 end
assert(writes==0 and R.problem=="blocked")
R.problem=nil
R.first=function()return {InSaving=false}end
assert(R.busy() and R.problem=="Save")
print("OK missing or changed signatures, deferred writes and missing save flags")
