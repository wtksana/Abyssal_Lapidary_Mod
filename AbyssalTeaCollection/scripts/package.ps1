param([switch]$Native)
$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot\.."
$project=([xml](Get-Content installer/AbyssalTeaCollection.csproj -Raw)).Project.PropertyGroup
$version=if ($Native){'1.4.0'}else{$project.Version}
$out=if ($Native){"$PWD/dist/v$version"}else{"$PWD/dist"}
$source="$out/AbyssalTeaCollection-Source-v$version.zip"
$exe="$out/AbyssalTeaCollection-Setup-v$version.exe"
$players="$out/$($project.Product)-v$version-玩家版.zip"
$originalExe="$($project.AssemblyName).exe"
$guide=Get-Content docs/使用说明.md -Raw
if (!$guide.StartsWith("# $($project.Product) v$($project.Version) ") -or !$guide.Contains($originalExe)){
    throw '请先更新使用说明中的模组名称、版本号和安装程序名'
}
$english=Get-Content docs/Guide-English.md -Raw
if (!$english.Contains("v$($project.Version)") -or !$english.Contains($originalExe)){
    throw '请同步更新英文说明'
}
if ($Native) {
    $info=(Get-Item -LiteralPath $exe).VersionInfo
    if ($info.FileVersion -ne $version -or $info.ProductVersion -ne $project.Version) {throw '安装器或模组版本不一致'}
    $guide=$guide.Replace($originalExe,[IO.Path]::GetFileName($exe)).Replace('- Windows x64',"- Windows 10 / 11 x64`n`n原生安装器 v$version 包含模组 v$($project.Version)。请运行此版本更新已有安装。")
    $english=$english.Replace($originalExe,[IO.Path]::GetFileName($exe)).Replace('Windows x64 and','Windows 10 / 11 x64 and').Replace('The offline installer includes .NET and UE4SS',"Native setup v$version ships mod v$($project.Version). Run this setup to update an existing installation. The offline installer includes UE4SS")
    if ($english.Contains('includes .NET')) {throw '请检查英文安装说明'}
}
$files=@(Get-Item README.md,.gitignore,assets/tea.ico,assets/tea.png,assets/purification.png,assets/polish.png,assets/catalysis.png,src/AbyssalTeaCollection/enabled.txt)
$files+=Get-ChildItem -File -Recurse src -Filter '*.lua'
$files+=Get-ChildItem -File scripts/*.ps1,scripts/*.py,installer/*.cs,installer/*.csproj,tests/*.cs,tests/*.csproj,tests/*.lua,tests/*.py,docs/*.md
$files+=Get-ChildItem -File installer/native/*.cpp,installer/native/*.hpp,installer/native/*.rc,installer/native/*.manifest,tests/native_install.cpp
$stream=[IO.File]::Create($source)
try {
    $zip=[IO.Compression.ZipArchive]::new($stream,'Create')
    foreach($file in $files){
        $path=[IO.Path]::GetRelativePath($PWD.Path,$file.FullName).Replace('\','/')
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$file.FullName,$path) | Out-Null
    }
} finally { if ($zip) {$zip.Dispose()};$stream.Dispose() }
$plain=$guide -replace '(?m)^### (.+?)\r?$','◆ $1' -replace '(?m)^## (.+?)\r?$','【$1】' -replace '^# ','' -replace '\*\*','' -replace '\r?\n',"`r`n"
$stage=New-Item -ItemType Directory -Path $(if ($Native){'.work/native/player-package'}else{'.work/player-package'}) -Force
Set-Content "$stage/使用说明.txt" $plain -Encoding utf8NoBOM -NoNewline
$englishPlain=$english -replace '(?m)^## (.+?)\r?$','[$1]' -replace '^# ','' -replace '\r?\n',"`r`n"
Set-Content "$stage/Guide-English.txt" $englishPlain -Encoding utf8NoBOM -NoNewline
Set-Content "$stage/SHA256SUMS.txt" ((Get-FileHash -LiteralPath $exe).Hash.ToLowerInvariant()+'  '+[IO.Path]::GetFileName($exe)) -Encoding ascii
$stream=[IO.File]::Create($players)
try {
    $zip=[IO.Compression.ZipArchive]::new($stream,'Create',$false,[Text.Encoding]::UTF8)
    foreach($file in @("$stage/使用说明.txt","$stage/Guide-English.txt",$exe,"$stage/SHA256SUMS.txt")){
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$file,[IO.Path]::GetFileName($file)) | Out-Null
    }
} finally { $zip.Dispose();$stream.Dispose() }
Get-FileHash -LiteralPath $exe,$source,$players | ForEach-Object { $_.Hash.ToLowerInvariant()+'  '+[IO.Path]::GetFileName($_.Path) } |
    Set-Content "$out/SHA256SUMS.txt" -Encoding utf8NoBOM
Get-Content "$out/SHA256SUMS.txt"
