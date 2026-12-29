local R,U,O=...
local T={}
function T.check()
    assert(U.live() and not U.lock and not U.delivery and not U.h.bClaiming,
        R.tr('请等待存读档及交付结束。','Wait for loading and delivery to finish.'))
    U.retiring=true
    O.cancel()
    local n=O.pending()
    assert(n==0,R.tr('请先领取待交付订单，剩余 ','Collect pending orders first. Remaining ')..n)
    return U.h
end
function T.restore(h)
    assert(R.same(h,T.check()))
    O.pending(true)
    U.reset()
    return R.tr('已清理。请另存并核对。其他存档须分别处理，退出游戏后用安装器卸载。','Reset complete. Save to a new slot, check each save, exit and run the uninstaller.')
end
return T
