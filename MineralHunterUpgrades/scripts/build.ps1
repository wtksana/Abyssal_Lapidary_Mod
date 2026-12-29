param([string]$Game='C:\Programs\Steam\steamapps\common\Abyssal Lapidary',[switch]$SkipAssets)
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
Set-Location "$PSScriptRoot\.."
$env:PYTHONPATH="$PWD\..\.work\py"
New-Item -ItemType Directory -Force .work | Out-Null
if (!(Test-Path ../.work\tools\retoc.exe)) { & .\scripts\setup.ps1 }
if (!$SkipAssets) {python scripts/assets.py $Game}
$bin="GCMC/Binaries/Win64"
$ue="$bin/ue4ss"
$mod="$ue/Mods/MineralHunterUpgrades"
$tool=Join-Path $PWD '../.work/tools'
$stage=New-Item -ItemType Directory -Force .work/native
Set-Content "$stage/mods.txt" '; Mods enabled per folder' -Encoding ascii
$files=[ordered]@{
    "$bin/dwmapi.dll"="$tool/dwmapi.dll"
    "$ue/LICENSE"="$tool/ue4ss/LICENSE"
    "$ue/UE4SS.dll"="$tool/ue4ss/UE4SS.dll"
    "$ue/UE4SS-settings.ini"="$tool/ue4ss/UE4SS-settings.ini"
    "$ue/Mods/mods.txt"="$stage/mods.txt"
    "$mod/enabled.txt"="$PWD/src/MineralHunterUpgrades/enabled.txt"
}
foreach ($script in Get-ChildItem src/MineralHunterUpgrades/Scripts -Filter *.lua -File -Recurse) {
    $name=[IO.Path]::GetRelativePath("$PWD/src/MineralHunterUpgrades",$script.FullName).Replace('\','/')
    $files["$mod/$name"]=$script.FullName
}
foreach($ext in 'pak','utoc','ucas'){
    $pack="GCMC/Content/Paks/MineralHunterUpgrades_P.$ext"
    $files[$pack]="$PWD/.work/payload/$pack"
}
$zip=Join-Path $stage 'payload.zip'
$stream=[IO.File]::Create($zip)
try {
    $archive=[IO.Compression.ZipArchive]::new($stream,'Create')
    foreach($name in $files.Keys) {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$files[$name],$name) | Out-Null
    }
} finally { if($archive){$archive.Dispose()};$stream.Dispose() }
