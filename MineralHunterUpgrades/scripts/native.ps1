param(
    [string]$Game='C:\Programs\Steam\steamapps\common\Abyssal Lapidary',
    [string]$Bin="$PSScriptRoot\..\..\.work\native\llvm-mingw-20261215-ucrt-x86_64\bin",
    [switch]$SkipAssets
)
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
Set-Location "$PSScriptRoot\.."
$cc=Join-Path $Bin 'x86_64-w64-mingw32-clang++.exe'
$rc=Join-Path $Bin 'x86_64-w64-mingw32-windres.exe'
if (!(Test-Path $cc) -or !(Test-Path $rc)) {throw '请用 -Bin 指定完整的 LLVM-MinGW x64 UCRT 工具链 bin 目录。'}
& ./scripts/build.ps1 -Game $Game -SkipAssets:$SkipAssets
$stage='.work/native'
python tests/test.py "$stage/payload.zip"
python scripts/native_payload.py
& $rc -I. installer/native/setup.rc "$stage/setup.o"
$flags=@('-std=c++20','-O2','-Wall','-Wextra','-Werror','-static','-s','-municode','-DUNICODE','-D_UNICODE',
    '-D_WIN32_WINNT=0x0A00',"-I$stage",'-Iinstaller/native','-Wl,--no-insert-timestamp')
$libs=@("$stage/setup.o",'-lbcrypt','-lgdi32','-luser32','-ladvapi32','-lshell32','-lole32','-luuid')
& $cc @flags tests/native_install.cpp @libs -o "$stage/test_install.exe"
& "$stage/test_install.exe"
$name='MineralHunterUpgrades-Setup-v1.1.0.exe'
& $cc @flags -mwindows installer/native/setup.cpp @libs -o "$stage/$name"
$hash=(Get-FileHash "$stage/payload.lzms").Hash
$check=Start-Process -FilePath "$stage/$name" -ArgumentList '--verify',$hash -WindowStyle Hidden -PassThru -Wait
if ($check.ExitCode -ne 0) {throw '安装器资源校验失败'}
$imports=& "$Bin/llvm-objdump.exe" -p "$stage/$name" | Select-String 'DLL Name:' | ForEach-Object {($_.Line -split 'DLL Name: ')[1].Trim()}
$unknown=$imports | Where-Object {$_ -notmatch '^(api-ms-win-crt-[\w-]+|bcrypt|gdi32|user32|advapi32|shell32|ole32|kernel32)\.dll$'}
if (!$imports -or $unknown) {throw "请核对系统以外的 DLL 依赖 $unknown"}
if ((Get-Item "$stage/$name").Length -ge 10000000) {throw "Installer exceeds 10 MB"}
$out=New-Item -ItemType Directory -Force dist/v1.1.0
Copy-Item -LiteralPath "$stage/$name" -Destination $out
& ./scripts/package.ps1
Get-ChildItem $out -File | Select-Object Name,Length
