; The Windows installer (Inno Setup 6.3 or later). Built by tools/win_package.sh in the Windows CI:
;   ISCC /DVersion=2.1.0 /DSourceX64=<x64 app> /DSourceArm64=<ARM64 app> /DResources=<resources>
;        /DDriver=<libusb-win32 x64 files> /DOutDir=<folder>
;        installer\X52Pro.iss
; It holds the app built for x64 and for ARM64 and installs the one that matches the PC (Windows 11 on ARM gets the
; ARM64 one). The resources, the X-Plane plugin among them, are the same for both: X-Plane for Windows is x64 only.
; It puts the app in the person's own Programs folder (no administrator needed, so the app's updater can run it
; quietly), adds it to the Start menu and opens it when done. Setup inside the app then installs the X-Plane
; plugin, profiles and guides; Uninstall inside the app takes those out again and ends by running this
; installer's uninstaller.

#ifndef Version
  #error Give the version: /DVersion=x.y.z
#endif
#ifndef SourceX64
  #error Give the packed x64 app folder: /DSourceX64=...
#endif
#ifndef SourceArm64
  #error Give the packed ARM64 app folder: /DSourceArm64=...
#endif
#ifndef Resources
  #error Give the resources folder: /DResources=...
#endif
#ifndef Driver
  #error Give the libusb-win32 driver folder: /DDriver=...
#endif
#ifndef OutDir
  #define OutDir "."
#endif

[Setup]
; Never change the AppId: Windows knows the installed app by it, and updates replace the app with the same one.
AppId={{8E3C5A0B-52F1-4D0E-9A52-7C2D4B1E5F52}
AppName=X52 Pro
AppVersion={#Version}
AppVerName=X52 Pro {#Version}
AppPublisher=Sergio Barrak
AppPublisherURL=https://github.com/sbarrak/X52-HOTAS-for-Mac
AppSupportURL=https://github.com/sbarrak/X52-HOTAS-for-Mac/issues
AppUpdatesURL=https://github.com/sbarrak/X52-HOTAS-for-Mac/releases
VersionInfoVersion={#Version}.0
VersionInfoProductVersion={#Version}.0
VersionInfoDescription=X52 Pro installer
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\X52 Pro
DisableProgramGroupPage=yes
DisableDirPage=auto
UsePreviousAppDir=yes
; x64 Windows, and Windows 11 on ARM (which runs the x64 X-Plane). Not Windows 10 on ARM: it cannot run X-Plane.
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#OutDir}
OutputBaseFilename=X52-Pro-{#Version}-Setup
SetupIconFile=..\src\qt\app.ico
UninstallDisplayIcon={app}\X52Pro.exe
UninstallDisplayName=X52 Pro
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
LicenseFile=..\LICENSE

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
; Off by default: it asks for administrator rights and has not been tried with a real stick yet. Not offered on
; Windows 11 on ARM (the x64 plugin cannot load libusb-win32's ARM library there), nor in a quiet update.
Name: "driver"; Description: "Install the screen and lights driver (libusb-win32, asks for administrator rights)"; Flags: unchecked; Check: DriverStepWanted

[Files]
Source: "{#Driver}\*"; DestDir: "{app}\driver"; Flags: ignoreversion
Source: "driver\install-driver.ps1"; DestDir: "{app}\driver"; Flags: ignoreversion
Source: "{#SourceX64}\*"; DestDir: "{app}"; Check: not IsArm64; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceArm64}\*"; DestDir: "{app}"; Check: IsArm64; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#Resources}\*"; DestDir: "{app}\resources"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; What an older version had and this one does not (Qt's files change between versions).
Type: filesandordirs; Name: "{app}\qml"
Type: filesandordirs; Name: "{app}\resources"
; The libraries and Qt's plugin folders too, so an ARM64 PC that had the x64 app keeps none of its libraries.
Type: files; Name: "{app}\*.dll"
Type: filesandordirs; Name: "{app}\generic"
Type: filesandordirs; Name: "{app}\iconengines"
Type: filesandordirs; Name: "{app}\imageformats"
Type: filesandordirs; Name: "{app}\networkinformation"
Type: filesandordirs; Name: "{app}\platforms"
Type: filesandordirs; Name: "{app}\styles"
Type: filesandordirs; Name: "{app}\tls"
Type: filesandordirs; Name: "{app}\qmltooling"

[UninstallDelete]
; The driver step's log. The driver files in Windows and the filter on the stick stay: the shortcut "Remove the
; driver filter from the stick" takes the filter off, and other programs may use libusb0.
Type: filesandordirs; Name: "{app}\driver"

[Icons]
Name: "{autoprograms}\X52 Pro"; Filename: "{app}\X52Pro.exe"
Name: "{autoprograms}\X52 Pro screen and lights driver\Install the driver"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\driver\install-driver.ps1"" -Pause"; Check: DriverStepWanted
Name: "{autoprograms}\X52 Pro screen and lights driver\Remove the driver filter from the stick"; Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\driver\install-driver.ps1"" -Remove -Pause"; Check: DriverStepWanted

[Registry]
; "Start with Windows" is set by the app; uninstalling takes it away, so Windows does not look for a missing program.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: none; ValueName: "X52 Pro"; Flags: uninsdeletevalue dontcreatekey

[Run]
; The script asks for administrator rights itself, shows what it does and takes the filter off again if Windows
; does not accept the stick. Its log is {app}\driver\install-driver.log.
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\driver\install-driver.ps1"" -Pause"; \
  Description: "Install the screen and lights driver"; Tasks: driver; Flags: waituntilterminated
; Also after a quiet update by the app's updater: the new version opens where the old one was.
Filename: "{app}\X52Pro.exe"; Description: "Open X52 Pro"; Flags: nowait postinstall

[Code]
function DriverStepWanted: Boolean;
begin
  Result := not IsArm64;
end;
