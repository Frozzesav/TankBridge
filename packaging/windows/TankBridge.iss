[Setup]
AppId={{6B9062E4-4EB7-48B7-AB58-CE3828CE3241}
AppName=TankBridge
AppVersion=2.0.0
AppPublisher=TankBridge contributors
AppPublisherURL=https://github.com/Frozzesav/TankBridge
DefaultDirName={localappdata}\Programs\TankBridge
DefaultGroupName=TankBridge
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.19045
LicenseFile=..\..\LICENSE
InfoBeforeFile=notice.txt
OutputDir=..\..\dist
OutputBaseFilename=TankBridge-2.0.0-Windows-x64-Setup
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\TankBridge.Windows.exe
WizardStyle=modern
[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
[Files]
Source: "..\..\dist\windows-x64\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{group}\TankBridge"; Filename: "{app}\TankBridge.Windows.exe"
[Run]
Filename: "{app}\TankBridge.Windows.exe"; Description: "Launch TankBridge / Запустить TankBridge"; Flags: nowait postinstall skipifsilent
