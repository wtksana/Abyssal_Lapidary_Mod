$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
Set-Location "$PSScriptRoot\.."
$env:PYTHONPATH="$PWD\..\.work\py"
python tests/test.py
dotnet run --project tests/InstallTests.csproj -p:NuGetAudit=false
$hash=(Get-FileHash .work/payload.zip).Hash
$exe=Resolve-Path 'dist/AbyssalTeaCollection-Setup-v1.4.0.exe'
$verify=Start-Process -FilePath $exe.Path -ArgumentList '--verify',$hash -WindowStyle Hidden -PassThru -Wait
if ($verify.ExitCode -ne 0) {throw '发布文件内嵌资源校验失败'}
Write-Output 'OK EXE 内嵌压缩包与本次构建一致'
