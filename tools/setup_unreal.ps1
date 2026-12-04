<#
.SYNOPSIS
    Guide manual Unreal Engine setup and run the read-only migration preflight.
.DESCRIPTION
    Unreal Engine is large and versioned, so this helper never downloads or installs it.
#>
[CmdletBinding()]
param(
    [string]$EngineRoot = $env:UE_ROOT,
    [switch]$SkipPreflight
)

$ErrorActionPreference = "Stop"

Write-Host "Lumenwood Unreal setup" -ForegroundColor Cyan
Write-Host "1. Read docs\TOOLCHAIN_SETUP.md and docs\MIGRATION_TO_UNREAL.md."
Write-Host "2. Check available disk space before installing Unreal through Epic Games Launcher."
Write-Host "3. Select one supported UE version and record its exact version/build."
Write-Host "4. Install only the compiler/Windows SDK components required by that version if using C++."
Write-Host "5. Set UE_ROOT for this PowerShell session if the editor is not in the standard Epic Games folder."
Write-Host "This script does not install Unreal Engine, drivers, Visual Studio, or optional tools."

if (-not $SkipPreflight) {
    $checker = Join-Path $PSScriptRoot "check_unreal_environment.ps1"
    if ($EngineRoot) {
        & $checker -EngineRoot $EngineRoot
    } else {
        & $checker
    }
}

Write-Host "Setup guidance complete. Continue only after the toolchain and storage are confirmed on the target PC." -ForegroundColor Green
