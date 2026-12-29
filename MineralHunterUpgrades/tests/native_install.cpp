#define HUNTER_TEST
#include "deploy.hpp"
#include <iostream>

using namespace hunter;
void check(bool ok,const char* label) {
    if (!ok) fail(L"FAILED: "+wide(label));
    std::cout<<"OK "<<label<<std::endl;
}
int wmain() {
    Path workspace;
    try {
        auto parent=fs::absolute(".work/native");
        auto tmp=parent/(L"临时 测试-"+uniqueId());
        if (!fs::create_directory(tmp)) return 1;
        workspace=tmp;
        auto steam=tmp/"Steam";
        auto apps=tmp/L"游戏 库/steamapps";
        auto root=apps/"common/Abyssal Lapidary";
        auto main=root/(mod+"Scripts/main.lua"), ini=root/(loader+"Mods/AbyssalTeaCollection/tea.local.ini"), asset=root/(pack+"utoc");
        auto other=root/(loader+"Mods/AbyssalTeaCollection/Scripts/main.lua"), list=root/(loader+"Mods/mods.txt");
        auto write=[](const Path& p,string_view data="") { replace(p,data,fs::exists(p)); };
        auto version=[&](string id) {
            write(apps/acf,"\"appid\" \"3797790\" \"installdir\" \"Abyssal Lapidary\" \"buildid\" \""+id+"\"");
        };
        auto run=[&](Op op,size_t at=0,bool running=false){apply(root,op,{tmp/"log",running,at});};
        auto reject=[&](Op op,const wchar_t* reason,size_t at=0,bool running=false) {
            try { run(op,at,running); }
            catch (...) {
                auto msg=message();
                if (msg.find(reason)==wstring::npos) fail(L"Unexpected error: "+msg);
                std::cout<<"OK blocked "<<utf8(reason)<<std::endl; return;
            }
            fail(L"Expected rejection: "+wstring(reason));
        };
        zh=false;
        write(root/"GCMC.exe"); write(root/(bin+"GCMC-Win64-Shipping.exe"));
        write(root/"GCMC/Content/Paks/GCMC-Windows.utoc");
        version("0");
        reject(Op::Install,L"Only Steam Build");
        zh=true; reject(Op::Install,L"仅支持"); zh=false;
        version("27480323");
        check(inspect(root).verified() && inspect(root).buildId==minimumBuild,"Steam 1.0.7");
        version("27716229");
        check(inspect(root).verified() && inspect(root).buildId==latestTested,"Steam 1.0.8");
        for (auto invalid:{"", "27480322", "27716229x", "-1", "9999999999999999999999", "027716229"}) {
            version(invalid);
            reject(Op::Install,L"Only Steam Build");
        }
        version("27500000");
        check(inspect(root).supported && !inspect(root).verified(),"intermediate untested build");
        write(apps/acf,"\"appid\" \"3797791\" \"installdir\" \"Abyssal Lapidary\" \"buildid\" \"30000000\"");
        reject(Op::Install,L"Only Steam Build");
        write(apps/acf,"\"appid\" \"3797790\" \"installdir\" \"Other\" \"buildid\" \"30000000\"");
        reject(Op::Install,L"Only Steam Build");
        version("30000000");
        check(inspect(root).supported && !inspect(root).verified(),"future build, warning only");
        string escaped;
        for (char c:utf8(apps.parent_path().wstring())) { if (c=='\\') escaped+='\\'; escaped+=c; }
        write(steam/"steamapps/libraryfolders.vdf","\"path\"\t\""+escaped+"\"");
        check(locateAt(steam)==root,"Steam library with Unicode and spaces");
        write(root/proxy,"unknown proxy");
        reject(Op::Install,L"differs"); check(read(root/proxy)=="unknown proxy","preserved proxy"); fs::remove(root/proxy);
        write(root/(bin+"dxgi.dll"));
        reject(Op::Install,L"Conflicting loader"); fs::remove(root/(bin+"dxgi.dll"));
        reject(Op::Install,L"Close the game",0,true);
        write(main,"external"); reject(Op::Install,L"File conflict"); fs::remove(main);
        reject(Op::Install,L"simulated",std::size(entries)+1);
        for (auto& e:entries) if (fs::exists(root/e.name)) fail(L"incomplete rollback");
        check(!fs::exists(root/receipt),"rollback after writing receipt");
        run(Op::Install);
        for (auto& e:entries) if (hash(read(root/e.name))!=e.hash) fail(wide(e.name));
        check(fs::file_size(root/(mod+"enabled.txt"))==0,"fresh install and all file hashes");
        auto proxyTime=fs::last_write_time(root/proxy);
        fs::remove(root/dll);
        write(list,"Example : 1"); write(root/settings,"custom settings");
        write(ini,"FacetEstimateScore=155"); write(other,"third party");
        auto teaPack=root/"GCMC/Content/Paks/AbyssalTeaCollection_P.utoc";
        auto teaReceipt=root/(bin+"AbyssalTeaCollection.install.json");
        write(teaPack,"existing"); write(teaReceipt,"manifest");
        auto crusherPack=root/"GCMC/Content/Paks/BetterCrusher_P.utoc";
        auto crusherReceipt=root/(bin+"BetterCrusher.install.json");
        auto crusherMain=root/(loader+"Mods/BetterCrusher/Scripts/main.lua");
        write(crusherPack,"crusher"); write(crusherReceipt,"manifest"); write(crusherMain,"existing");
        run(Op::Install);
        check(fs::exists(root/dll) && fs::last_write_time(root/proxy)==proxyTime && read(list)=="Example : 1"
            && read(root/settings)=="custom settings","restore missing UE4SS DLL only");
        auto loaderTime=fs::last_write_time(root/dll);
        auto receiptFile=root/receipt;
        auto now=read(receiptFile);
        write(receiptFile,"{\"Version\":\"1.0.0\",\"Files\":{\"../other\":\""+hash("a")+"\"}}");
        reject(Op::Remove,L"Invalid manifest");
        write(receiptFile,now);
        auto old=inspect(root).installed;
        old.version="1.0.5";
        for (auto p:{"ui/window.lua","orders/contracts.lua"}) {
            auto key=mod+"Scripts/"+p;
            old.files.erase(key); fs::remove(root/key);
        }
        write(receiptFile,old.json()); write(main,"old script"); write(asset,"old asset");
        reject(Op::Install,L"simulated",old.files.size()+3);
        check(read(main)=="old script" && read(asset)=="old asset" && read(receiptFile)==old.json(),"upgrade rollback");
        run(Op::Install);
        check(read(receiptFile)==now && read(ini)=="FacetEstimateScore=155" && fs::exists(root/(mod+"Scripts/ui/window.lua")),"upgrade older release");
        write(main,"changed");
        reject(Op::Remove,L"modified");
        reject(Op::Repair,L"simulated",6);
        check(read(main)=="changed","repair rollback");
        run(Op::Repair);
        fs::remove(asset);
        run(Op::Repair);
        check(hash(read(main))==findEntry(mod+"Scripts/main.lua")->hash && fs::exists(asset)
            && fs::last_write_time(root/dll)==loaderTime,"repair and reuse official UE4SS");
        reject(Op::Remove,L"simulated",6);
        check(fs::exists(main) && read(receiptFile)==now,"uninstall rollback");
        run(Op::Remove);
        run(Op::Install);
        check(fs::exists(main) && read(ini)=="FacetEstimateScore=155","reinstall preserving configuration");
        run(Op::Remove);
        check(!fs::exists(main) && !fs::exists(asset) && !fs::exists(receiptFile) && fs::exists(root/dll)
            && read(other)=="third party" && read(ini)=="FacetEstimateScore=155","uninstall leaves other mods, settings and UE4SS");
        check(read(teaPack)=="existing" && read(teaReceipt)=="manifest","independent tea mod pack and receipt");
        check(read(crusherPack)=="crusher" && read(crusherReceipt)=="manifest" && read(crusherMain)=="existing",
            "independent crusher mod scripts, pack and receipt");
        bool backedUp=false;
        for (auto& file:fs::recursive_directory_iterator(tmp/"log/backups"))
            if (file.path().filename()=="main.lua" && read(file.path())=="old script") backedUp=true;
        check(backedUp && read(tmp/"log/install.log").find("ROLLBACK")!=string::npos,"backup and log");
        if (workspace.parent_path()==parent) fs::remove_all(workspace);
        return 0;
    } catch (...) {
        std::cerr<<utf8(message())<<"\n"<<utf8(workspace.wstring())<<std::endl; return 1;
    }
}
