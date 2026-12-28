$ErrorActionPreference= 'silentlycontinue'

################################### Please Do Not Edit Below This Line #########################################

# Run as administrator and stays in the current directory
if (-Not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    if ([int](Get-CimInstance -Class Win32_OperatingSystem | Select-Object -ExpandProperty BuildNumber) -ge 6000) {
        Start-Process PowerShell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"cd '$pwd'; & '$PSCommandPath';`"";
        Exit;
    }
}

$RustDeskExe = "$env:ProgramFiles\RustDesk\rustdesk.exe"

if (Test-Path $RustDeskExe) {
    echo "Uninstalling RustDesk (service + app + registry entry)..."
    cd "$env:ProgramFiles\RustDesk"
    Start-Process .\rustdesk.exe --uninstall -Wait
    Start-Sleep -Seconds 5
} else {
    echo "RustDesk.exe not found at default location, skipping --uninstall step."
}

# Make sure the service is really gone (in case --uninstall was interrupted)
$ServiceName = 'rustdesk'
$arrService = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
if ($arrService -ne $null) {
    echo "Stopping leftover RustDesk service."
    Stop-Service $ServiceName -Force -ErrorAction SilentlyContinue
    sc.exe delete $ServiceName | Out-Null
}

# Clean up leftover config/cache folders
echo "Cleaning up leftover configuration folders."
Remove-Item -Recurse -Force "$env:APPDATA\RustDesk" -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force "C:\Windows\ServiceProfiles\LocalService\AppData\Roaming\RustDesk" -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force "$env:ProgramFiles\RustDesk" -ErrorAction SilentlyContinue

echo ""
echo "..............................................."
echo "RustDesk has been uninstalled and leftover files cleaned up."
echo "..............................................."
echo ""
echo "Press Enter to close this window."
pause
