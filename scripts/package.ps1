$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot\.."
$source="$PWD/dist/AbyssalTeaCollection-Source-v1.1.5.zip"
$exe="$PWD/dist/AbyssalTeaCollection-Setup-v1.1.5.exe"
$files=@(Get-Item README.md,.gitignore,assets/tea.ico,assets/tea.png,assets/purification.png,assets/polish.png,src/AbyssalTeaCollection/enabled.txt)
$files+=Get-ChildItem -File -Recurse src -Filter '*.lua'
$files+=Get-ChildItem -File scripts/*.ps1,scripts/*.py,installer/*.cs,installer/*.csproj,tests/*.cs,tests/*.csproj,tests/*.lua,tests/*.py,docs/*.md
$stream=[IO.File]::Create($source)
try {
    $zip=[IO.Compression.ZipArchive]::new($stream,'Create')
    foreach($file in $files){
        $path=[IO.Path]::GetRelativePath($PWD.Path,$file.FullName).Replace('\','/')
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$file.FullName,$path) | Out-Null
    }
} finally { if ($zip) {$zip.Dispose()};$stream.Dispose() }
Get-FileHash -LiteralPath $exe,$source | ForEach-Object { $_.Hash.ToLowerInvariant()+'  '+[IO.Path]::GetFileName($_.Path) } |
    Set-Content 'dist/SHA256SUMS.txt' -Encoding ascii
Get-Content 'dist/SHA256SUMS.txt'
