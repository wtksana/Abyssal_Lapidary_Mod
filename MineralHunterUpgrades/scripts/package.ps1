$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot\.."
$version='1.1.0'
$out="$PWD/dist/v$version"
$exe="$out/MineralHunterUpgrades-Setup-v$version.exe"
$source="$out/MineralHunterUpgrades-Source-v$version.zip"
$players="$out/矿物猎人拓展升级-v$version-玩家版.zip"
$info=(Get-Item $exe).VersionInfo
if ($info.FileVersion -ne $version -or $info.ProductVersion -ne $version) {throw '版本不匹配'}
$guide=Get-Content docs/使用说明.md -Raw
$english=Get-Content docs/Guide-English.md -Raw
$files=@(Get-Item README.md,.gitignore,assets/hunter.ico,src/MineralHunterUpgrades/enabled.txt)
$files+=Get-ChildItem -File -Recurse src -Filter '*.lua'
$files+=Get-Item docs/survey.csv
$files+=Get-ChildItem -File scripts/*.ps1,scripts/*.py,tests/*.lua,tests/*.py,docs/*.md,docs/workshop/*.jpg,docs/workshop/*.png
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
$stage=New-Item -ItemType Directory -Path '.work/native/player-package' -Force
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
