using Microsoft.Win32;
using System.Diagnostics;
using System.IO.Compression;
using System.Reflection;
using System.Security.Cryptography;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace AbyssalTeaCollection;

record Manifest(string Version, Dictionary<string,string> Files);
record Status(string Root, bool Shared, Manifest? Installed, string GameBuild);
enum Operation { Install, Repair, KeepAssets, Remove }

static class Deploy
{
    const string Bin = "GCMC/Binaries/Win64/";
    const string Loader = Bin+"ue4ss/";
    const string Mod = Loader+"Mods/AbyssalTeaCollection/";
    const string Pack = "GCMC/Content/Paks/AbyssalTeaCollection_P.";
    const string Receipt = Bin+"AbyssalTeaCollection.install.json";
    const string Proxy = Bin+"dwmapi.dll";
    const string Dll = Loader+"UE4SS.dll";
    const string Build = "27480323";
    public static bool Supported(string id) => id.Length is >=8 and <=10 && id[0]!='0' &&
        id.All(char.IsAsciiDigit) && uint.TryParse(id,out var n) && n>=27480323;
    public static bool Chinese { get; set; } = System.Globalization.CultureInfo.CurrentUICulture.TwoLetterISOLanguageName=="zh";
    public static string Tr(string zh,string en) => Chinese ? zh : en;
    public static string ModName => Tr("更多嗜好品·地渊茗百道","More Indulgences · Abyssal Tea Collection");
    public const string Version = "1.3.4";
    static readonly string Store = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"AbyssalTeaCollection");
    public static string Log => Path.Combine(Store,"install.log");
    static readonly Dictionary<string,byte[]> Payload = ReadZip();
    static bool Own(string p) => p.StartsWith(Mod,StringComparison.Ordinal) || p.StartsWith(Pack,StringComparison.Ordinal);
    static Dictionary<string,byte[]> ReadZip()
    {
        using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("payload.zip")!;
        using var zip = new ZipArchive(stream);
        var entries = new Dictionary<string,byte[]>(StringComparer.OrdinalIgnoreCase);
        foreach(var entry in zip.Entries.Where(e=>e.Name.Length>0))
        {
            using var f=entry.Open();
            using var buf=new MemoryStream();
            f.CopyTo(buf);
            entries.Add(entry.FullName.Replace('\\','/'),buf.ToArray());
        }
        if(!entries.ContainsKey(Mod+"Scripts/main.lua") || !entries.ContainsKey(Pack+"utoc") || !entries.ContainsKey(Dll))
            throw new InvalidDataException(Tr("安装包不完整","The installer is incomplete."));
        return entries;
    }
    static string Hash(byte[] data) => Convert.ToHexString(SHA256.HashData(data));
    static string HashFile(string file) => Hash(File.ReadAllBytes(file));
    public static bool Verify(string expected)
    {
        using var stream=Assembly.GetExecutingAssembly().GetManifestResourceStream("payload.zip")!;
        return Payload.ContainsKey(Mod+"enabled.txt") && Payload.ContainsKey(Loader+"LICENSE") &&
            Payload.ContainsKey(Proxy) && Payload.ContainsKey(Pack+"pak") && Payload.ContainsKey(Pack+"ucas") &&
            Convert.ToHexString(SHA256.HashData(stream)).Equals(expected,StringComparison.OrdinalIgnoreCase);
    }
    static string Checked(string root,string rel)
    {
        var p=Path.GetFullPath(Path.Combine(root,rel));
        if(!p.StartsWith(Path.TrimEndingDirectorySeparator(root)+Path.DirectorySeparatorChar,StringComparison.OrdinalIgnoreCase))
            throw new IOException(Tr("安装路径越界","Path outside the game directory."));
        for(string? t=p;t!=null && !t.Equals(root,StringComparison.OrdinalIgnoreCase);t=Path.GetDirectoryName(t))
            if((File.Exists(t)||Directory.Exists(t)) && File.GetAttributes(t).HasFlag(FileAttributes.ReparsePoint))
                throw new IOException(Tr("请检查链接目录 ","Check the linked directory: ")+t);
        return p;
    }
    public static string Locate()
    {
        var steam=Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam","SteamPath",null) as string;
        if(string.IsNullOrEmpty(steam)) return "";
        var libraries = new List<string>{steam};
        var vdf=Path.Combine(steam,"steamapps","libraryfolders.vdf");
        if(File.Exists(vdf))
            foreach(Match m in Regex.Matches(File.ReadAllText(vdf),@"""path""\s+""([^""]+)"""))
                libraries.Add(m.Groups[1].Value.Replace(@"\\",@"\"));
        foreach(var library in libraries)
        {
            var acf=Path.Combine(library,"steamapps","appmanifest_3797790.acf");
            if(!File.Exists(acf)) continue;
            var folder=Value(acf,"installdir");
            if(folder.Length>0 && Path.GetFileName(folder)==folder)
                return Path.GetFullPath(Path.Combine(library,"steamapps","common",folder));
        }
        return "";
    }
    static string Value(string path,string key) => Regex.Match(File.ReadAllText(path),"\""+key+"\"\\s+\"([^\"]+)\"",RegexOptions.IgnoreCase).Groups[1].Value;
    public static Status Inspect(string dir)
    {
        var root=Path.TrimEndingDirectorySeparator(Path.GetFullPath(dir.Trim().Trim('"')));
        string FileAt(string p)=>Checked(root,p);
        if(!File.Exists(FileAt("GCMC.exe")) || !File.Exists(FileAt(Bin+"GCMC-Win64-Shipping.exe")) ||
           !File.Exists(FileAt("GCMC/Content/Paks/GCMC-Windows.utoc")))
            throw new IOException(Tr("请选择含 GCMC.exe 的地渊珠宝匠根目录","Select the Abyssal Lapidary folder containing GCMC.exe."));
        var acf=Path.GetFullPath(Path.Combine(root,@"..\..\appmanifest_3797790.acf"));
        var build=File.Exists(acf) && Value(acf,"appid")=="3797790" &&
            Path.GetFileName(root).Equals(Value(acf,"installdir"),StringComparison.OrdinalIgnoreCase) ? Value(acf,"buildid") : "";
        Manifest? current=null;
        if(File.Exists(FileAt(Receipt)))
        {
            current=JsonSerializer.Deserialize<Manifest>(File.ReadAllText(FileAt(Receipt))) ?? throw new IOException(Tr("清单损坏","Invalid installation manifest."));
            if(current.Files==null || current.Files.Keys.Any(p=>!Own(p)||!Payload.ContainsKey(p)||p.Contains('\\')))
                throw new IOException(Tr("清单包含未知文件，未执行更改","Unknown files in the manifest. No changes made."));
        }
        return new(root,File.Exists(FileAt(Proxy))||File.Exists(FileAt(Dll))||File.Exists(FileAt(Loader+"UE4SS-settings.ini")),current,build);
    }
    static void LogLine(string msg)
    {
        Directory.CreateDirectory(Store);
        File.AppendAllText(Log,$"{DateTime.Now:s} {msg}{Environment.NewLine}");
    }
    public static bool HasLegacy(string root) => File.Exists(Checked(root,Loader+"Mods/AbyssalInsight/Scripts/main.lua"));
    public static bool CheckLoader(Status s)
    {
        bool complete=true;
        foreach(var p in new[]{Proxy,Dll})
        {
            var path=Checked(s.Root,p);
            if(!File.Exists(path)){complete=false;continue;}
            if(HashFile(path)!=Hash(Payload[p]))
                throw new IOException(Tr("现有加载器与官方 UE4SS 4.0.0 不匹配，已停止以避免覆盖。","Existing loader differs from UE4SS 4.0.0. Installation stopped."));
        }
        foreach(var name in new[]{"xinput1_3.dll","winmm.dll","version.dll","UE4SS.dll","dxgi.dll","dinput8.dll"})
            if(File.Exists(Checked(s.Root,Bin+name))) throw new IOException(Tr("发现其他加载器 ","Conflicting loader: ")+name+Tr("，已停止。",". Stopped."));
        return complete && File.Exists(Checked(s.Root,Loader+"UE4SS-settings.ini"));
    }
    public static void Apply(string dir,Operation op,Action<int>? test=null)
    {
        var state=Inspect(dir);
        using var gate=new Mutex(false,@"Local\AbyssalTeaCollectionInstaller");
        if(!gate.WaitOne(0)) throw new IOException(Tr("安装器已在运行","Setup is already running."));
        try
        {
            if(Process.GetProcessesByName("GCMC-Win64-Shipping").Length+Process.GetProcessesByName("GCMC").Length>0)
                throw new IOException(Tr("请完全退出游戏再操作。","Close the game before continuing."));
            state=Inspect(dir);
            var root=state.Root;
            bool remove=op is Operation.Remove or Operation.KeepAssets;
            if(op!=Operation.Install && state.Installed==null) throw new IOException(Tr("未找到本模组的安装清单。","The mod installation manifest was not found."));
            bool complete=false;
            if(!remove)
            {
                if(!Supported(state.GameBuild)) throw new IOException(Tr("仅支持 Steam Build ","Only Steam Build ")+Build+Tr(" 及以上，请核对 Steam 库与游戏版本。"," or later is supported. Check the library and game version."));
                if(HasLegacy(root))
                    throw new IOException(Tr($"检测到旧版深渊明眸茶。请先备份、清理旧档，并用旧版安装器卸载后再安装「{ModName}」。","Legacy AbyssalInsight detected. Back up and clean old saves, then uninstall it using its original installer."));
                complete=CheckLoader(state);
            }
            var files = new Dictionary<string,byte[]?>();
            var keep = new Dictionary<string,string>();
            foreach(var (key,bytes) in Payload)
            {
                var own=Own(key);
                if(!own && (complete||remove)) continue;
                var path=Checked(root,key);
                if(!own && File.Exists(path)) continue;
                var known=state.Installed?.Files.ContainsKey(key)==true;
                if(remove&&!known) continue;
                if(File.Exists(path)&&!known) throw new IOException(Tr("文件冲突，未覆盖 ","File conflict. Skipped ")+key);
                if(remove && File.Exists(path) && HashFile(path)!=state.Installed!.Files[key])
                    throw new IOException(Tr("文件已被修改，请先备份并修复 ","Back up and repair the modified file first: ")+key);
                if(remove && op==Operation.KeepAssets && key.StartsWith(Pack))
                {
                    if(!File.Exists(path))throw new IOException(Tr("兼容资源不完整，请先修复。","Missing assets. Run Repair first."));
                    keep[key]=state.Installed!.Files[key];
                    continue;
                }
                if(own&&!remove) keep[key]=Hash(bytes);
                files[key]=remove?null:bytes;
            }
            files[Receipt]=keep.Count==0?null:JsonSerializer.SerializeToUtf8Bytes(new Manifest(Version,keep));
            var backup=Path.Combine(Store,"backups",DateTime.Now.ToString("yyyyMMdd-HHmmss-")+Guid.NewGuid().ToString("N")[..6]);
            LogLine($"{op} {root} 备份 {backup}");
            var changed=new Stack<(string path,string? copy)>();
            try
            {
                foreach(var (key,data) in files)
                {
                    var dest=Checked(root,key);
                    string? copy=null;
                    if(File.Exists(dest))
                    {
                        copy=Path.Combine(backup,key);
                        Directory.CreateDirectory(Path.GetDirectoryName(copy)!);
                        File.Copy(dest,copy);
                    }
                    changed.Push((dest,copy));
                    if(data==null) File.Delete(dest);
                    else
                    {
                        Directory.CreateDirectory(Path.GetDirectoryName(dest)!);
                        var temp=dest+"."+Guid.NewGuid().ToString("N")+".tmp";
                        try
                        {
                            File.WriteAllBytes(temp,data);
                            if(HashFile(temp)!=Hash(data)) throw new IOException(Tr("写入校验失败 ","Verification failed for ")+key);
                            File.Move(temp,dest,true);
                        }
                        finally { File.Delete(temp); }
                    }
                    test?.Invoke(changed.Count);
                }
                LogLine("完成 "+op);
            }
            catch(Exception err)
            {
                var errors=new List<string>();
                foreach(var (path,copy) in changed)
                    try { if(copy==null)File.Delete(path); else File.Copy(copy,path,true); }
                    catch(Exception ex){errors.Add(ex.Message);}
                LogLine("回滚 "+err.Message+" "+string.Join(", ",errors));
                if(errors.Count>0) throw new IOException(Tr("回滚未完成，请检查 ","Rollback incomplete. Check ")+backup,err);
                throw;
            }
        }
        finally {gate.ReleaseMutex();}
    }
}
