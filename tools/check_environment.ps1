<#
.SYNOPSIS
    Verify the current native Godot baseline toolchain.
.DESCRIPTION
    This checker validates the Godot 4.7.2 baseline. For the planned Unreal migration target,
    run tools/check_unreal_environment.ps1 separately on the G15.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Continue"

function Test-Tool {
    param(
        [string]$Name,
        [string[]]$Candidates,
        [string]$VersionArgs = "--version",
        [switch]$Optional
    )
    $found = $null
    foreach ($c in $Candidates) {
        if ($c -and (Test-Path $c)) {
            $found = $c
            break
        }
        $cmd = Get-Command $c -ErrorAction SilentlyContinue
        if ($cmd) {
            $found = $cmd.Source
            break
        }
    }
    if (-not $found) {
        $tag = if ($Optional) { "[OPTIONAL MISSING]" } else { "[MISSING]" }
        Write-Host "$tag $Name" -ForegroundColor $(if ($Optional) { "Yellow" } else { "Red" })
        return $false
    }
    $ver = ""
    if ($VersionArgs) {
        try {
            $ver = (& $found $VersionArgs 2>&1 | Select-Object -First 1)
        } catch {
            $ver = "installed"
        }
    }
    Write-Host "[OK] $Name -> $found ($ver)" -ForegroundColor Green
    return $true
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$ok = $true

Write-Host "=== Lumenwood Environment Check ($repoRoot) ===" -ForegroundColor Cyan

$ok = (Test-Tool "Godot 4.7.2-stable (Console)" @(
    "$repoRoot\tools\godot\Godot_v4.7.2-stable_win64_console.exe",
    "godot4",
    "godot"
) "--version") -and $ok

$ok = (Test-Tool "Blender 5.3+" @(
    "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe",
    "blender"
) "--version") -and $ok

$ok = (Test-Tool "Python 3.12+" @("python", "py") "--version") -and $ok
$ok = (Test-Tool "Git" @("C:\Program Files\Git\cmd\git.exe", "git") "--version") -and $ok
$ok = (Test-Tool "7-Zip" @("C:\Program Files\7-Zip\7z.exe", "7z") "") -and $ok
$null = Test-Tool "Inno Setup 6 (ISCC)" @(
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
    "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
    "iscc"
) "" -Optional
$null = Test-Tool "RenderDoc" @(
    "C:\Program Files\RenderDoc\renderdoccmd.exe",
    "renderdoccmd"
) "--version" -Optional

$tplDir = "$env:APPDATA\Godot\export_templates\4.7.2.stable"
$winRelease = "$tplDir\windows_release_x86_64.exe"
$winDebug = "$tplDir\windows_debug_x86_64.exe"
if ((Test-Path $winRelease) -and (Test-Path $winDebug)) {
    Write-Host "[OK] Godot 4.7.2 Windows Export Templates -> $tplDir" -ForegroundColor Green
} else {
    Write-Host "[MISSING] Godot 4.7.2 Windows Export Templates in $tplDir" -ForegroundColor Red
    $ok = $false
}

Write-Host "=== Hardware Snapshot ===" -ForegroundColor Cyan
$gpu = Get-CimInstance Win32_VideoController | Select-Object -First 1 Name, DriverVersion
$os = Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, TotalVisibleMemorySize, FreePhysicalMemory
Write-Host "OS: $($os.Caption) ($($os.Version))"
Write-Host "RAM: $([math]::Round($os.TotalVisibleMemorySize / 1MB, 2)) GB visible ($([math]::Round($os.FreePhysicalMemory / 1MB, 2)) GB free)"
Write-Host "GPU: $($gpu.Name) (Driver $($gpu.DriverVersion))"
Write-Host "Unreal migration target is checked separately: .\tools\check_unreal_environment.ps1"

if (-not $ok) {
    Write-Error "Required tools or templates are missing. Run .\tools\setup.ps1 to install portable Godot and templates."
    exit 1
}
Write-Host "All required native Lumenwood tools are ready." -ForegroundColor Green
