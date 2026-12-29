<#
RustWTM must already be installed at C:\Program Files\RustWTM. The script does not
create the folder or check that it exists.

https://rustwtm.com/download/
  
.SYNOPSIS
Installs the latest 64-bit Mesa3D software OpenGL libraries for RustWTM and launches the app.

.DESCRIPTION
Downloads the newest release-msvc build of Mesa3D from the pal1000/mesa-dist-win
GitHub releases and extracts its 64-bit folder. It copies opengl32.dll,
libgallium_wgl.dll and dxil.dll into the RustWTM install directory
(C:\Program Files\RustWTM), so rustwtm.exe can render through Mesa's software
OpenGL instead of the system GPU driver. This helps on machines with no OpenGL
support, such as VMs, RDP sessions and older or basic display drivers.

Steps:
  1. Query the GitHub API for the latest Mesa3D release.
  2. Download the release-msvc .7z asset to a temp working folder.
  3. Locate 7z.exe, or download the standalone 7zr.exe if 7-Zip is missing.
  4. Extract the archive and find the x64 folder.
  5. Copy the required DLLs into the RustWTM folder, overwriting existing copies.
  6. Delete the temp folder and launch rustwtm.exe.

.NOTES
- Run from an elevated (Administrator) PowerShell. Writing to C:\Program Files requires it.
- Requires internet access to api.github.com, github.com (release assets) and
  www.7-zip.org (only if 7-Zip is not already installed).
- RustWTM must already be installed at C:\Program Files\RustWTM. The script does not
  create the folder or check that it exists.
- Existing opengl32.dll, libgallium_wgl.dll and dxil.dll in that folder are overwritten.
  Delete them to revert to the system OpenGL driver.
- Downloads are not checksum- or signature-verified.
- $ErrorActionPreference is "Stop", so any failure aborts the script. The temp folder
  ($env:TEMP\Mesa3D_Setup) is removed at the start and end of a normal run, but is not
  cleaned up if the script aborts partway.
- Forces TLS 1.2 for the downloads.
#>

$ErrorActionPreference = "Stop"
$TargetDir = "C:\Program Files\RustWTM"
$WorkDir   = "$env:TEMP\Mesa3D_Setup"
Remove-Item -Path $WorkDir -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $WorkDir -Force | Out-Null

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Headers = @{ "User-Agent" = "PowerShell-Mesa3D-Installer" }

# Decode exact GitHub API URL cleanly
$ApiUrl = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("aHR0cHM6Ly9hcGkuZ2l0aHViLmNvbS9yZXBvcy9wYWwxMDAwL21lc2EtZGlzdC13aW4vcmVsZWFzZXMvbGF0ZXN0"))

Write-Host "1. Fetching latest Mesa3D release info..." -ForegroundColor Cyan
$Release = Invoke-RestMethod -Uri $ApiUrl -Headers $Headers
$Asset   = $Release.assets | Where-Object { $_.name -match 'release-msvc\.7z$' } | Select-Object -First 1

if (-not $Asset) {
    throw "Could not find release-msvc.7z in the latest release."
}

$ArchivePath = Join-Path $WorkDir $Asset.name
Write-Host "2. Downloading $($Asset.name) ($([math]::Round($Asset.size / 1MB, 1)) MB)..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $ArchivePath -Headers $Headers -UseBasicParsing

# Locate or fetch 7zr.exe
$7zExe = Get-Command "7z.exe" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source
if (-not $7zExe -and (Test-Path "$env:ProgramFiles\7-Zip\7z.exe")) {
    $7zExe = "$env:ProgramFiles\7-Zip\7z.exe"
}
if (-not $7zExe) {
    Write-Host "3. Downloading standalone 7zr.exe extractor..." -ForegroundColor Cyan
    $7zUrl = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String("aHR0cHM6Ly93d3cuNy16aXAub3JnL2EvN3pyLmV4ZQ=="))
    $7zExe = Join-Path $WorkDir "7zr.exe"
    Invoke-WebRequest -Uri $7zUrl -OutFile $7zExe -UseBasicParsing
}

Write-Host "4. Extracting 64-bit Mesa3D OpenGL libraries..." -ForegroundColor Cyan
$ExtractDir = Join-Path $WorkDir "extracted"
& $7zExe x $ArchivePath "-o$ExtractDir" -y | Out-Null

$X64Dir = Get-ChildItem -Path $ExtractDir -Directory -Filter "x64" -Recurse | Select-Object -First 1
if (-not $X64Dir) {
    throw "Could not locate x64 folder inside extracted Mesa3D archive."
}

$RequiredDlls = @("opengl32.dll", "libgallium_wgl.dll", "dxil.dll")
foreach ($Dll in $RequiredDlls) {
    $Src = Join-Path $X64Dir.FullName $Dll
    if (Test-Path $Src) {
        Copy-Item -Path $Src -Destination $TargetDir -Force
        Write-Host "   Copied $Dll -> $TargetDir" -ForegroundColor Gray
    }
}

Write-Host "5. Cleaning up temporary files..." -ForegroundColor Cyan
Remove-Item -Path $WorkDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "6. Launching RustWTM GUI..." -ForegroundColor Green
Start-Process -FilePath "$TargetDir\rustwtm.exe"
