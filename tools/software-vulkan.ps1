# Gives a Windows computer without a graphics card the loader of Vulkan (LunarG) and the software driver lavapipe (Mesa), for this run of GitHub Actions. The loader goes beside the programs in dist. It is the MinGW build of Mesa, because the MSVC builds crash in their own compiled shaders (tried: 25.3.6 to 26.3.3).
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$root = Split-Path -Parent $PSScriptRoot
$to = Join-Path $root ".tools\vulkan"
New-Item -ItemType Directory -Force -Path $to, "$root\dist" | Out-Null

function Get-Checked([string]$url, [string]$sha256, [string]$file) {
    if (Test-Path -LiteralPath $file) { return }
    Invoke-WebRequest -Uri $url -OutFile $file -UseBasicParsing
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash.ToLowerInvariant() -ne $sha256) { throw "$url has not the expected SHA-256" }
}

Get-Checked "https://sdk.lunarg.com/sdk/download/1.4.370.0/windows/vulkan-runtime-components.zip" "c6da9e9a9cd77302e93fa4d1c5e1bbe7587abad80108d5dbebebe0d9ee9dd82f" "$to\loader.zip"
Get-Checked "https://github.com/pal1000/mesa-dist-win/releases/download/26.3.0/mesa3d-26.3.0-release-mingw.7z" "7cad3ad4630ba3b2998e17045bfd826b0ac34bbce2a51628e599f2065761321f" "$to\mesa.7z"
7z e -y "-o$to" "$to\loader.zip" "VulkanRT-X64-1.4.370.0-Components\x64\vulkan-1.dll" | Out-Null
7z e -y "-o$to" "$to\mesa.7z" "x64\*.dll" "x64\lvp_icd.x86_64.json" | Out-Null
Copy-Item "$to\vulkan-1.dll" "$root\dist"
foreach ($needed in "libz-1.dll", "libzstd.dll") {
    $found = where.exe $needed | Select-Object -First 1
    if (-not $found) { throw "the driver needs $needed" }
    Copy-Item $found $to
}
$driver = "$to\lvp_icd.x86_64.json"
if ($env:GITHUB_ACTIONS) {
    $drivers = "HKLM:\SOFTWARE\Khronos\Vulkan\Drivers"
    New-Item -Force -Path $drivers | Out-Null
    New-ItemProperty -Force -Path $drivers -Name $driver -PropertyType DWord -Value 0 | Out-Null
} else { Write-Host "Set VK_DRIVER_FILES to $driver" }
