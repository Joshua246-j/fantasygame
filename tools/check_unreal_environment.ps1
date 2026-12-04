<#
.SYNOPSIS
    Read-only preflight for the planned Lumenwood Unreal migration.
.DESCRIPTION
    Reports the current machine and detects a local Unreal Editor installation when possible.
    Does not install software or claim that the user-provided G15 specifications are verified.
#>
[CmdletBinding()]
param(
    [string]$EngineRoot = $env:UE_ROOT
)

$ErrorActionPreference = "Continue"
$repoRoot = Split-Path -Parent $PSScriptRoot

Write-Host "=== Lumenwood Unreal Migration Preflight ===" -ForegroundColor Cyan
Write-Host "Repository: $repoRoot"
Write-Host "Expected target is user-reported G15 hardware; this script reports the machine it actually runs on."

try {
    $computer = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
    $cpu = Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    Write-Host "Device: $($computer.Name) / $($computer.Model)"
    Write-Host "CPU: $($cpu.Name) ($($cpu.NumberOfCores) cores / $($cpu.NumberOfLogicalProcessors) logical processors)"
    Write-Host "OS: $($os.Caption), version $($os.Version), build $($os.BuildNumber)"
    Write-Host "Memory: $([math]::Round(($computer.TotalPhysicalMemory / 1GB), 1)) GB installed; $([math]::Round(($os.FreePhysicalMemory * 1KB / 1GB), 1)) GB available now"
} catch {
    Write-Warning "Could not read all system details through CIM: $($_.Exception.Message)"
}

try {
    $adapters = @(Get-CimInstance Win32_VideoController -ErrorAction Stop)
    Write-Host "Display adapters:"
    foreach ($adapter in $adapters) {
        Write-Host "  - $($adapter.Name); driver $($adapter.DriverVersion)"
    }
} catch {
    Write-Warning "Could not read display adapter details: $($_.Exception.Message)"
}

try {
    $volumes = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" -ErrorAction Stop
    Write-Host "Fixed volumes (total/free):"
    foreach ($volume in $volumes) {
        if ($volume.Size -gt 0) {
            Write-Host "  - $($volume.DeviceID) $([math]::Round($volume.Size / 1GB, 1)) GB / $([math]::Round($volume.FreeSpace / 1GB, 1)) GB free"
        }
    }
} catch {
    Write-Warning "Could not read fixed-volume space: $($_.Exception.Message)"
}

if (-not $EngineRoot) {
    $launcherRoot = Join-Path $env:ProgramFiles "Epic Games"
    if (Test-Path -LiteralPath $launcherRoot) {
        $candidate = Get-ChildItem -LiteralPath $launcherRoot -Directory -Filter "UE_*" -ErrorAction SilentlyContinue |
            Sort-Object Name -Descending |
            ForEach-Object { Join-Path $_.FullName "Engine\Binaries\Win64\UnrealEditor.exe" } |
            Where-Object { Test-Path -LiteralPath $_ } |
            Select-Object -First 1
        if ($candidate) { $EngineRoot = Split-Path (Split-Path (Split-Path (Split-Path $candidate -Parent) -Parent) -Parent) -Parent }
    }
}

$editorPath = $null
if ($EngineRoot) {
    $editorPath = Join-Path $EngineRoot "Engine\Binaries\Win64\UnrealEditor.exe"
    if (Test-Path -LiteralPath $editorPath) {
        Write-Host "[OK] Unreal Engine root: $EngineRoot" -ForegroundColor Green
        Write-Host "[OK] Unreal Editor: $editorPath" -ForegroundColor Green
        $productVersion = (Get-Item -LiteralPath $editorPath).VersionInfo.ProductVersion
        Write-Host "Editor product version: $productVersion (record exact Launcher build before migration)"
    } else {
        Write-Warning "UE_ROOT was set, but UnrealEditor.exe was not found below: $EngineRoot"
    }
} else {
    Write-Host "[NOT INSTALLED/NOT DETECTED] Unreal Engine. Install it from Epic Games Launcher after reviewing free space." -ForegroundColor Yellow
}

$uprojects = @(Get-ChildItem -LiteralPath $repoRoot -Filter "*.uproject" -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 5)
if ($uprojects.Count -gt 0) {
    Write-Host "Unreal project files:"
    $uprojects | ForEach-Object { Write-Host "  - $($_.FullName)" }
} else {
    Write-Host "[MIGRATION PENDING] No .uproject exists in this repository yet." -ForegroundColor Yellow
}

$vswhere = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe"
if (Test-Path -LiteralPath $vswhere) {
    $vsInstall = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null
    if ($vsInstall) {
        Write-Host "[OK] Visual Studio C++ toolchain: $vsInstall" -ForegroundColor Green
    } else {
        Write-Host "[OPTIONAL MISSING] Visual Studio C++ tools (needed for C++ modules; check pinned UE requirements)." -ForegroundColor Yellow
    }
} else {
    Write-Host "[OPTIONAL MISSING] Visual Studio Installer/vswhere (needed to report C++ compiler installation)." -ForegroundColor Yellow
}

Write-Host "Next: verify DX12/SM6/DXR with the pinned engine and current driver, confirm the NVIDIA GPU is selected, then record a packaged-build baseline."
Write-Host "This preflight does not install software, run a benchmark, or verify target FPS."
