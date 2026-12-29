using AbyssalTeaCollection;

var workspace=Path.GetFullPath(".work/验证 安装-"+Guid.NewGuid().ToString("N"));
var root=Path.Combine(workspace,"steamapps/common/Abyssal Lapidary");
var bin=Path.Combine(root,"GCMC/Binaries/Win64");
var mod=Path.Combine(bin,"ue4ss/Mods/AbyssalTeaCollection");
var pack=Path.Combine(root,"GCMC/Content/Paks/AbyssalTeaCollection_P.utoc");
var ini=Path.Combine(mod,"tea.local.ini");
var main=Path.Combine(mod,"Scripts/main.lua");
var loader=Path.Combine(bin,"ue4ss/UE4SS.dll");
var proxy=Path.Combine(bin,"dwmapi.dll");
var acf=Path.Combine(workspace,"steamapps/appmanifest_3797790.acf");
void Check(bool condition,string caption)
{
    if (!condition) throw new Exception(caption);
    Console.WriteLine("OK "+caption);
}
void Reject(Action action,string reason)
{
    try {action();} catch(IOException ex){Check(ex.Message.Contains(reason),reason+" "+ex.Message);return;}
    throw new Exception("accepted "+reason);
}
void Write(string filename,string data=""){Directory.CreateDirectory(Path.GetDirectoryName(filename)!);File.WriteAllText(filename,data);}
try
{
    Write(Path.Combine(root,"GCMC.exe"));
    Write(Path.Combine(bin,"GCMC-Win64-Shipping.exe"));
    Write(Path.Combine(root,"GCMC/Content/Paks/GCMC-Windows.utoc"));
    void Version(string build)=>Write(acf,"\"appid\" \"3797790\" \"installdir\" \"Abyssal Lapidary\" \"buildid\" \""+build+"\"");
    Deploy.Chinese=false;
    Version("0");
    Reject(()=>Deploy.Apply(root,Operation.Install),"Only Steam Build 27480323");
    Check(Deploy.ModName.StartsWith("More Indulgences"),"英文安装器名称");
    Deploy.Chinese=true;
    Reject(()=>Deploy.Apply(root,Operation.Install),"仅支持");
    Check(!Deploy.Supported("27480322") && !Deploy.Supported("30000000x")
        && Deploy.Supported("27480323") && Deploy.Supported("27716229"),"最低版本与清单检查");
    Version("30000000");
    var legacy=Path.Combine(bin,"ue4ss/Mods/AbyssalInsight/Scripts/main.lua");
    Write(legacy,"test");
    Reject(()=>Deploy.Apply(root,Operation.Install),"旧版深渊明眸茶");
    Check(File.ReadAllText(legacy)=="test" && !File.Exists(main),"旧版不覆盖");
    File.Delete(legacy);
    Write(proxy,"other loader");
    Reject(()=>Deploy.Apply(root,Operation.Install),"不匹配");
    Check(File.ReadAllText(proxy)=="other loader","未知代理未覆盖");
    File.Delete(proxy);
    Reject(()=>Deploy.Apply(root,Operation.Install,i=>{if(i==5)throw new IOException("模拟中断");}),"模拟中断");
    Check(!File.Exists(loader)&&!File.Exists(main)&&!File.Exists(proxy),"回滚首次安装");
    Deploy.Apply(root,Operation.Install);
    Check(File.Exists(main)&&File.Exists(pack)&&File.Exists(loader)&&File.Exists(Path.Combine(mod,"enabled.txt")),"离线安装");
    var ts=File.GetLastWriteTimeUtc(proxy);
    File.Delete(loader);
    var list=Path.Combine(bin,"ue4ss/Mods/mods.txt");
    Write(list,"Example : 1");
    Deploy.Apply(root,Operation.Install);
    Check(File.Exists(loader)&&File.GetLastWriteTimeUtc(proxy)==ts&&File.ReadAllText(list)=="Example : 1","补齐官方加载器，保留代理与既有列表");
    var other=Path.Combine(bin,"ue4ss/Mods/BaseMod/Scripts/main.lua");
    Write(other,"third party");
    Write(ini,"FacetEstimateScore=155\nState=on\n");
    var actual=File.ReadAllText(main);
    var receipt=Path.Combine(bin,"AbyssalTeaCollection.install.json");
    var old=Deploy.Inspect(root).Installed! with { Version="1.0.0" };
    var added=old.Files.Keys.Where(k=>k.EndsWith("/polish.lua")).ToList();
    Check(added.Count==2,"包含修复逻辑与界面");
    foreach(var path in added)
    {
        old.Files.Remove(path);
        File.Delete(Path.Combine(root,path));
    }
    Write(receipt,System.Text.Json.JsonSerializer.Serialize(old));
    Write(main,"old script");
    Write(pack,"old resource");
    Deploy.Apply(root,Operation.Install);
    Check(Deploy.Inspect(root).Installed?.Version==Deploy.Version && File.ReadAllText(main)==actual &&
        added.All(p=>File.Exists(Path.Combine(root,p))) &&
        new FileInfo(pack).Length>12 && File.ReadAllText(ini).Contains("155"),"模拟 1.0.0 清单升级并保留评分");
    Write(main,"original");
    Reject(()=>Deploy.Apply(root,Operation.Repair,i=>{if(i==12)throw new IOException("中断更新");}),"中断更新");
    Check(File.ReadAllText(main)=="original","回滚已安装版本");
    var original=File.GetLastWriteTimeUtc(loader);
    Deploy.Apply(root,Operation.Repair);
    Check(File.ReadAllText(main)==actual,"修复脚本");
    File.Delete(pack);
    Deploy.Apply(root,Operation.Install);
    Check(File.Exists(pack)&&File.GetLastWriteTimeUtc(loader)==original,"修复资源并复用 UE4SS");
    Deploy.Apply(root,Operation.KeepAssets);
    Check(File.Exists(pack)&&!File.Exists(main),"兼容卸载");
    Deploy.Apply(root,Operation.Install);
    Check(File.Exists(main)&&File.ReadAllText(ini).Contains("155"),"重装保留配置");
    Deploy.Apply(root,Operation.Remove);
    Check(!File.Exists(pack)&&!File.Exists(main)&&File.Exists(loader)&&File.ReadAllText(other)=="third party","完整卸载保留共享组件");
    Check(!File.Exists(Path.Combine(bin,"AbyssalTeaCollection.install.json")),"清单移除");
    var real=Deploy.Locate();
    if(real!="")
    {
        var status=Deploy.Inspect(real);
        Console.WriteLine("Steam 只读检测 "+status);
        try { Console.WriteLine(Deploy.CheckLoader(status)?"已安装官方 UE4SS":"可补齐 UE4SS"); }
        catch(IOException ex){Console.WriteLine(ex.Message);}
    }
}
finally
{
    if(Path.GetDirectoryName(workspace)==Path.GetFullPath(".work") && Directory.Exists(workspace))
        Directory.Delete(workspace,true);
}
