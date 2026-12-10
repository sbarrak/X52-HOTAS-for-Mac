; The Windows installer (Inno Setup 6). Built by tools/win_package.sh in the Windows CI:
;   ISCC /DVersion=2.1.0 /DSource=<packed app folder> /DOutDir=<folder> installer\X52Pro.iss
; It puts the app in the person's own Programs folder (no administrator needed, so the app's updater can run it
; quietly), adds it to the Start menu and opens it when done. Setup inside the app then installs the X-Plane
; plugin, profiles and guides; Uninstall inside the app takes those out again and ends by running this
; installer's uninstaller.

#ifndef Version
  #error Give the version: /DVersion=x.y.z
#endif
#ifndef Source
  #error Give the packed app folder: /DSource=...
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

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; What an older version had and this one does not (Qt's files change between versions).
Type: filesandordirs; Name: "{app}\qml"
Type: filesandordirs; Name: "{app}\resources"

[Icons]
Name: "{autoprograms}\X52 Pro"; Filename: "{app}\X52Pro.exe"

[Registry]
; "Start with Windows" is set by the app; uninstalling takes it away, so Windows does not look for a missing program.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: none; ValueName: "X52 Pro"; Flags: uninsdeletevalue dontcreatekey

[Run]
; Also after a quiet update by the app's updater: the new version opens where the old one was.
Filename: "{app}\X52Pro.exe"; Description: "Open X52 Pro"; Flags: nowait postinstall
