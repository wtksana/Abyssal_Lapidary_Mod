local R,T,K=...
local A={}
local voxel="/Game/AGCMC/OreAndGem/BP_VoxelWorldCtl.BP_VoxelWorldCtl_C:"
local advance="/Script/GCMC.StorageMineralComponent:AdvanceStorageMineral"
local growth="/Game/AGCMC/OreAndGem/MineralCtl/BP_MineralCtl_Broodstone.BP_MineralCtl_Broodstone_C:UpdateGameTime"
local spread=voxel.."ConsumeMotherCorruptionSpreadCycles"
local multiplier=10
local function extra(minutes)
    if not (minutes>0 and minutes<math.huge) or R.busy() then return 0 end
    local day=T.takenDay("catalysis")
    if not day then return 0 end
    local clock=R.first("BP_TimeSubsystem_C")
    if not clock then return 0 end
    -- 本次区间的终点相对于服用日零点，只加速与当天重叠的部分。
    local finish=(clock:GetCurrentTotalDays()-day)*1440+clock:GetTimeOfDayInMinutes()
    local span=math.min(finish,1440)-math.max(finish-minutes,0)
    return math.max(0,span)*(multiplier-1)
end
local function stored(ore)
    if not R.valid(ore) then return false end
    local r={}
    ore:GetMotherStorageContext(r,r,r,r)
    return r.IsInStorage and R.valid(r.StorageMgr)
end
local function reaction(_,storage,_,inside,_,minutes)
    if not inside:get() or not R.valid(storage:get()) then return end
    local dt=minutes:get()
    local bonus=extra(dt)
    if bonus>0 then minutes:set(dt+bonus) end
end
local growing=false
local function broodstone(ctx,minutes,now)
    if growing then return end
    local bonus=extra(minutes:get())
    if bonus<=0 then return end
    local ctl=ctx:get()
    if not R.valid(ctl) or not stored(ctl.OwnerVoxelWorldCtl) then return end
    -- 仅补算新增时间，沿用原版系数、余额和邻矿选择。
    growing=true
    local ok,err=pcall(function() ctl:UpdateGameTime(bonus,now:get()) end)
    growing=false
    if not ok then error(err) end
end
local function corruption(ctx,minutes,cycles)
    local dt=minutes:get()
    local bonus=extra(dt)
    if bonus<=0 then return end
    local ore=ctx:get()
    if not stored(ore) then return end
    -- 蓝图已写回余数，再用余数加 dt 求商会漏算或提前传播。
    -- 从新余数还原本次跨过的整小时数，再并入额外时间。
    local remainder=ore.MotherCorruptionSpreadProgressMinutes
    local elapsed=math.floor(dt/60)
    if remainder+0.00001<dt%60 then elapsed=elapsed+1 end
    local total=remainder+bonus
    local count=elapsed+math.floor(total/60)
    ore.MotherCorruptionSpreadProgressMinutes=total%60
    local ok,err=pcall(function() cycles:set(count) end)
    if not ok then
        ore.MotherCorruptionSpreadProgressMinutes=remainder
        error(err)
    end
end
local registered={}
local function watch(path,fn)
    if registered[path] then return end
    RegisterHook(path,function(...)
        if T.blocked or T.disabled.catalysis then return end
        local ok,err=pcall(fn,...)
        if not ok then
            T.disabled.catalysis=true
            R.problem=R.problem or "catalysis"
            R.log("Compatibility / catalysis / "..tostring(err))
        end
    end)
    registered[path]=true
end
function A.watch()
    K.signature(advance,"Storage:Object ItemId:Struct InStorage:Bool MineralIndex:Int Minutes:Float ChangedOres:Array")
    K.signature(growth,"TimeProceeded:Float CurrentTime:Float")
    K.signature(spread,"TimeProceeded:Float SpreadCycles:Int")
    K.signature(voxel.."GetMotherStorageContext","StorageMgr:Object ItemGUID:Struct SourceWorldLocation:Struct IsInStorage:Bool")
    local clock=R.first("BP_TimeSubsystem_C")
    assert(clock and R.valid(clock.GetTimeOfDayInMinutes),"missing GetTimeOfDayInMinutes")
    watch(advance,reaction)
    watch(growth,broodstone)
    watch(spread,corruption)
end
return A
