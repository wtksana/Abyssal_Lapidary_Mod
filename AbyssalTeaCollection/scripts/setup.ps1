$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
Set-Location "$PSScriptRoot\.."
New-Item -ItemType Directory -Force .work,dist,../.work | Out-Null
function Get-BuildTool($url,$sha) {
    $out=Join-Path '../.work' ($url.Split('/')[-1])
    if (!(Test-Path $out)) { Invoke-WebRequest $url -OutFile $out }
    if ((Get-FileHash $out).Hash -ne $sha) { throw "校验失败 $out" }
    Expand-Archive $out ../.work\tools -Force
}
Get-BuildTool 'https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v4.0.0/UE4SS_v4.0.0.zip' '251ad0d1381a241750e036f5918cbf2b5d7ec58ebc608cb2dd09d459d0c81e45'
Get-BuildTool 'https://github.com/trumank/retoc/releases/download/v0.1.5/retoc_cli-x86_64-pc-windows-msvc.zip' 'cc036b06ad3bdcf7003690b00d82719980c374e48a95bf0654f9959148d263aa'
python -m pip install --target ../.work\py --upgrade lupa==2.9 Pillow==12.3.0
if ($LASTEXITCODE) { throw 'Python dependencies' }
