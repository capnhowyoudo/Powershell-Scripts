<#
.SYNOPSIS
Switches RustWTM back to dry-run (observation-only) mode by setting dry_run = true in config.toml.

.DESCRIPTION
Edits C:\ProgramData\RustWTM\config.toml and replaces the existing dry_run line
(whatever its current value) with dry_run = true. The file is saved as UTF-8.

After the edit, the script prints the resulting dry_run line from config.toml so you
can confirm the change. With dry_run = true, RustWTM only logs what it would do and
takes no enforcement actions.

This is the counterpart to the script that sets dry_run = false.

.NOTES
- Run from an elevated (Administrator) PowerShell. C:\ProgramData\RustWTM may require
  admin rights to write.
- RustWTM must already be installed and config.toml must exist, or the script fails.
- Only a line that starts with dry_run is changed. If config.toml has no dry_run line,
  nothing is changed and the verification step prints no output.
- Set-Content -Encoding UTF8 may add a BOM in Windows PowerShell 5.1. This is
  usually harmless, but check that your TOML parser accepts it.
- This script does not check the service log. If the service does not hot-reload the
  config, restart the RustWTM service for the change to take effect.
- To re-enable enforcement, set dry_run = false in the same file.
#>

$ConfigPath = "C:\ProgramData\RustWTM\config.toml"

# Set dry_run = true (observation mode only)
(Get-Content -Path $ConfigPath -Raw) -replace '(?m)^dry_run\s*=\s*\w+', 'dry_run = true' |
    Set-Content -Path $ConfigPath -Encoding UTF8

# Verify the change
Select-String -Path $ConfigPath -Pattern '^dry_run'

