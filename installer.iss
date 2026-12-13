; Coding App Launcher - Inno Setup Installer Wizard Script
; Author: Chitu Florian Sebastian (sebiseba2022)

#define MyAppName "Coding App Launcher"
#define MyAppVersion "1.2.0"
#define MyAppPublisher "Chitu Florian Sebastian (sebiseba2022)"
#define MyAppURL "https://github.com/sebiseba2022/coding-app-launcher"
#define MyBuilderExe "CodingLauncherBuilder.exe"
#define MyLauncherExe "CodingLauncher.exe"

[Setup]
AppId={{8D6B4C2A-9F31-4E58-B7D2-3A1F6C9E4021}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/issues
AppUpdatesURL={#MyAppURL}/releases
DefaultDirName={localappdata}\Programs\CodingAppLauncher
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
LicenseFile=TERMS.txt
OutputDir=dist\installer
OutputBaseFilename=CodingLauncher_Setup_v{#MyAppVersion}
SetupIconFile=coding_begin.ico
UninstallDisplayIcon={app}\{#MyBuilderExe}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

; Executable PE Version Metadata (Windows & Smart App Control compliance)
VersionInfoVersion={#MyAppVersion}.0
VersionInfoCompany={#MyAppPublisher}
VersionInfoDescription={#MyAppName} Installer Wizard
VersionInfoCopyright=Copyright (c) 2026 {#MyAppPublisher}
VersionInfoProductName={#MyAppName}
VersionInfoProductVersion={#MyAppVersion}.0

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "installdeps"; Description: "Install Python (with Tkinter), Pillow and PyInstaller (required to build custom .exe launchers)"; GroupDescription: "Dependencies:"

[Files]
Source: "dist\{#MyBuilderExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "dist\{#MyLauncherExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "coding_begin.gif"; DestDir: "{app}"; Flags: ignoreversion
Source: "coding_begin.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "version_info_launcher.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "TERMS.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "requirements.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "setup_deps.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\Coding Launcher Builder"; Filename: "{app}\{#MyBuilderExe}"; IconFilename: "{app}\coding_begin.ico"
Name: "{group}\Coding Launcher"; Filename: "{app}\{#MyLauncherExe}"; IconFilename: "{app}\coding_begin.ico"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Coding Launcher Builder"; Filename: "{app}\{#MyBuilderExe}"; IconFilename: "{app}\coding_begin.ico"; Tasks: desktopicon

[Run]
Filename: "powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\setup_deps.ps1"" -AppDir ""{app}"""; StatusMsg: "Installing Python (Tkinter), Pillow and PyInstaller..."; Flags: runhidden waituntilterminated; Tasks: installdeps
Filename: "{app}\{#MyBuilderExe}"; Description: "{cm:LaunchProgram,Coding Launcher Builder}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: files; Name: "{app}\setup_deps.log"
Type: files; Name: "{app}\python_runtime.txt"
