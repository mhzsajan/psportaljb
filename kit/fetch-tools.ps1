# psportaljb kit - Windows tool setup (run in PowerShell)
$ErrorActionPreference = "Stop"
$Kit = Split-Path -Parent $MyInvocation.MyCommand.Path
$Tools = Join-Path $Kit "tools"

# 1) Python packages (mitmproxy provides the public eMudhra chain used to
#    mint the kit's TLS leaf; cryptography signs it)
Write-Host "== Installing Python packages (mitmproxy, cryptography) =="
$Py = Get-Command py -ErrorAction SilentlyContinue
if ($Py) { $PyCmd = "py" } else { $PyCmd = "python" }
& $PyCmd -m pip install --upgrade mitmproxy cryptography

# 2) Android platform-tools (adb)
New-Item -ItemType Directory -Force -Path $Tools | Out-Null
$Zip = Join-Path $env:TEMP "platform-tools-latest-windows.zip"
Invoke-WebRequest "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" -OutFile $Zip
Expand-Archive -Force $Zip -DestinationPath $Tools
Write-Host "adb installed:"
& (Join-Path $Tools "platform-tools\adb.exe") version

# 3) Create your ADB keypair by starting the server once
& (Join-Path $Tools "platform-tools\adb.exe") start-server | Out-Null

# 4) Inject your key into the exploit payload
& $PyCmd (Join-Path $Kit "stage.py")

Write-Host ""
Write-Host "Tools ready. Next: run .\run.ps1 as Administrator (see NO-LINUX-GUIDE.md)."
