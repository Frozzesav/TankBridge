$ErrorActionPreference = 'Stop'
$root = Resolve-Path "$PSScriptRoot/../.."
$downloads = Join-Path $root 'vendor-downloads'
New-Item -ItemType Directory -Force $downloads | Out-Null
$driver = Join-Path $downloads 'VBCABLE_Driver_Pack46.zip'
Invoke-WebRequest 'https://download.vb-audio.com/Download_CABLE/VBCABLE_Driver_Pack46.zip' -OutFile $driver
$expected = 'BC44E8974191A5A2427D6C979E2DAB08DBB09925F3F435DFA2F0BA3E45B6EB90'
if ((Get-FileHash $driver -Algorithm SHA256).Hash -ne $expected) { throw 'VB-CABLE archive differs from the reviewed upstream package; do not publish.' }
Invoke-WebRequest 'https://raw.githubusercontent.com/naudio/NAudio/v2.2.1/license.txt' -OutFile (Join-Path $downloads 'NAudio-LICENSE.txt')

Invoke-WebRequest 'https://raw.githubusercontent.com/dotnet/runtime/v10.0.0/LICENSE.TXT' -OutFile (Join-Path $downloads 'DOTNET-LICENSE.txt')
Invoke-WebRequest 'https://raw.githubusercontent.com/dotnet/runtime/v10.0.0/THIRD-PARTY-NOTICES.TXT' -OutFile (Join-Path $downloads 'DOTNET-THIRD-PARTY-NOTICES.txt')
