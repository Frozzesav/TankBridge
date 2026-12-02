$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/../.."
& "$PSScriptRoot/prepare.ps1"
dotnet run --project windows/TankBridge.AudioTests -c Release
if ($LASTEXITCODE -ne 0) { throw 'Audio tests failed' }
dotnet publish windows/TankBridge.Windows -c Release -r win-x64 --self-contained true -o dist/windows-x64 -p:DebugType=None -p:DebugSymbols=false
if ($LASTEXITCODE -ne 0) { throw 'Windows build failed' }
Compress-Archive -Path dist/windows-x64/* -DestinationPath dist/TankBridge-2.0.0-Windows-x64.zip -Force
$iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (!(Test-Path $iscc)) { throw 'Install Inno Setup 6 from https://jrsoftware.org/isinfo.php before creating the setup executable.' }
& $iscc packaging/windows/TankBridge.iss
if ($LASTEXITCODE -ne 0) { throw 'Installer build failed' }
