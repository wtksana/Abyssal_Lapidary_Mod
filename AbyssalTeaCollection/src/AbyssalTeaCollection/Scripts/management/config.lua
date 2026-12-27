local file,R=...
local C={score=205,state="on",revision=0}
function C.parse(s)
    if type(s)~="string" or not s:match("^%d+$") then return nil end
    local n=tonumber(s)
    if n and n<=205 then return n end
end
local function read(path)
    local f=io.open(path,"rb")
    if not f then return end
    local s=f:read(4096) or ""
    f:close()
    local score,state=s:match("^FacetEstimateScore=(%d+)%s+State=(%a+)%s*$")
    if state=="on" or state=="off" or state=="pending" then return C.parse(score),state end
end
local function exists(path)
    local f=io.open(path,"rb")
    if f then f:close();return true end
end
local backup=file..".bak"
local score,state=read(file)
if not score then score,state=read(backup) end
if score then C.score,C.state=score,state
elseif exists(file) or exists(backup) then C.state="off" end
function C.save(raw,mode)
    local value=C.parse(raw)
    if not value then return false,R.tr("请输入 0 至 205 的整数。","Enter a whole number from 0 to 205.") end
    if mode~="on" and mode~="off" and mode~="pending" then return false,R.tr("状态无效","Invalid mod state.") end
    local temp=file..".tmp"
    local f=io.open(temp,"wb")
    if not f then return false,R.tr("无法写入设置，请检查目录权限。","Cannot write settings. Check folder permissions.") end
    local ok=f:write(("FacetEstimateScore=%d\nState=%s\n"):format(value,mode))
    local closed=f:close()
    local v,m=read(temp)
    if not ok or not closed or v~=value or m~=mode then return false,R.tr("保存失败，未改变设置。","Save failed. Settings are unchanged.") end
    if exists(file) then
        os.remove(backup)
        if not os.rename(file,backup) then return false,R.tr("设置备份失败。","Failed to back up settings.") end
    end
    if not os.rename(temp,file) then os.rename(backup,file); return false,R.tr("保存失败，已尝试恢复备份。","Save failed. Tried to restore the backup.") end
    C.score,C.state,C.revision=value,mode,C.revision+1
    return true,R.tr("设置已保存。","Settings saved.")
end
return C
