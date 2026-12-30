# psportaljb kit - Windows server launcher
# IMPORTANT: open PowerShell "as Administrator" (right-click -> Run as administrator).
# The server binds ports 53 (DNS) and 443 (HTTPS), which Windows reserves
# for elevated processes.
$ErrorActionPreference = "Stop"
$Kit = Split-Path -Parent $MyInvocation.MyCommand.Path

$Py = Get-Command py -ErrorAction SilentlyContinue
if ($Py) { $PyCmd = "py" } else { $PyCmd = "python" }

# Stage YOUR adb key into the payload (safe to re-run)
& $PyCmd (Join-Path $Kit "stage.py")

# Pick this PC's LAN address on your home network
$LanIp = (Get-NetIPAddress -AddressFamily IPv4 |
  Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" -and $_.InterfaceAlias -notmatch "Loopback" } |
  Select-Object -First 1).IPAddress
if (-not $LanIp) { throw "Could not find a LAN IPv4 address - connect to your home Wi-Fi/Ethernet first." }

Write-Host ""
Write-Host "Server gateway: $LanIp"
Write-Host "On the Portal (manual Wi-Fi setup):  DNS primary = $LanIp"
Write-Host "Leave this window open. Press Ctrl+C to stop."
Write-Host ""

& $PyCmd (Join-Path $Kit "server\pspp_server.py") --gw $LanIp --root (Join-Path $Kit "server")
