<#
.SYNOPSIS
    Creates local user profiles on an RDS server without requiring the users to log in.

.DESCRIPTION
    Reads a list of DOMAIN\username accounts from a text file, resolves each account
    to its SID, and calls the Windows userenv.dll CreateProfile API to build the
    profile folder (C:\Users\<name>), the ProfileList registry entry and the default
    NTUSER.DAT. Use this on a new RDS server or Workstation so profiles exist before data is copied
    over from the old server.

    For each user the script reports one of:
      - created at <path>
      - profile already exists
      - failed, with the HRESULT code
      - an error message (for example, the account could not be resolved)

.PARAMETER UserListPath
    Path to a text file with one DOMAIN\username per line.
    Defaults to C:\users_to_migrate.txt.

.EXAMPLE
    .\Create_Profile_Without_First_Signin.ps1
    Creates profiles for every user listed in C:\users_to_migrate.txt.

.EXAMPLE
    .\Create_Profile_Without_First_Signin.ps1 -UserListPath D:\migration\batch1.txt
    Creates profiles for the users in a custom list.

.NOTES
    - Run from an elevated PowerShell prompt on the NEW server.
    - The server must be able to resolve the accounts (domain-joined with DC access
      for domain users).
    - This creates the profile only. It does not run first-logon setup (default app
      registration, Start menu build), which happens when the user first logs in.
    - After creating profiles, copy user data in with robocopy and exclude
      NTUSER.DAT* so the new profile's registry hive is not overwritten.
    - HRESULT 0x800700B7 (-2147024713) means the profile already exists.
    - Test with one user before running a full batch.
#>

param(
    [string]$UserListPath = 'C:\users_to_migrate.txt'
)

$sig = @'
[DllImport("userenv.dll", SetLastError = false, CharSet = CharSet.Unicode)]
public static extern int CreateProfile(
    [MarshalAs(UnmanagedType.LPWStr)] string pszUserSid,
    [MarshalAs(UnmanagedType.LPWStr)] string pszUserName,
    [Out][MarshalAs(UnmanagedType.LPWStr)] System.Text.StringBuilder pszProfilePath,
    uint cchProfilePath);
'@
Add-Type -MemberDefinition $sig -Namespace UserEnv -Name Profile

# List of users as DOMAIN\username, one per line (e.g. CONTOSO\jdoe)
$users = Get-Content $UserListPath

foreach ($u in $users) {
    try {
        $nt  = New-Object System.Security.Principal.NTAccount($u)
        $sid = $nt.Translate([System.Security.Principal.SecurityIdentifier]).Value
        $sam = $u.Split('\')[-1]
        $path = New-Object System.Text.StringBuilder 260
        $hr = [UserEnv.Profile]::CreateProfile($sid, $sam, $path, 260)
        if ($hr -eq 0) { "$u : created at $path" }
        elseif ($hr -eq -2147024713) { "$u : profile already exists" }   # 0x800700B7
        else { "$u : failed, HRESULT 0x{0:X}" -f $hr }
    } catch { "$u : $_" }
}
