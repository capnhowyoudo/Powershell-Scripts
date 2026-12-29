<#
.SYNOPSIS
Switches RustWTM from dry-run to active enforcement by setting dry_run = false in config.toml.

.DESCRIPTION
Edits C:\ProgramData\RustWTM\config.toml and replaces the existing dry_run line
(whatever its current value) with dry_run = false. The file is saved as UTF-8.

After the edit, the script:
  1. Shows the resulting dry_run line from config.toml so you can confirm the change.
  2. Waits 2 seconds, then prints the last 5 lines of the service log
     (C:\ProgramData\RustWTM\logs\wtm-service.log.2026-12-29) so you can check
     that the running service hot-reloaded the new setting.

.NOTES
- Run from an elevated (Administrator) PowerShell. C:\ProgramData\RustWTM may require
  admin rights to write.
- RustWTM must already be installed and config.toml must exist, or the script fails.
- With dry_run = false, RustWTM enforces actions for real instead of only logging
  what it would do. Review your config and run in dry-run mode first.
- Only a line that starts with dry_run is changed. If config.toml has no dry_run line,
  nothing is changed and the verification step prints no output.
- Set-Content -Encoding UTF8 may add a BOM in Windows PowerShell 5.1. This is
  usually harmless, but check that your TOML parser accepts it.
- The log filename is hardcoded to the date 2026-12-29. On any other day, update the
  path to that day's log file.
- Hot-reload is assumed. If the log shows no reload message, restart the RustWTM
  service for the change to take effect.
- To revert, set dry_run = true in the same file.
#>

$ConfigPath = "C:\ProgramData\RustWTM\config.toml"

# Set dry_run = false (active enforcement)
(Get-Content -Path $ConfigPath -Raw) -replace '(?m)^dry_run\s*=\s*\w+', 'dry_run = false' |
    Set-Content -Path $ConfigPath -Encoding UTF8

# Verify the change in config.toml
Select-String -Path $ConfigPath -Pattern '^dry_run'

# Confirm the running service hot-reloaded with dry_run=false
Start-Sleep -Seconds 2
Get-Content -Path "C:\ProgramData\RustWTM\logs\wtm-service.log.2026-12-29" -Tail 5
