#pragma once
#define NOMINMAX
#include <windows.h>
#include <tlhelp32.h>
#include <shlobj.h>
#include <bcrypt.h>
#include <algorithm>
#include <charconv>
#include <filesystem>
#include <fstream>
#include <map>
#include <string>
#include <vector>
#include <stdexcept>

namespace tea {
namespace fs = std::filesystem;
using std::string, std::wstring, std::string_view, std::to_string;
using Path = fs::path;
using Files = std::map<string,string>;
bool zh = PRIMARYLANGID(GetUserDefaultUILanguage()) == LANG_CHINESE;
wstring tr(const wchar_t* cn, const wchar_t* en) { return zh ? cn : en; }
struct Failure { wstring text; };
[[noreturn]] void fail(const wstring& reason) { throw Failure{reason}; }
wstring wide(string_view s) {
    int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, s.data(), int(s.size()), nullptr, 0);
    wstring out(n,0);
    if (n) MultiByteToWideChar(CP_UTF8, 0, s.data(), int(s.size()), out.data(), n);
    return out;
}
string utf8(const wstring& s) {
    int n = WideCharToMultiByte(CP_UTF8, 0, s.data(), int(s.size()), nullptr, 0, nullptr, nullptr);
    string out(n,0);
    if (n) WideCharToMultiByte(CP_UTF8, 0, s.data(), int(s.size()), out.data(), n, nullptr, nullptr);
    return out;
}
wstring message() {
    try { throw; }
    catch (const Failure& e) { return e.text; }
    catch (const fs::filesystem_error& e) {
        return tr(L"文件操作失败，请检查权限和磁盘空间。\n", L"Check file permissions and disk space.\n") +
               e.path1().wstring() + L"\n" + wide(e.code().message());
    }
    catch (...) { return tr(L"安装器出现错误。",L"Setup failed."); }
}
constexpr auto modVersion = "1.4.0";
const string bin = "GCMC/Binaries/Win64/", loader = bin+"ue4ss/";
const string mod = loader+"Mods/AbyssalTeaCollection/", pack = "GCMC/Content/Paks/AbyssalTeaCollection_P.";
const string receipt = bin+"AbyssalTeaCollection.install.json";
const string proxy = bin+"dwmapi.dll", dll = loader+"UE4SS.dll", settings = loader+"UE4SS-settings.ini";
const string legacy = loader+"Mods/AbyssalInsight/Scripts/main.lua";
const string acf = "appmanifest_3797790.acf";
constexpr unsigned minimumBuild = 27480323;
constexpr unsigned latestTested = 27716229;
unsigned parseBuild(string_view text) {
    if (text.empty() || text.front()=='0') return 0;
    unsigned number=0;
    auto end=text.data()+text.size();
    auto result=std::from_chars(text.data(),end,number);
    return result.ec==std::errc{} && result.ptr==end ? number : 0;
}
struct Entry { const char* name; size_t size; const char* hash; };
#include "payload.hpp"
bool own(string_view key) { return key.starts_with(mod) || key.starts_with(pack); }
const Entry* findEntry(string_view key) {
    for (const auto& e: entries) if (key==e.name) return &e;
    return nullptr;
}
string hash(string_view data) {
    BYTE bytes[32];
    if (data.size()>MAXDWORD || BCryptHash(BCRYPT_SHA256_ALG_HANDLE, nullptr, 0,
            (PUCHAR)data.data(), ULONG(data.size()), bytes, sizeof(bytes))!=0)
        fail(tr(L"无法计算文件校验值。", L"File hashing failed."));
    string result;
    for (BYTE n:bytes) {
        constexpr char hex[]="0123456789ABCDEF";
        result+=hex[n>>4]; result+=hex[n&15];
    }
    return result;
}
[[noreturn]] void corrupt() { fail(tr(L"安装包校验失败，请重新下载。",L"Corrupt installer. Download it again.")); }
struct Payload {
    string bytes;
    std::map<string,string_view> files;
    Payload():bytes(rawSize,0) {
        auto res=FindResourceW(nullptr,MAKEINTRESOURCEW(101),RT_RCDATA);
        auto addr=res ? LockResource(LoadResource(nullptr,res)) : nullptr;
        size_t len=SizeofResource(nullptr,res);
        if (!addr || hash({(const char*)addr,len})!=packedHash) corrupt();
        // LLVM-MinGW lacks compressapi.h. Bind only to the system Cabinet library.
        static HMODULE lib=LoadLibraryExW(L"cabinet.dll",nullptr,LOAD_LIBRARY_SEARCH_SYSTEM32);
        if (!lib) corrupt();
        auto open=(BOOL(WINAPI*)(DWORD,void*,HANDLE*))GetProcAddress(lib,"CreateDecompressor");
        auto expand=(BOOL(WINAPI*)(HANDLE,const void*,SIZE_T,void*,SIZE_T,SIZE_T*))GetProcAddress(lib,"Decompress");
        auto close=(BOOL(WINAPI*)(HANDLE))GetProcAddress(lib,"CloseDecompressor");
        HANDLE handle{};
        if (!open || !expand || !close || !open(5,nullptr,&handle)) corrupt();
        SIZE_T size{};
        auto ok=expand(handle,addr,len,bytes.data(),bytes.size(),&size);
        close(handle);
        if (!ok || size!=rawSize) corrupt();
        string_view rest(bytes);
        for (auto& e: entries) {
            if (e.size>rest.size() || hash(rest.substr(0,e.size))!=e.hash) corrupt();
            files.emplace(e.name,rest.substr(0,e.size));
            rest.remove_prefix(e.size);
        }
        if (!rest.empty()) corrupt();
    }
    Payload(const Payload&)=delete;
};
string read(const Path& p, size_t limit=64*1024*1024) {
    auto n=fs::file_size(p);
    if (n>limit) fail(tr(L"文件过大，请检查 ",L"Unexpected file size: ")+p.wstring());
    string s(n,0);
    std::ifstream f(p,std::ios::binary);
    if (!f.read(s.data(),n)) fail(tr(L"读取失败 ",L"Cannot read ")+p.wstring());
    return s;
}
Path checked(const Path& root,const string& rel) {
    // Only embedded names and validated manifest keys may reach deployment.
    Path p=root;
    for (const auto& part: Path(rel)) {
        if (part.has_root_path() || part==L".." || part==L".") corrupt();
        p/=part;
        DWORD a=GetFileAttributesW(p.c_str());
        if (a==INVALID_FILE_ATTRIBUTES) {
            DWORD err=GetLastError();
            if (err!=ERROR_FILE_NOT_FOUND && err!=ERROR_PATH_NOT_FOUND)
                fail(tr(L"无法访问 ",L"Cannot access ")+p.wstring());
        } else if (a&FILE_ATTRIBUTE_REPARSE_POINT)
            fail(tr(L"拒绝写入链接路径 ",L"Linked path refused: ")+p.wstring());
    }
    return p;
}
struct Manifest {
    string version;
    Files files;
    string json() const {
        string s="{\"Version\":\""+version+"\",\"Files\":{";
        bool first=true;
        for (auto& [key,digest]:files) {
            if (!first) s+=',';
            s+="\""+key+"\":\""+digest+"\""; first=false;
        }
        return s+"}}";
    }
};
// Receipts generated by the original System.Text.Json installer use plain ASCII
// names, dotted versions and hex digests. Reject escapes and arbitrary paths.
struct Reader {
    string_view s;
    [[noreturn]] static void invalid() {
        fail(tr(L"安装清单损坏或含未知文件，已停止。",L"Invalid manifest or unknown files. Stopped."));
    }
    void space() { while (!s.empty() && (s[0]==' '||s[0]=='\r'||s[0]=='\n'||s[0]=='\t')) s.remove_prefix(1); }
    bool take(char c) { space(); if (s.empty()||s.front()!=c) return false; s.remove_prefix(1); return true; }
    void need(char c) { if (!take(c)) invalid(); }
    string word() {
        need('"'); auto n=s.find('"');
        if (n==string_view::npos || !n) invalid();
        string v(s.substr(0,n)); s.remove_prefix(n+1); return v;
    }
    Manifest parse() {
        Manifest m;
        need('{');
        do {
            auto field=word(); need(':');
            if (field=="Version" && m.version.empty()) {
                m.version=word();
                if (m.version.size()>32 || m.version.find_first_not_of("0123456789.")!=string::npos) invalid();
            } else if (field=="Files" && m.files.empty()) {
                need('{');
                do {
                    auto key=word(); need(':'); auto val=word();
                    if (!own(key) || !findEntry(key) || val.size()!=64 ||
                        val.find_first_not_of("0123456789ABCDEF")!=string::npos ||
                        !m.files.emplace(key,val).second) invalid();
                } while(take(','));
                need('}');
            } else invalid();
        } while(take(','));
        need('}'); space();
        if (!s.empty() || m.version.empty() || m.files.empty()) invalid();
        return m;
    }
};

std::vector<string> values(const string& text, const string& key) {
    std::vector<string> out;
    string token="\""+key+"\"";
    size_t pos=0;
    while ((pos=text.find(token,pos))!=string::npos) {
        pos+=token.size();
        auto start=text.find_first_not_of(" \t\r\n",pos);
        if (start==string::npos || text[start]!='"') continue;
        auto end=text.find('"',start+1);
        if (end==string::npos) break;
        auto v=text.substr(start+1,end-start-1);
        for (size_t i=0;(i=v.find("\\\\",i))!=string::npos;++i) v.erase(i,1);
        out.push_back(v); pos=end+1;
    }
    return out;
}
string value(const string& text,const string& key) {
    auto v=values(text,key); return v.empty()? "" : v.front();
}
Path locateAt(Path steam) {
    std::vector<Path> paths{steam};
    Path vdf=steam/"steamapps/libraryfolders.vdf";
    if (fs::is_regular_file(vdf))
        for (auto& s:values(read(vdf),"path")) if (Path(wide(s)).is_absolute()) paths.emplace_back(wide(s));
    for (auto& p:paths) {
        auto file=p/"steamapps"/acf;
        if (!fs::is_regular_file(file)) continue;
        string text=read(file);
        Path dir=wide(value(text,"installdir"));
        if (value(text,"appid")=="3797790" && !dir.empty() && dir==dir.filename() && dir!="." && dir!="..")
            return (file.parent_path()/"common"/dir).make_preferred();
    }
    return {};
}
Path locate() {
    wchar_t path[4096]{};
    DWORD len=sizeof(path);
    if (RegGetValueW(HKEY_CURRENT_USER,L"Software\\Valve\\Steam",L"SteamPath",RRF_RT_REG_SZ,nullptr,path,&len)) return {};
    return locateAt(path);
}
struct State {
    Path root;
    Manifest installed;
    unsigned buildId{};
    bool verified() const { return supported && (buildId==minimumBuild || buildId==latestTested); }
    bool supported{},shared{},old{};
    bool has(const string& key) const { return fs::is_regular_file(checked(root,key)); }
    bool checkLoader() const {
        bool complete=has(settings);
        for (auto& key:{proxy,dll}) {
            if (!has(key)) { complete=false; continue; }
            if (hash(read(checked(root,key)))!=findEntry(key)->hash)
                fail(tr(L"现有加载器与官方 4.0.0 不匹配，已停止。",L"Existing loader differs from official 4.0.0. Stopped."));
        }
        for (auto name:{"xinput1_3.dll","winmm.dll","version.dll","UE4SS.dll","dxgi.dll","dinput8.dll"})
            if (has(bin+name)) fail(tr(L"发现其他加载器 ",L"Conflicting loader: ")+wide(name));
        return complete;
    }
};
State inspect(Path root) {
    root=root.lexically_normal();
    if (!root.has_filename()) root=root.parent_path();
    State s{root,{}};
    if (!root.is_absolute() || !s.has("GCMC.exe") || !s.has(bin+"GCMC-Win64-Shipping.exe") ||
        !s.has("GCMC/Content/Paks/GCMC-Windows.utoc"))
        fail(tr(L"请选择 Steam 库中包含 GCMC.exe 的游戏根目录。",L"Select the Steam game folder containing GCMC.exe."));
    auto file=root.parent_path().parent_path()/acf;
    if (fs::is_regular_file(file)) {
        auto text=read(file);
        s.buildId=parseBuild(value(text,"buildid"));
        s.supported=value(text,"appid")=="3797790" && s.buildId>=minimumBuild &&
            !_wcsicmp(root.filename().c_str(),wide(value(text,"installdir")).c_str());
    }
    if (s.has(receipt)) s.installed=Reader{read(root/receipt,128*1024)}.parse();
    s.shared=s.has(proxy)||s.has(dll)||s.has(settings);
    s.old=s.has(legacy);
    return s;
}

struct Handle {
    HANDLE h;
    ~Handle() { if (h && h!=INVALID_HANDLE_VALUE) CloseHandle(h); }
};
bool gameRunning() {
    Handle snap{CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS,0)};
    PROCESSENTRY32W p{};
    p.dwSize=sizeof(p);
    if (!Process32FirstW(snap.h,&p)) return true;
    do {
        if (!_wcsicmp(p.szExeFile,L"GCMC.exe") || !_wcsicmp(p.szExeFile,L"GCMC-Win64-Shipping.exe")) return true;
    } while (Process32NextW(snap.h,&p));
    return GetLastError()!=ERROR_NO_MORE_FILES;
}
struct Gate {
    Handle mutex{CreateMutexW(nullptr,FALSE,L"Local\\AbyssalTeaCollectionInstaller")};
    Gate() {
        DWORD result=WaitForSingleObject(mutex.h,0);
        if (result!=WAIT_OBJECT_0 && result!=WAIT_ABANDONED)
            fail(tr(L"安装器已在运行。",L"Setup is already running."));
    }
    ~Gate(){ ReleaseMutex(mutex.h); }
};
Path localStore() {
    PWSTR local=nullptr;
    if (FAILED(SHGetKnownFolderPath(FOLDERID_LocalAppData,0,nullptr,&local)))
        fail(tr(L"无法定位本地应用目录。",L"Local app data unavailable."));
    Path p(local); CoTaskMemFree(local);
    return p/"AbyssalTeaCollection";
}
wstring uniqueId() {
    GUID id{}; wchar_t text[40];
    if (FAILED(CoCreateGuid(&id)) || !StringFromGUID2(id,text,40)) corrupt();
    return text;
}
string timestamp() {
    SYSTEMTIME t; GetLocalTime(&t);
    char buf[32];
    snprintf(buf,sizeof(buf),"%04u%02u%02u-%02u%02u%02u",t.wYear,t.wMonth,t.wDay,t.wHour,t.wMinute,t.wSecond);
    return buf;
}
void log(const Path& store,const string& line) {
    fs::create_directories(store);
    std::ofstream f(store/"install.log",std::ios::app);
    if (!(f<<timestamp()<<" "<<line<<std::endl)) fail(tr(L"无法写入安装日志。",L"Cannot write installation log."));
}
void replace(const Path& dest,string_view data,bool overwrite) {
    fs::create_directories(dest.parent_path());
    auto temp=dest.parent_path()/(uniqueId()+L".tmp");
    auto error=[&](){ fail(tr(L"写入或校验失败，请检查权限和磁盘空间。\n",L"Write or verification failed. Check permissions and disk space.\n")+dest.wstring()); };
    HANDLE h=CreateFileW(temp.c_str(),GENERIC_WRITE,0,nullptr,CREATE_NEW,FILE_ATTRIBUTE_NORMAL,nullptr);
    if (h==INVALID_HANDLE_VALUE) error();
    DWORD written{};
    BOOL ok=WriteFile(h,data.data(),DWORD(data.size()),&written,nullptr);
    CloseHandle(h);
    try {
        if (!ok || written!=data.size() || hash(read(temp))!=hash(data) ||
            !MoveFileExW(temp.c_str(),dest.c_str(),MOVEFILE_WRITE_THROUGH|(overwrite?MOVEFILE_REPLACE_EXISTING:0))) error();
    } catch (...) { DeleteFileW(temp.c_str()); throw; }
}
enum class Op { Install, Repair, Keep, Remove };
struct Change {
    string key;
    bool existed,erase;
    string_view data;
};

#ifdef TEA_TEST
struct Simulation { Path store; bool running=false; size_t interrupt=0; };
#endif
void apply(const Path& dir,Op op
#ifdef TEA_TEST
    ,Simulation test
#endif
) {
#ifdef TEA_TEST
    auto store=test.store;
    bool running=test.running;
#else
    Gate gate;
    auto store=localStore();
    bool running=gameRunning();
#endif
    if (running) fail(tr(L"请完全退出游戏再操作。",L"Close the game before continuing."));
    const State s=inspect(dir);
    bool remove=op==Op::Keep || op==Op::Remove;
    if (op!=Op::Install && s.installed.files.empty()) fail(tr(L"未找到安装清单。",L"No installation manifest."));
    if (!remove) {
        if (!s.supported) fail(tr(L"仅支持 Steam Build 27480323 及以上，请核对游戏目录和 Steam 清单。",L"Only Steam Build 27480323 or later is supported. Check the Steam manifest and folder."));
        if (s.old) fail(tr(L"请先清理存档并卸载旧版深渊明眸茶。",L"Clean your saves and uninstall AbyssalInsight first."));
        s.checkLoader();
    }
    static const Payload payload;
    std::vector<Change> plan;
    Manifest next{modVersion,{}};
    for (auto& e:entries) {
        string key=e.name;
        if (!own(key) && remove) continue;
        auto dest=checked(s.root,key);
        bool exists=fs::exists(dest);
        if (exists && !fs::is_regular_file(dest)) fail(tr(L"文件路径冲突 ",L"Path conflict: ")+dest.wstring());
        if (!own(key) && exists) continue;
        auto found=s.installed.files.find(key);
        bool known=found!=s.installed.files.end();
        if (remove) {
            if (!known) continue;
            if (exists && hash(read(dest))!=found->second)
                fail(tr(L"文件已被修改，请先备份并修复 ",L"Back up and repair modified file: ")+wide(key));
            if (op==Op::Keep && key.starts_with(pack)) {
                if (exists) next.files.emplace(*found);
                continue;
            }
            if (exists) plan.push_back({key,true,true,{}});
        } else {
            if (exists && !known) fail(tr(L"文件冲突，未覆盖 ",L"File conflict: ")+wide(key));
            if (own(key)) next.files[key]=e.hash;
            plan.push_back({key,exists,false,payload.files.at(key)});
        }
    }
    if (op==Op::Keep && next.files.size()!=3) fail(tr(L"物品资源不完整，请先修复。",L"Missing assets. Run Repair first."));
    const string json=next.json();
    plan.push_back({receipt,!s.installed.files.empty(),next.files.empty(),json});
    const auto backup=store/"backups"/(timestamp()+"-"+utf8(uniqueId()));
    const char* labels[]={"Install","Repair","KeepAssets","Remove"};
    log(store,string(labels[int(op)])+" "+utf8(s.root.wstring())+" backup "+utf8(backup.wstring()));
    size_t completed=0;
    try {
        for (const auto& c:plan) {
            auto dest=checked(s.root,c.key);
            if (c.existed) {
                auto copy=checked(backup,c.key);
                fs::create_directories(copy.parent_path());
                fs::copy_file(dest,copy);
            }
            if (c.erase) {
                if (!DeleteFileW(dest.c_str())) fail(tr(L"删除失败 ",L"Cannot delete ")+dest.wstring());
            } else replace(dest,c.data,c.existed);
            ++completed;
#ifdef TEA_TEST
            if (completed==test.interrupt) fail(L"simulated failure");
#endif
        }
        log(store,"OK");
    } catch (...) {
        auto reason=message();
        bool incomplete=false;
        while (completed) {
            const auto& c=plan[--completed];
            try {
                auto dest=checked(s.root,c.key);
                if (c.existed) replace(dest,read(checked(backup,c.key)),true);
                else fs::remove(dest);
            } catch (...) { incomplete=true; }
        }
        try { log(store,(incomplete?"ROLLBACK INCOMPLETE ":"ROLLBACK ")+utf8(reason)); } catch (...) {}
        if (incomplete) fail(tr(L"回滚未完成，请检查备份 ",L"Rollback incomplete. Check ")+backup.wstring());
        fail(reason);
    }
}
} // namespace tea
