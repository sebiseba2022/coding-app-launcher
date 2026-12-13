# Coding App Launcher - Dependency Installer for Windows Setup
# Ensures Python 3.10+ (with Tkinter / Tcl-Tk and pip), Pillow, and PyInstaller are installed.
param(
    [string]$AppDir = $PSScriptRoot
)

$ErrorActionPreference = "Stop"

if (-not $AppDir) {
    $AppDir = Split-Path -Parent $MyInvocation.MyCommand.Path
}

$LogFile = Join-Path $AppDir "setup_deps.log"
$RuntimeFile = Join-Path $AppDir "python_runtime.txt"
$ReqFile = Join-Path $AppDir "requirements.txt"

function Write-Log {
    param([string]$Message)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "[$ts] $Message"
    try {
        Add-Content -Path $LogFile -Value $line -Encoding UTF8
    } catch {}
    Write-Host $line
}

function Invoke-Native {
    param(
        [string]$FilePath,
        [string[]]$Arguments
    )
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $output = & $FilePath @Arguments 2>&1
        $code = $LASTEXITCODE
        foreach ($line in $output) {
            Write-Log ("$line")
        }
        return $code
    } finally {
        $ErrorActionPreference = $prevPref
    }
}

function Test-PythonWithTkinter {
    param([string]$PythonExe)
    if (-not $PythonExe -or -not (Test-Path $PythonExe)) {
        return $false
    }
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $out = & $PythonExe -c "import sys, tkinter; assert sys.version_info >= (3, 10); print(sys.executable)" 2>$null
        if ($LASTEXITCODE -eq 0 -and $out) {
            return $true
        }
    } catch {} finally {
        $ErrorActionPreference = $prevPref
    }
    return $false
}

function Find-ValidPython {
    $candidates = New-Object System.Collections.Generic.List[string]

    # 1. Previously recorded runtime
    if (Test-Path $RuntimeFile) {
        $saved = (Get-Content -Path $RuntimeFile -ErrorAction SilentlyContinue | Select-Object -First 1)
        if ($saved) { $candidates.Add($saved.Trim()) }
    }

    # 2. Standard per-user and system Python installations (newest first)
    $searchRoots = @(
        (Join-Path $env:LOCALAPPDATA "Programs\Python"),
        "C:\Program Files",
        "C:\Python313",
        "C:\Python312",
        "C:\Python311",
        "C:\Python310"
    )
    foreach ($root in $searchRoots) {
        if (Test-Path $root) {
            if (Test-Path (Join-Path $root "python.exe")) {
                $candidates.Add((Join-Path $root "python.exe"))
            } else {
                Get-ChildItem -Path $root -Directory -Filter "Python3*" -ErrorAction SilentlyContinue |
                    Sort-Object Name -Descending |
                    ForEach-Object {
                        $exe = Join-Path $_.FullName "python.exe"
                        if (Test-Path $exe) { $candidates.Add($exe) }
                    }
            }
        }
    }

    # 3. Python Launcher (py -3)
    $pyLauncher = Get-Command py -ErrorAction SilentlyContinue
    if ($pyLauncher) {
        try {
            $resolved = & $pyLauncher.Source -3 -c "import sys; print(sys.executable)" 2>$null
            if ($LASTEXITCODE -eq 0 -and $resolved) {
                $candidates.Add($resolved.Trim())
            }
        } catch {}
    }

    # 4. python on PATH (skipping WindowsApps alias stub if it doesn't work)
    $pathPythons = Get-Command python -All -ErrorAction SilentlyContinue
    foreach ($cmd in $pathPythons) {
        if ($cmd.Source) {
            $candidates.Add($cmd.Source)
        }
    }

    $seen = @{}
    foreach ($cand in $candidates) {
        if (-not $cand) { continue }
        $norm = $cand.ToLowerInvariant()
        if ($seen.ContainsKey($norm)) { continue }
        $seen[$norm] = $true

        # Avoid triggering the Microsoft Store redirect stub if no Store Python is installed
        if ($norm -like "*\microsoft\windowsapps\python*.exe") {
            $storePy = Get-AppxPackage -Name "PythonSoftwareFoundation.Python*" -ErrorAction SilentlyContinue
            if (-not $storePy) {
                continue
            }
        }

        if (Test-PythonWithTkinter -PythonExe $cand) {
            return $cand
        }
    }
    return $null
}

function Install-PythonPerUser {
    $pythonVersion = "3.11.9"
    $installerUrl = "https://www.python.org/ftp/python/$pythonVersion/python-$pythonVersion-amd64.exe"
    $installerPath = Join-Path $env:TEMP "python-$pythonVersion-amd64.exe"
    $targetDir = Join-Path $env:LOCALAPPDATA "Programs\Python\Python311"

    Write-Log "No suitable Python 3.10+ with Tkinter found. Downloading Python $pythonVersion..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $installerUrl -OutFile $installerPath -UseBasicParsing

    Write-Log "Installing Python $pythonVersion (with Tkinter, pip, and PATH) to $targetDir..."
    $installArgs = @(
        "/quiet",
        "InstallAllUsers=0",
        "PrependPath=1",
        "Include_test=0",
        "Include_doc=0",
        "Include_tcltk=1",
        "Include_pip=1",
        "Include_launcher=1",
        "TargetDir=$targetDir"
    )
    $proc = Start-Process -FilePath $installerPath -ArgumentList $installArgs -Wait -PassThru
    Write-Log "Python installer exited with code $($proc.ExitCode)."

    try { Remove-Item -Path $installerPath -Force -ErrorAction SilentlyContinue } catch {}

    $installedExe = Join-Path $targetDir "python.exe"
    if (-not (Test-PythonWithTkinter -PythonExe $installedExe)) {
        throw "Python installation finished (exit code $($proc.ExitCode)), but $installedExe with Tkinter is not available."
    }
    return $installedExe
}

try {
    Write-Log "=== Starting Coding App Launcher dependency setup ==="
    Write-Log "AppDir: $AppDir"

    $pythonExe = Find-ValidPython
    if (-not $pythonExe) {
        $pythonExe = Install-PythonPerUser
    } else {
        Write-Log "Found existing Python with Tkinter: $pythonExe"
    }

    # Ensure pip is available
    $pipCheckCode = Invoke-Native -FilePath $pythonExe -Arguments @("-m", "pip", "--version")
    if ($pipCheckCode -ne 0) {
        Write-Log "pip missing; running ensurepip..."
        Invoke-Native -FilePath $pythonExe -Arguments @("-m", "ensurepip", "--upgrade") | Out-Null
    }

    Write-Log "Upgrading pip..."
    Invoke-Native -FilePath $pythonExe -Arguments @("-m", "pip", "install", "--upgrade", "pip", "--no-warn-script-location", "--disable-pip-version-check") | Out-Null

    if (Test-Path $ReqFile) {
        Write-Log "Installing dependencies from $ReqFile..."
        $installCode = Invoke-Native -FilePath $pythonExe -Arguments @("-m", "pip", "install", "--upgrade", "-r", $ReqFile, "--no-warn-script-location", "--disable-pip-version-check")
    } else {
        Write-Log "requirements.txt not found; installing pillow and pyinstaller directly..."
        $installCode = Invoke-Native -FilePath $pythonExe -Arguments @("-m", "pip", "install", "--upgrade", "pillow>=10.0.0", "pyinstaller>=6.0.0", "--no-warn-script-location", "--disable-pip-version-check")
    }

    if ($installCode -ne 0) {
        throw "pip install failed with exit code $installCode."
    }

    # Verify all required modules import cleanly
    $verifyCode = Invoke-Native -FilePath $pythonExe -Arguments @("-c", "import tkinter, PIL, PyInstaller; print('OK:', PIL.__version__, PyInstaller.__version__)")
    if ($verifyCode -ne 0) {
        throw "Verification failed with exit code $verifyCode."
    }

    # Save verified Python executable path for CodingLauncherBuilder.exe
    Set-Content -Path $RuntimeFile -Value $pythonExe -Encoding UTF8 -NoNewline
    Write-Log "Saved runtime path to $RuntimeFile"
    Write-Log "=== Dependency setup completed successfully ==="
    exit 0
} catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    exit 1
}
