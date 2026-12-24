using System.Drawing;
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
    readonly CheckBox keep=new KeepOption{Bounds=new(28,274,554,32),Text="卸载时保留物品资源包，兼容未清理的历史存档",Checked=true};
    readonly Button install,repair,remove;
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
        Text=Deploy.ModName+" · 安装程序";
        Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        Font=new Font("Microsoft YaHei UI",10);
        AutoScaleMode=AutoScaleMode.Dpi;
        AutoScaleDimensions=new SizeF(96,96);
        ClientSize=new(610,396);
        StartPosition=FormStartPosition.CenterScreen;
        FormBorderStyle=FormBorderStyle.FixedDialog;
        MaximizeBox=false;
        BackColor=Color.FromArgb(247,250,249); ForeColor=Ink;
        Controls.AddRange([new Label{Bounds=new(22,14,560,43),Text=Deploy.ModName,ForeColor=Accent,Font=new Font(Font.FontFamily,21,FontStyle.Bold)},
            new Label{Bounds=new(25,60,556,26),ForeColor=Muted,Text="地渊珠宝匠    /    AbyssalTeaCollection  v"+Deploy.Version+"    ·    Windows x64"},
            new Label{Bounds=new(25,96,556,24),Text="Steam 游戏目录"},path,info,keep]);
        var browse=ButtonAt("浏览",504,120,78,()=>{
            using var dialog=new FolderBrowserDialog{InitialDirectory=path.Text};
            if(dialog.ShowDialog(this)==DialogResult.OK)path.Text=dialog.SelectedPath;
        },height:34);
        install=ButtonAt("安装模组",28,326,252,()=>Run(Operation.Install),true);
        repair=ButtonAt("修复",292,326,139,()=>Run(Operation.Repair));
        remove=ButtonAt("卸载",443,326,139,()=>Run(keep.Checked?Operation.KeepAssets:Operation.Remove));
        path.TextChanged+=(_,_)=>UpdateStatus();
        try {path.Text=Deploy.Locate();} catch {path.Text="";}
        UpdateStatus();
        ActiveControl=browse;
        ResumeLayout(true);
    }
    void UpdateStatus()
    {
        install.Enabled=repair.Enabled=remove.Enabled=keep.Enabled=false;
        try
        {
            var s=Deploy.Inspect(path.Text);
            var installed=s.Installed!=null;
            var status=installed?(s.Installed!.Files.Count==3?"仅保留物品资源":"已安装 v"+s.Installed.Version):"未安装";
            string loader;
            bool compatible=true;
            try { loader=Deploy.CheckLoader(s)?"已安装 4.0.0":s.Shared?"将补齐官方 4.0.0 缺失文件":"将安装官方 4.0.0"; }
            catch(IOException ex){compatible=false;loader=ex.Message;}
            if(Deploy.HasLegacy(s.Root))
            {
                status="请备份并清理旧档，用旧版安装器卸载深渊明眸茶";
                compatible=false;
            }
            info.Text=$"游戏版本      {(s.GameBuild=="27480323"?"1.0.7  ·  Build 27480323":"不支持或未找到对应 Steam 清单")}\n"+
                $"UE4SS          {loader}\n模组状态      {status}\n操作前请退出游戏，首次使用请备份存档。";
            install.Text=installed?"更新 / 重新安装":"安装模组";
            install.Enabled=compatible && s.GameBuild=="27480323";
            repair.Enabled=installed&&install.Enabled;
            remove.Enabled=keep.Enabled=installed;
        }
        catch {install.Text="安装模组";info.Text="未识别游戏。请选择 Steam 库中包含 GCMC.exe 的游戏根目录。";}
    }
    void Run(Operation action)
    {
        var message=action switch {
            Operation.KeepAssets=>"移除功能脚本，保留物品资源、用户配置和共享加载器。历史存档兼容性仍待实机验证，请先备份。",
            Operation.Remove=>"仅在所有相关存档已清理并备份后完整卸载。未清理的存档可能丢失物品引用。确认删除本模组脚本及物品资源？",
            _=>$"请确认已退出游戏并备份存档。将安装「{Deploy.ModName}」，缺少 UE4SS 时一并安装官方 4.0.0。"
        };
        if(MessageBox.Show(this,message,Text,MessageBoxButtons.OKCancel,MessageBoxIcon.Warning,MessageBoxDefaultButton.Button2)!=DialogResult.OK)return;
        try
        {
            Deploy.Apply(path.Text,action);
            MessageBox.Show(this,(action is Operation.Install or Operation.Repair?$"完成。请从 Steam 启动游戏，打开设置中的「{Deploy.ModName}」。":"卸载完成。用户设置与共享加载器已保留。")+"\n日志位于 "+Deploy.Log,Text);
        }
        catch(Exception ex){MessageBox.Show(this,ex.Message,Text,MessageBoxButtons.OK,MessageBoxIcon.Error);}
        UpdateStatus();
    }
}
