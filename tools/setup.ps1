<#
.SYNOPSIS
    Install and verify the existing Godot 4.7.2-stable baseline and its Windows export templates.
.DESCRIPTION
    This is the Godot baseline setup only. Unreal migration setup is documented separately in
    docs/TOOLCHAIN_SETUP.md and tools/setup_unreal.ps1; this script does not install Unreal Engine.
#>
[CmdletBinding()]
param(
    [switch]$SkipTemplates,
    [switch]$InstallOptionalTools
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$godotVersion = "4.7.2-stable"
$godotTagDir = "4.7.2.stable"
$godotDir = Join-Path $repoRoot "tools\godot"
$dlDir = Join-Path $repoRoot "tools\downloads"
$tplDir = Join-Path $env:APPDATA "Godot\export_templates\$godotTagDir"

New-Item -ItemType Directory -Force -Path $godotDir, $dlDir, $tplDir | Out-Null

$sumsUrl = "https://github.com/godotengine/godot/releases/download/$godotVersion/SHA512-SUMS.txt"
$sumsPath = Join-Path $godotDir "SHA512-SUMS.txt"
Write-Host "Fetching official SHA512 checksums from $sumsUrl ..." -ForegroundColor Cyan
& curl.exe -fsSL -o $sumsPath $sumsUrl
if ($LASTEXITCODE -ne 0) { throw "Failed to download SHA512-SUMS.txt" }

function Install-VerifiedGodotArchive {
    param([string]$FileName, [string]$DownloadUrl, [string]$DestPath)
    $localFile = Join-Path $dlDir $FileName
    $expectedLine = Get-Content $sumsPath | Select-String ([regex]::Escape($FileName)) | Select-Object -First 1
    if (-not $expectedLine) { throw "Checksum entry not found for $FileName" }
    $expectedHash = ($expectedLine.ToString().Split()[0]).Trim().ToLower()

    $needDownload = $true
    if (Test-Path $localFile) {
        $existingHash = (Get-FileHash -Path $localFile -Algorithm SHA512).Hash.ToLower()
        if ($existingHash -eq $expectedHash) {
            Write-Host "[CACHE OK] $FileName verified ($($expectedHash.Substring(0,16))...)" -ForegroundColor Green
            $needDownload = $false
        }
    }
    if ($needDownload) {
        Write-Host "Downloading $FileName ..." -ForegroundColor Cyan
        & curl.exe -fsSL -o $localFile $DownloadUrl
        if ($LASTEXITCODE -ne 0) { throw "curl failed for $DownloadUrl" }
        $actualHash = (Get-FileHash -Path $localFile -Algorithm SHA512).Hash.ToLower()
        if ($actualHash -ne $expectedHash) {
            throw "SHA-512 verification failed for $FileName! Expected $expectedHash, got $actualHash"
        }
        Write-Host "[VERIFIED] $FileName SHA-512 matches official checksum." -ForegroundColor Green
    }
    return $localFile
}

$winZip = Install-VerifiedGodotArchive `
    -FileName "Godot_v${godotVersion}_win64.exe.zip" `
    -DownloadUrl "https://github.com/godotengine/godot/releases/download/$godotVersion/Godot_v${godotVersion}_win64.exe.zip" `
    -DestPath $godotDir
Expand-Archive -Path $winZip -DestinationPath $godotDir -Force

if (-not $SkipTemplates) {
    $tpz = Install-VerifiedGodotArchive `
        -FileName "Godot_v${godotVersion}_export_templates.tpz" `
        -DownloadUrl "https://github.com/godotengine/godot/releases/download/$godotVersion/Godot_v${godotVersion}_export_templates.tpz" `
        -DestPath $tplDir
    $sevenZip = @("C:\Program Files\7-Zip\7z.exe", (Get-Command 7z -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
    if (-not $sevenZip) {
        throw "7-Zip is required to extract Windows export templates from .tpz. Install via: winget install 7zip.7zip"
    }
    & $sevenZip e -y "-o$tplDir" $tpz "templates\windows_*" "templates\version.txt" | Out-Null
    if (-not (Test-Path (Join-Path $tplDir "version.txt"))) {
        Set-Content -Path (Join-Path $tplDir "version.txt") -Value $godotTagDir
    }
}

if ($InstallOptionalTools) {
    if (-not (Get-Command 7z -ErrorAction SilentlyContinue) -and -not (Test-Path "C:\Program Files\7-Zip\7z.exe")) {
        winget install --id 7zip.7zip --exact --silent --accept-package-agreements --accept-source-agreements
    }
    if (-not (Test-Path "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe")) {
        winget install --id JRSoftware.InnoSetup --exact --silent --accept-package-agreements --accept-source-agreements
    }
}

& (Join-Path $PSScriptRoot "check_environment.ps1")
