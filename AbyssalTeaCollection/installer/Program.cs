using System.Drawing;
using static AbyssalTeaCollection.Deploy;
using System.Windows.Forms.VisualStyles;

namespace AbyssalTeaCollection;

static class Program
{
    [STAThread]
    static int Main(string[] args)
    {
        if(args is ["--verify",var expected]) return Deploy.Verify(expected)?0:1;
        if(args.Length!=0) return 2;
        ApplicationConfiguration.Initialize();
        Application.Run(new Setup());
        return 0;
    }
}

sealed class Setup:Form
{
    static readonly Color Ink=Color.FromArgb(17,32,33);
    static readonly Color Accent=Color.FromArgb(13,91,78);
    static readonly Color Muted=Color.FromArgb(73,91,93);
    static readonly Color Inactive=Color.FromArgb(222,230,228);
    // WinForms 会覆盖禁用控件的文字色。仅在禁用时自行绘制，保留原生交互和焦点。
    sealed class ActionButton:Button
    {
        protected override void OnPaint(PaintEventArgs e)
        {
            if(Enabled){base.OnPaint(e);return;}
            e.Graphics.Clear(Inactive);
            TextRenderer.DrawText(e.Graphics,Text,Font,ClientRectangle,Muted,
                TextFormatFlags.HorizontalCenter|TextFormatFlags.VerticalCenter|TextFormatFlags.SingleLine);
        }
    }
    sealed class KeepOption:CheckBox
    {
        protected override void OnPaint(PaintEventArgs e)
        {
            if(Enabled){base.OnPaint(e);return;}
            // 禁用时跳过了原生背景绘制，先用窗体底色填满整个缓冲区。
            e.Graphics.Clear(BackColor);
            var state=Checked?CheckBoxState.CheckedDisabled:CheckBoxState.UncheckedDisabled;
            var size=CheckBoxRenderer.GetGlyphSize(e.Graphics,state);
            int top=(Height-size.Height)/2;
            using var fill=new SolidBrush(Muted);
            e.Graphics.FillRectangle(fill,0,top,size.Width,size.Height);
            if(Checked)
            {
                using var pen=new Pen(Color.White,LogicalToDeviceUnits(2));
                e.Graphics.SmoothingMode=System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
                e.Graphics.DrawLines(pen,new Point[]{
                    new(size.Width/5,top+size.Height/2),
                    new(size.Width*2/5,top+size.Height*7/10),
                    new(size.Width*4/5,top+size.Height*3/10)});
            }
            var left=size.Width+LogicalToDeviceUnits(2);
            TextRenderer.DrawText(e.Graphics,Text,Font,new Rectangle(left,0,Width-left,Height),Muted,
                TextFormatFlags.VerticalCenter|TextFormatFlags.SingleLine);
        }
    }
    readonly TextBox path=new(){Bounds=new(28,125,464,32),ForeColor=Ink,BackColor=Color.White};
    readonly Label info=new(){Bounds=new(25,167,556,98)};
    readonly CheckBox keep=new KeepOption{Bounds=new(28,274,554,32),Checked=true};
    readonly Button install,repair,remove,browse,language;
    readonly Font headingZh=new("Microsoft YaHei UI",21,FontStyle.Bold);
    readonly Font headingEn=new("Microsoft YaHei UI",16,FontStyle.Bold);
    protected override void Dispose(bool disposing)
    {
        if(disposing){headingZh.Dispose();headingEn.Dispose();}
        base.Dispose(disposing);
    }
    readonly Label title=new(){Bounds=new(22,14,560,43),ForeColor=Accent};
    readonly Label subtitle=new(){Bounds=new(25,60,454,26),ForeColor=Muted};
    readonly Label folder=new(){Bounds=new(25,96,556,24)};
    Button ButtonAt(string caption,int x,int y,int width,Action click,bool primary=false,int height=42)
    {
        var button=new ActionButton{Bounds=new(x,y,width,height),Text=caption,FlatStyle=FlatStyle.Flat,
            ForeColor=primary?Color.White:Accent,BackColor=primary?Accent:Color.White};
        button.FlatAppearance.BorderSize=primary?0:1;
        button.FlatAppearance.BorderColor=Color.FromArgb(85,127,119);
        button.FlatAppearance.MouseOverBackColor=primary?Color.FromArgb(18,110,94):Color.FromArgb(228,244,238);
        button.FlatAppearance.MouseDownBackColor=primary?Color.FromArgb(8,68,58):Color.FromArgb(205,231,224);
        button.Click+=(_,_)=>click();
        Controls.Add(button);
        return button;
    }
    public Setup()
    {
        SuspendLayout();
        Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        Font=new Font("Microsoft YaHei UI",10);
        AutoScaleMode=AutoScaleMode.Dpi;
        AutoScaleDimensions=new SizeF(96,96);
        ClientSize=new(610,396);
        StartPosition=FormStartPosition.CenterScreen;
        FormBorderStyle=FormBorderStyle.FixedDialog;
        MaximizeBox=false;
        BackColor=Color.FromArgb(247,250,249); ForeColor=Ink;
        Controls.AddRange([title,subtitle,folder,path,info,keep]);
        language=ButtonAt("",480,57,102,()=>{
            Chinese=!Chinese;
            ApplyLanguage();
        },height:32);
        browse=ButtonAt("",504,120,78,()=>{
            using var dialog=new FolderBrowserDialog{InitialDirectory=path.Text};
            if(dialog.ShowDialog(this)==DialogResult.OK)path.Text=dialog.SelectedPath;
        },height:34);
        install=ButtonAt("",28,326,252,()=>Run(Operation.Install),true);
        repair=ButtonAt("",292,326,139,()=>Run(Operation.Repair));
        remove=ButtonAt("",443,326,139,()=>Run(keep.Checked?Operation.KeepAssets:Operation.Remove));
        ApplyLanguage();
        path.TextChanged+=(_,_)=>UpdateStatus();
        try {path.Text=Deploy.Locate();} catch {path.Text="";}
        UpdateStatus();
        ActiveControl=browse;
        ResumeLayout(true);
    }
    void ApplyLanguage()
    {
        Text=ModName+Tr(" · 安装程序"," · Setup");
        title.Text=ModName;
        title.Font=Chinese?headingZh:headingEn;
        subtitle.Text=Tr("地渊珠宝匠","Abyssal Lapidary")+"    /    v"+Deploy.Version+"    ·    Windows x64";
        language.Text=Tr("English","简体中文");
        folder.Text=Tr("Steam 游戏目录","Steam game folder");
        keep.Text=Tr("卸载时保留物品资源包，兼容未清理的历史存档","Keep item assets for older saves when uninstalling");
        browse.Text=Tr("浏览","Browse");
        repair.Text=Tr("修复","Repair");
        remove.Text=Tr("卸载","Uninstall");
        UpdateStatus();
    }
    void UpdateStatus()
    {
        install.Enabled=repair.Enabled=remove.Enabled=keep.Enabled=false;
        try
        {
            var s=Deploy.Inspect(path.Text);
            var installed=s.Installed!=null;
            var status=installed?(s.Installed!.Files.Count==3?Tr("仅保留物品资源","Item assets only"):Tr("已安装 v","Installed v")+s.Installed.Version):Tr("未安装","Not installed");
            string loader;
            bool compatible=true;
            try { loader=Deploy.CheckLoader(s)?Tr("已安装 4.0.0","4.0.0 installed"):s.Shared?Tr("将补齐官方 4.0.0 缺失文件","Will restore missing 4.0.0 files"):Tr("将安装官方 4.0.0","Will install official 4.0.0"); }
            catch(IOException ex){compatible=false;loader=ex.Message;}
            if(Deploy.HasLegacy(s.Root))
            {
                status=Tr("请备份并清理旧档，用旧版安装器卸载深渊明眸茶","Back up and clean old saves, then uninstall AbyssalInsight.");
                compatible=false;
            }
            var build=s.GameBuild=="27480323"?"1.0.7  ·  Build 27480323":s.GameBuild=="27716229"?"1.0.8  ·  Build 27716229":Deploy.Supported(s.GameBuild)?"Build "+s.GameBuild+Tr(" · 未验证，请备份存档"," · Untested, back up saves"):Tr("不支持或未找到对应 Steam 清单","Unsupported build or missing Steam manifest");
            info.Text=Tr("游戏版本      ","Game          ")+build+"\nUE4SS          "+loader+"\n"+
                Tr("模组状态      ","Mod            ")+status+"\n"+
                Tr("操作前请退出游戏，首次使用请备份存档。","Close the game and back up your saves before continuing.");
            install.Text=installed?Tr("更新 / 重新安装","Update / Reinstall"):Tr("安装模组","Install mod");
            install.Enabled=compatible && Deploy.Supported(s.GameBuild);
            repair.Enabled=installed&&install.Enabled;
            remove.Enabled=keep.Enabled=installed;
        }
        catch {install.Text=Tr("安装模组","Install mod");info.Text=Tr("未识别游戏。请选择 Steam 库中包含 GCMC.exe 的游戏根目录。","Select the Steam game folder containing GCMC.exe.");}
    }
    void Run(Operation action)
    {
        var message=action switch {
            Operation.KeepAssets=>Tr("移除功能脚本，保留物品资源、用户配置和共享加载器。历史存档兼容性仍待实机验证，请先备份。","Remove scripts and keep item assets, settings and UE4SS? Back up your saves first. Compatibility with older saves is unverified."),
            Operation.Remove=>Tr("仅在所有相关存档已清理并备份后完整卸载。未清理的存档可能丢失物品引用。确认删除本模组脚本及物品资源？","Only proceed after backing up and cleaning all affected saves. Other saves may lose item references. Remove scripts and item assets?"),
            _=>Tr($"请确认已退出游戏并备份存档。将安装「{ModName}」，缺少 UE4SS 时一并安装官方 4.0.0。",$"Close the game and back up your saves. Install {ModName} and add UE4SS 4.0.0 if missing?")
        };
        if(MessageBox.Show(this,message,Text,MessageBoxButtons.OKCancel,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)!=DialogResult.OK)return;
        try
        {
            Deploy.Apply(path.Text,action);
            MessageBox.Show(this,(action is Operation.Install or Operation.Repair?Tr($"完成。请从 Steam 启动游戏，打开设置中的「{ModName}」。","Done. Start the game from Steam and open Settings → More Indulgences."):Tr("卸载完成。用户设置与共享加载器已保留。","Uninstalled. Settings and UE4SS were kept."))+Tr("\n日志位于 ","\nLog: ")+Deploy.Log,Text);
        }
        catch(Exception ex){MessageBox.Show(this,ex.Message,Text,MessageBoxButtons.OK,MessageBoxIcon.Error);}
        UpdateStatus();
    }
}
