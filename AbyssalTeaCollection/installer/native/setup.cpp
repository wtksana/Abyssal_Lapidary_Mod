#include "deploy.hpp"
#include <shobjidl.h>

namespace tea {
enum Control { Title=10, Sub, Folder, Edit, Browse, Language, Game, Loader, Status, Hint, Keep, Install, Repair, Remove };
constexpr COLORREF ink=RGB(17,32,33), accent=RGB(13,91,78), muted=RGB(73,91,93), paper=RGB(247,250,249);
struct Window {
    bool untested=false;
    HWND dlg;
    int dpi;
    HBRUSH background=CreateSolidBrush(paper);
    HFONT textFont=font(15), titleZh=font(27,FW_BOLD), titleEn=font(22,FW_BOLD);
    explicit Window(HWND h):dlg(h),dpi(GetDpiForWindow(h)) {}
    ~Window() {
        for (auto f:{textFont,titleZh,titleEn}) DeleteObject(f);
        DeleteObject(background);
    }
    int px(int n) const { return MulDiv(n,dpi,96); }
    HFONT font(int size,int weight=FW_NORMAL) {
        return CreateFontW(-px(size),0,0,0,weight,0,0,0,DEFAULT_CHARSET,0,0,CLEARTYPE_QUALITY,0,L"Microsoft YaHei UI");
    }
    HWND item(int id) const { return GetDlgItem(dlg,id); }
    void set(int id,const wstring& text) { SetDlgItemTextW(dlg,id,text.c_str()); }
    wstring get(int id) {
        wstring s(GetWindowTextLengthW(item(id))+1,0);
        s.resize(GetDlgItemTextW(dlg,id,s.data(),int(s.size())));
        return s;
    }
    Path root() {
        auto s=get(Edit);
        auto i=s.find_first_not_of(L" \t\"");
        if (i==wstring::npos) return {};
        return s.substr(i,s.find_last_not_of(L" \t\"")-i+1);
    }
    void layout() {
        RECT r{0,0,px(640),px(406)}, work{};
        AdjustWindowRectExForDpi(&r,GetWindowLongW(dlg,GWL_STYLE),FALSE,GetWindowLongW(dlg,GWL_EXSTYLE),dpi);
        SystemParametersInfoW(SPI_GETWORKAREA,0,&work,0);
        int w=r.right-r.left,h=r.bottom-r.top;
        MoveWindow(dlg,(work.left+work.right-w)/2,(work.top+work.bottom-h)/2,w,h,TRUE);
        auto put=[&](int id,int x,int y,int width,int height) {
            MoveWindow(item(id),px(x),px(y),px(width),px(height),FALSE);
            SendDlgItemMessageW(dlg,id,WM_SETFONT,WPARAM(textFont),FALSE);
        };
        put(Title,26,16,590,41); put(Sub,28,61,460,27); put(Language,506,55,106,34);
        put(Folder,28,96,560,25); put(Edit,28,126,478,29); put(Browse,518,123,94,34);
        for (int i=0;i<4;++i) put(Game+i,28,171+i*26,584,25);
        put(Keep,28,286,584,30);
        put(Install,28,337,266,43); put(Repair,306,337,147,43); put(Remove,465,337,147,43);
        CheckDlgButton(dlg,Keep,BST_CHECKED);
        SendMessageW(dlg,WM_SETICON,ICON_BIG,LPARAM(LoadIconW(GetModuleHandleW(nullptr),MAKEINTRESOURCEW(1))));
    }
    void refresh() {
        untested=false;
        bool allowed=false, installed=false;
        wstring game,loaderLabel,status,hint;
        try {
            auto state=inspect(root());
            installed=!state.installed.files.empty();
            allowed=state.supported && !state.old;
            game=tr(L"游戏版本      ",L"Game       ");
            untested=state.supported && !state.verified();
            if (!state.supported) game+=tr(L"需要 Build 27480323 或更高版本及有效的 Steam 清单",
                                          L"Requires Build 27480323 or newer and a valid Steam manifest");
            else {
                if (state.verified()) game+=state.buildId==latestTested?L"1.0.8   ·   ":L"1.0.7   ·   ";
                game+=L"Build "+wide(to_string(state.buildId));
                if (untested) game+=tr(L"   ·   未验证，安装前请备份存档",L"   ·   Untested. Back up saves before installing.");
            }
            loaderLabel=L"UE4SS         ";
            try {
                loaderLabel+=state.checkLoader()? tr(L"已安装 4.0.0",L"4.0.0 installed") :
                    state.shared?tr(L"将补齐官方 4.0.0 缺失文件",L"Will restore missing 4.0.0 files"):
                    tr(L"将安装官方 4.0.0",L"Will install official 4.0.0");
            } catch (...) { allowed=false; loaderLabel+=message(); }
            status=tr(L"模组状态      ",L"Mod          ");
            if (state.old) status+=tr(L"请先备份、清理旧档，再卸载旧版深渊明眸茶。",L"Clean old saves and uninstall AbyssalInsight first.");
            else if (!installed) status+=tr(L"未安装",L"Not installed");
            else if (state.installed.files.size()==3) status+=tr(L"仅保留物品资源",L"Item assets only");
            else status+=tr(L"已安装 v",L"Installed v")+wide(state.installed.version);
            hint=untested?tr(L"最低 1.0.7  ·  最近验证 1.0.8  ·  请先退出游戏，部分功能可能不兼容。",
                             L"Min 1.0.7  ·  Tested to 1.0.8  ·  Quit first. Some features may not work."):
                tr(L"操作前请退出游戏，首次使用请备份存档。",L"Close the game and back up your saves before continuing.");
        } catch (...) { game=message(); }
        set(Game,game); set(Loader,loaderLabel); set(Status,status); set(Hint,hint);
        set(Install,installed?tr(L"更新 / 重新安装",L"Update / Reinstall"):tr(L"安装模组",L"Install mod"));
        EnableWindow(item(Install),allowed);
        EnableWindow(item(Repair),installed && allowed);
        EnableWindow(item(Remove),installed);
        // Leave the option readable even before installation. It applies only to uninstall.
    }
    void language() {
        auto name=tr(L"更多嗜好品·地渊茗百道",L"More Indulgences · Abyssal Tea Collection");
        SetWindowTextW(dlg,(name+tr(L" · 安装程序",L" · Setup")).c_str());
        SendDlgItemMessageW(dlg,Title,WM_SETFONT,WPARAM(zh?titleZh:titleEn),FALSE);
        set(Title,name);
        set(Sub,tr(L"安装器 v1.4.0     /     模组 v1.4.0     ·     Windows x64",L"Setup v1.4.0     /     Mod v1.4.0     ·     Windows x64"));
        set(Folder,tr(L"Steam 游戏目录",L"Steam game folder"));
        set(Language,tr(L"English",L"简体中文"));
        set(Browse,tr(L"浏览",L"Browse"));
        set(Keep,tr(L"卸载时保留物品资源包，兼容未清理的历史存档",L"Keep item assets for older saves when uninstalling"));
        set(Repair,tr(L"修复",L"Repair")); set(Remove,tr(L"卸载",L"Uninstall"));
        refresh(); InvalidateRect(dlg,nullptr,TRUE);
    }
    void browse() {
        IFileOpenDialog* picker=nullptr;
        if (FAILED(CoCreateInstance(CLSID_FileOpenDialog,nullptr,CLSCTX_INPROC_SERVER,IID_PPV_ARGS(&picker))))
            fail(tr(L"请手动输入游戏目录。",L"Enter the game folder manually."));
        picker->SetOptions(FOS_PICKFOLDERS|FOS_FORCEFILESYSTEM|FOS_PATHMUSTEXIST|FOS_DONTADDTORECENT);
        IShellItem* folder=nullptr;
        if (!root().empty() && SUCCEEDED(SHCreateItemFromParsingName(root().c_str(),nullptr,IID_PPV_ARGS(&folder)))) {
            picker->SetFolder(folder); folder->Release();
        }
        if (SUCCEEDED(picker->Show(dlg)) && SUCCEEDED(picker->GetResult(&folder))) {
            PWSTR path=nullptr;
            if (SUCCEEDED(folder->GetDisplayName(SIGDN_FILESYSPATH,&path))) {
                set(Edit,path); CoTaskMemFree(path);
            }
            folder->Release();
        }
        picker->Release();
    }
    void run(int id) {
        Op op=id==Remove?(IsDlgButtonChecked(dlg,Keep)==BST_CHECKED?Op::Keep:Op::Remove):id==Repair?Op::Repair:Op::Install;
        auto prompt=op==Op::Keep?
            tr(L"移除脚本，保留物品资源、设置和 UE4SS。历史存档兼容性仍待验证，请先备份。确认卸载？",
               L"Remove scripts and keep assets, settings and UE4SS? Back up saves first. Compatibility with older saves is unverified."):
            op==Op::Remove?
            tr(L"请确认已备份并清理所有相关存档。未清理的存档可能丢失物品引用。确认删除脚本及物品资源？",
               L"Back up and clean every affected save first. Other saves may lose item references. Remove scripts and assets?"):
            tr(L"请确认已退出游戏并备份存档。将安装或修复模组，并在缺少时补齐 UE4SS 4.0.0。继续？",
               L"Close the game and back up your saves. Install or repair the mod and add UE4SS 4.0.0 if missing?");
        if (MessageBoxW(dlg,(prompt+L"\n\n"+root().wstring()).c_str(),get(Title).c_str(),
            MB_ICONWARNING|MB_OKCANCEL|MB_DEFBUTTON2)!=IDOK) return;
        HCURSOR cursor=SetCursor(LoadCursorW(nullptr,IDC_WAIT));
        wstring result;
        bool ok=false;
        try {
            apply(root(),op);
            result=(id==Remove?tr(L"卸载完成，保留了设置和共享加载器。",L"Uninstalled. Settings and UE4SS were kept."):
                tr(L"完成。请从 Steam 启动游戏，打开设置中的「更多嗜好品」。",L"Done. Start the game from Steam and open Settings → More Indulgences."))
                +tr(L"\n日志位于 ",L"\nLog: ")+(localStore()/"install.log").wstring();
            ok=true;
        } catch (...) { result=message(); }
        SetCursor(cursor);
        refresh();
        MessageBoxW(dlg,result.c_str(),get(Title).c_str(),ok?MB_ICONINFORMATION:MB_ICONERROR);
    }
    void draw(DRAWITEMSTRUCT& d) {
        bool primary=d.CtlID==Install, off=d.itemState&ODS_DISABLED, down=d.itemState&ODS_SELECTED;
        COLORREF fill=off?RGB(222,230,228):primary?(down?RGB(8,68,58):accent):down?RGB(205,231,224):RGB(255,255,255);
        HDC dc=d.hDC;
        auto brush=HBRUSH(GetStockObject(DC_BRUSH));
        SetDCBrushColor(dc,fill); FillRect(dc,&d.rcItem,brush);
        if (!off && !primary) { SetDCBrushColor(dc,RGB(85,127,119)); FrameRect(dc,&d.rcItem,brush); }
        SetTextColor(dc,off?muted:primary?RGB(255,255,255):accent);
        SetBkMode(dc,TRANSPARENT);
        auto old=SelectObject(dc,textFont);
        DrawTextW(dc,get(d.CtlID).c_str(),-1,&d.rcItem,DT_CENTER|DT_VCENTER|DT_SINGLELINE);
        SelectObject(dc,old);
        if (d.itemState&ODS_FOCUS) { auto r=d.rcItem; InflateRect(&r,-4,-4); DrawFocusRect(dc,&r); }
    }
};
INT_PTR CALLBACK dialog(HWND h,UINT msg,WPARAM w,LPARAM l) {
    auto win=reinterpret_cast<Window*>(GetWindowLongPtrW(h,DWLP_USER));
    try {
        if (msg==WM_INITDIALOG) {
            win=new Window(h);
            SetWindowLongPtrW(h,DWLP_USER,LONG_PTR(win));
            win->layout();
            try { win->set(Edit,locate().wstring()); } catch (...) {}
            win->language(); SetFocus(win->item(Browse)); return FALSE;
        }
        if (!win) return FALSE;
        switch(msg) {
        case WM_CTLCOLORDLG: return INT_PTR(win->background);
        case WM_CTLCOLORSTATIC: {
            auto id=GetDlgCtrlID(HWND(l));
            SetTextColor(HDC(w),id==Game && win->untested?RGB(143,86,0):id==Title?accent:(id==Sub || id==Hint)?muted:ink);
            SetBkColor(HDC(w),paper);
            return INT_PTR(win->background);
        }
        case WM_DRAWITEM: win->draw(*reinterpret_cast<DRAWITEMSTRUCT*>(l)); return TRUE;
        case WM_COMMAND: {
            int id=LOWORD(w);
            if (id==Edit && HIWORD(w)==EN_CHANGE) {
                KillTimer(h,1); SetTimer(h,1,200,nullptr);
                for (int button:{Install,Repair,Remove}) EnableWindow(win->item(button),FALSE);
            } else if (id==IDCANCEL) EndDialog(h,0);
            else if (id==Language) { zh=!zh; win->language(); }
            else if (id==Browse) win->browse();
            else if (id>=Install && id<=Remove && IsWindowEnabled(win->item(id))) win->run(id);
            else return FALSE;
            return TRUE;
        }
        case WM_TIMER: if (w==1) { KillTimer(h,1); win->refresh(); } return TRUE;
        case WM_NCDESTROY: SetWindowLongPtrW(h,DWLP_USER,0); delete win; break;
        }
    } catch (...) { MessageBoxW(h,message().c_str(),L"Setup",MB_ICONERROR); }
    return FALSE;
}
}
int WINAPI wWinMain(HINSTANCE instance,HINSTANCE,LPWSTR,int) {
    using namespace tea;
    SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_SYSTEM32);
    if (__argc==3 && !wcscmp(__wargv[1],L"--verify")) {
        try { Payload check; return _wcsicmp(__wargv[2],wide(packedHash).c_str())?1:0; }
        catch (...) { return 1; }
    }
    if (__argc!=1) return 2;
    HRESULT hr=CoInitializeEx(nullptr,COINIT_APARTMENTTHREADED);
    auto result=DialogBoxParamW(instance,MAKEINTRESOURCEW(100),nullptr,dialog,0);
    if (SUCCEEDED(hr)) CoUninitialize();
    return result==-1?1:0;
}
