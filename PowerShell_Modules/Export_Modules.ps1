<#
.SYNOPSIS
    Lists all PowerShell modules installed from a repository (e.g. PowerShell Gallery)
    and saves them, with exact versions, to a JSON file.

.EXAMPLE
    .\Export_Modules.ps1
    .\Export_Modules.ps1 -OutputPath "D:\backup\modules.json" -AllVersions
#>
param(
    [string]$OutputPath = (Join-Path $(if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }) "InstalledModules.json"),
    [switch]$AllVersions   # include every installed version, not just the newest
)

# Get-InstalledModule only returns modules installed via Install-Module (PowerShellGet),
# which are the ones you can reinstall on another machine.
if (-not (Get-Command Get-InstalledModule -ErrorAction SilentlyContinue)) {
    Write-Error "Get-InstalledModule not found. Install/update PowerShellGet first."
    return
}

# Newest version of each installed module
$found = Get-InstalledModule -ErrorAction SilentlyContinue

if ($AllVersions) {
    # -AllVersions only works with a single, non-wildcard -Name, so query each module by name
    $found = $found | Select-Object -ExpandProperty Name -Unique | ForEach-Object {
        Get-InstalledModule -Name $_ -AllVersions -ErrorAction SilentlyContinue
    }
}

$modules = $found |
    Sort-Object Name, Version |
    ForEach-Object {
        [PSCustomObject]@{
            Name       = $_.Name
            Version    = $_.Version.ToString()
            Repository = $_.Repository
            # Prerelease modules (e.g. 1.0.0-beta1) need -AllowPrerelease on install
            Prerelease = ($_.AdditionalMetadata.IsPrerelease -eq 'true') -or ($_.Version.ToString() -match '-')
        }
    }

# Show on screen
$modules | Format-Table -AutoSize

# Save to file
$modules | ConvertTo-Json -Depth 3 | Set-Content -Path $OutputPath -Encoding UTF8
Write-Host "`nExported $($modules.Count) module(s) to: $OutputPath" -ForegroundColor Green
