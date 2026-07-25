<#
    Builds a standalone Windows executable for the Source File Subsampler.

    Creates an isolated virtual environment, installs the runtime dependencies
    listed in requirements.txt plus PyInstaller, then produces a single-file
    GUI executable in dist\.

    Usage:
        .\build.ps1           Build, reusing an existing .venv if present.
        .\build.ps1 -Clean    Discard .venv and previous build output first.

    Requires Python 3.9 or newer on PATH.
#>
[CmdletBinding()]
param(
    [switch]$Clean
)

# pip and PyInstaller report progress on stderr. Under 'Stop', PowerShell treats
# a native tool's stderr as a fatal error whenever this script's output is
# redirected or piped, so success is judged by exit code instead.
$ErrorActionPreference = 'Continue'
Set-Location -LiteralPath $PSScriptRoot

$AppName = 'SourceFileSubsampler'
$Entry   = 'sample.py'
$VenvDir = '.venv'

if ($Clean) {
    foreach ($path in @($VenvDir, 'build', 'dist', "$AppName.spec")) {
        if (Test-Path $path) {
            Write-Host "Removing $path"
            Remove-Item -Recurse -Force $path -ErrorAction Stop
        }
    }
}

if (-not (Test-Path $VenvDir)) {
    Write-Host "Creating virtual environment in $VenvDir ..."
    python -m venv $VenvDir
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the virtual environment. Is Python 3 on PATH?' }
}

$Python = Join-Path $VenvDir 'Scripts\python.exe'
if (-not (Test-Path $Python)) { throw "Virtual environment looks broken: $Python not found." }

Write-Host 'Installing dependencies ...'
& $Python -m pip install --upgrade pip
if ($LASTEXITCODE -ne 0) { throw 'Could not upgrade pip.' }

& $Python -m pip install --requirement requirements.txt pyinstaller
if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed.' }

Write-Host "Building $AppName.exe ..."
& $Python -m PyInstaller --noconfirm --onefile --windowed --name $AppName $Entry
if ($LASTEXITCODE -ne 0) { throw 'PyInstaller build failed.' }

$Exe = Join-Path $PSScriptRoot "dist\$AppName.exe"
if (-not (Test-Path $Exe)) { throw "PyInstaller reported success but $Exe is missing." }

$SizeMB = [math]::Round((Get-Item $Exe).Length / 1MB, 1)
Write-Host ''
Write-Host "Build complete: $Exe ($SizeMB MB)"
Write-Host 'This executable is self-contained and needs no Python installation to run.'
