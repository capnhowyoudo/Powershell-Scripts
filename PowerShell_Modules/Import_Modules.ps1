<#
.SYNOPSIS
    Installs the modules (at the exact versions) listed in a JSON file created by Export-Modules.ps1.

.EXAMPLE
    .\Import_Modules.ps1
    .\Import_Modules.ps1 -InputPath "D:\backup\modules.json" -Scope AllUsers   # run as admin
#>
param(
    [string]$InputPath = (Join-Path $(if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }) "InstalledModules.json"),
    [ValidateSet('CurrentUser', 'AllUsers')]
    [string]$Scope = 'CurrentUser'
)

if (-not (Test-Path $InputPath)) {
    Write-Error "File not found: $InputPath"
    return
}

# Trust the gallery so installs don't prompt for each module
try { Set-PSRepository -Name PSGallery -InstallationPolicy Trusted -ErrorAction Stop } catch {}

$modules = Get-Content $InputPath -Raw | ConvertFrom-Json

foreach ($m in $modules) {
    # Skip if this exact version is already installed
    if (Get-InstalledModule -Name $m.Name -RequiredVersion $m.Version -ErrorAction SilentlyContinue) {
        Write-Host "Already installed: $($m.Name) $($m.Version)" -ForegroundColor DarkGray
        continue
    }

    Write-Host "Installing $($m.Name) $($m.Version) ..." -ForegroundColor Cyan
    try {
        $install = @{
            Name            = $m.Name
            RequiredVersion = $m.Version
            Scope           = $Scope
            Force           = $true
            AllowClobber    = $true
            ErrorAction     = 'Stop'
        }
        if ($m.Prerelease) { $install.AllowPrerelease = $true }
        if ($m.Repository) { $install.Repository = $m.Repository }

        Install-Module @install
    }
    catch {
        Write-Warning "Failed: $($m.Name) $($m.Version) - $($_.Exception.Message)"
    }
}

Write-Host "`nDone." -ForegroundColor Green
