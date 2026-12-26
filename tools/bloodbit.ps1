# The commands of bloodbit on Windows, in PowerShell:
#   tools\bloodbit.ps1 setup            once: gets Blood and glslang when they are missing, and builds NRI (graphics) and SDL (window, input, loudspeaker)
#   tools\bloodbit.ps1 setup blood      gets only Blood and glslang, which is enough for `bit add` and the like: no C++ compiler
#   tools\bloodbit.ps1 build cube       builds an example to dist
#   tools\bloodbit.ps1 run cube         builds it and opens it
#   tools\bloodbit.ps1 pack cube        makes a finished game in dist\cube-windows that starts on a computer without tools
#   tools\bloodbit.ps1 check            compiles everything, looks for mistakes and runs the tests
#   tools\bloodbit.ps1 bit coins look   the command for agents, like tools/bit on Linux and macOS (see AGENTS.md)
#   tools\bloodbit.ps1 bit add fox.glb  brings an asset into the game, `bit search fox` looks for one (see docs/assets.md)
# Install first: git, CMake 3.30, LLVM 16 or newer, and the Visual Studio Build Tools with C++ and a Windows SDK:
#   winget install Git.Git Kitware.CMake LLVM.LLVM Microsoft.VisualStudio.2022.BuildTools
param(
    [Parameter(Mandatory = $true, Position = 0)][ValidateSet("setup", "build", "run", "pack", "check", "bit")][string]$Do,
    [Parameter(Position = 1)][string]$Name = "",
    [switch]$Release,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Steps = @()
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$root = Split-Path -Parent $PSScriptRoot
$from = $PWD
$tools = Join-Path $root ".tools"
$bloodVersion = "0.0.23"
$glslangVersion = "16.7.0"
$nriVersion = "v192"
$sdlVersion = "release-3.4.20"

function Stop-OnFailure([string]$what) { if ($LASTEXITCODE -ne 0) { throw "$what failed ($LASTEXITCODE)" } }

function Test-Command([string]$command) { $null -ne (Get-Command $command -ErrorAction SilentlyContinue) }

function Get-Checked([string]$url, [string]$sha256, [string]$file) {
    foreach ($pause in 5, 20, 60, 0) {
        try { Invoke-WebRequest -Uri $url -OutFile $file -UseBasicParsing; break }
        catch { if ($pause -eq 0) { throw }; Start-Sleep -Seconds $pause }
    }
    $found = (Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash.ToLowerInvariant()
    if ($found -ne $sha256) { Remove-Item -LiteralPath $file; throw "$url has not the expected SHA-256" }
}

function Set-Tools {
    $places = @("$tools\glslang\bin", "$env:LOCALAPPDATA\Programs\Blood\bin", "$env:ProgramFiles\LLVM\bin", "$env:ProgramFiles\CMake\bin")
    $env:PATH = (($places | Where-Object { Test-Path -LiteralPath $_ }) + $env:PATH) -join ";"
}

function New-WorkFolder {
    $folder = Join-Path ([IO.Path]::GetTempPath()) ("bloodbit-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Path $folder | Out-Null
    $folder
}

function Build-Nri {
    $to = "$root\packages\gpu\vendor\nri"
    if (Test-Path -LiteralPath "$to\lib\NRI.lib") { return }
    $work = New-WorkFolder
    git -c advice.detachedHead=false clone -q --depth 1 -b $nriVersion https://github.com/NVIDIA-RTX/NRI.git "$work\src"; Stop-OnFailure "fetching NRI"
    $formats = "$work\src\Source\VK\SwapChainVK.hpp"
    (Get-Content -Raw $formats).Replace("priority = 3;", "priority = 5;") | Set-Content -NoNewline $formats
    cmake -S "$work\src" -B "$work\build" -DNRI_STATIC_LIBRARY=ON -DNRI_ENABLE_NVTX_SUPPORT=OFF -DNRI_ENABLE_NONE_SUPPORT=OFF -DNRI_ENABLE_WGPU_SUPPORT=OFF -DNRI_ENABLE_D3D11_SUPPORT=OFF -DNRI_ENABLE_D3D12_SUPPORT=OFF; Stop-OnFailure "cmake for NRI"
    cmake --build "$work\build" --config Release --parallel; Stop-OnFailure "building NRI"
    New-Item -ItemType Directory -Force -Path "$to\lib", "$to\include\Extensions" | Out-Null
    Copy-Item "$work\src\Include\*.h" "$to\include"
    Copy-Item "$work\src\Include\Extensions\*.h" "$to\include\Extensions"
    Copy-Item "$work\src\LICENSE.txt" $to
    Get-ChildItem -Recurse -Path "$work\src\_Bin", "$work\build" -Filter "NRI*.lib" | Copy-Item -Destination "$to\lib"
}

function Build-Sdl {
    $to = "$root\packages\window\vendor\sdl"
    if (Test-Path -LiteralPath "$to\lib\SDL3-static.lib") { return }
    $work = New-WorkFolder
    git -c advice.detachedHead=false clone -q --depth 1 -b $sdlVersion https://github.com/libsdl-org/SDL.git "$work\src"; Stop-OnFailure "fetching SDL"
    $without = "GPU", "RENDER", "CAMERA", "HAPTIC", "SENSOR", "DIALOG", "OPENGL", "OPENGLES", "VULKAN" | ForEach-Object { "-DSDL_$_=OFF" }
    cmake -S "$work\src" -B "$work\build" -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF @without; Stop-OnFailure "cmake for SDL"
    cmake --build "$work\build" --config Release --parallel; Stop-OnFailure "building SDL"
    New-Item -ItemType Directory -Force -Path "$to\lib", "$to\include\SDL3" | Out-Null
    Copy-Item "$work\src\include\SDL3\*.h" "$to\include\SDL3"
    Copy-Item "$work\src\LICENSE.txt" $to
    Copy-Item "$work\build\Release\SDL3-static.lib" "$to\lib"
}

function Install-All {
    New-Item -ItemType Directory -Force -Path $tools | Out-Null
    Set-Tools
    $needed = if ($Name -eq "blood") { "git", "clang", "lld-link" } else { "git", "cmake", "clang", "lld-link" }
    $missing = $needed | Where-Object { -not (Test-Command $_) }
    if ($missing) { throw "Install first: $($missing -join ', '). The top of this script names the packages." }
    if (-not (Test-Command "blood")) {
        Get-Checked "https://raw.githubusercontent.com/anomalyco/blood/v$bloodVersion/tools/install/install.ps1" "68054b2c7d02595580bd62ad697130fba586b082cade2b52a941c9aac8bab69a" "$tools\install-blood.ps1"
        & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File "$tools\install-blood.ps1" -Version $bloodVersion; Stop-OnFailure "installing Blood"
        Set-Tools
    }
    if (-not (Test-Command "glslang")) {
        Get-Checked "https://github.com/KhronosGroup/glslang/releases/download/$glslangVersion/glslang-$glslangVersion-windows-x86_64-release.zip" "33ac52645145fe2f31f4d7bd451d9b5b8843a38d43efb8945aab49cc9fe28ae1" "$tools\glslang.zip"
        Expand-Archive -LiteralPath "$tools\glslang.zip" -DestinationPath "$tools\glslang" -Force
        Set-Tools
    }
    blood pkg fetch; Stop-OnFailure "fetching the packages of Blood"
    if ($Name -eq "blood") { return }
    Build-Nri
    Build-Sdl
    Write-Host "Ready. Try: tools\bloodbit.ps1 run cube"
}

function Build-Program {
    if ($Name -eq "") { throw "Give the name of an example." }
    New-Item -ItemType Directory -Force -Path "dist" | Out-Null
    $speed = if ($Release) { "--release" } else { "--dev" }
    blood build "$Name.main" $speed -o "dist\$Name.exe"; Stop-OnFailure "building $Name"
}

function Build-Newer([string]$package, [string[]]$from, [string]$to) {
    $newest = $from | ForEach-Object { Get-ChildItem -Recurse -File "$root\packages\$_" } | Sort-Object LastWriteTime | Select-Object -Last 1
    if ((Test-Path -LiteralPath $to) -and $newest.LastWriteTime -le (Get-Item -LiteralPath $to).LastWriteTime) { return }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null
    Push-Location $root
    try { blood build $package --release -o $to | Write-Host; Stop-OnFailure "building $package" } finally { Pop-Location }
}

function Start-Assets([string[]]$words) {
    $reader = "$tools\reader\build\bloodbit-read.exe"
    $git = Split-Path -Parent (Get-Command git).Source
    while ($git -and -not (Test-Path -LiteralPath "$git\bin\sh.exe")) { $git = Split-Path -Parent $git }
    if (-not $git) { throw "The sh.exe of Git for Windows is missing. Install first: winget install Git.Git" }
    & "$git\bin\sh.exe" "$root\tools\reader.sh" | Write-Host; Stop-OnFailure "getting the reader"
    Build-Newer "bring.main" @("bring", "assets", "stage") "$root\dist\bring.exe"
    if (Test-Path "$root\packages\gpu\vendor\*") { Build-Newer "look.main" @("look", "render", "engine", "bloodbit") "$root\dist\look.exe" }
    $env:BLOODBIT_HOME = $root
    $env:BLOODBIT_READER = $reader
    $env:BLOODBIT_LOOK = "$root\dist\look.exe"
    Push-Location $from
    try { & "$root\dist\bring.exe" @words } finally { Pop-Location }
}

function Start-Bit([string[]]$words) {
    if ($words.Count -gt 0 -and $words[0] -in "add", "search", "credits", "licences") { Start-Assets $words; return }
    $bit = "$tools\bit.exe"
    $newest = Get-ChildItem -Recurse -File "$root\packages\bit" | Sort-Object LastWriteTime | Select-Object -Last 1
    if (-not (Test-Path -LiteralPath $bit) -or $newest.LastWriteTime -gt (Get-Item -LiteralPath $bit).LastWriteTime) {
        Push-Location $root
        try { blood build bit.main --release -o $bit | Write-Host; Stop-OnFailure "building the command" } finally { Pop-Location }
    }
    $inside = $words.Count -gt 0 -and $words[0] -in "api", "sizes", "together", "site"
    if ($inside) { Push-Location $root }
    try { & $bit @words } finally { if ($inside) { Pop-Location } }
}

function Copy-CRuntime([string]$to) {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    $studio = & $vswhere -latest -products * -property installationPath
    $crt = Get-ChildItem -Path "$studio\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" | Sort-Object FullName | Select-Object -Last 1
    foreach ($file in "vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll") { Copy-Item (Join-Path $crt.FullName $file) $to }
}

# $env:STEAMWORKS, the folder of the unpacked SDK of Steam, puts its library beside the program. $env:SIGN, the thumbprint of a certificate, signs the program with signtool.
# In a game of your own, call it from the folder of the game: bloodbit\tools\bloodbit.ps1 pack game
function Build-Finished {
    if ($Name -eq "") { throw "Give the name of the package with the game." }
    $to = Join-Path $PWD "dist\$Name-windows"
    if (Test-Path -LiteralPath $to) { Remove-Item -Recurse -LiteralPath $to }
    New-Item -ItemType Directory -Force -Path "$to\engine\render", "$to\engine\engine" | Out-Null
    blood build "$Name.main" --release -o "$to\$Name.exe"; Stop-OnFailure "building $Name"
    Copy-Item -Recurse "$root\packages\render\shaders" "$to\engine\render"
    Copy-Item -Recurse "$root\packages\engine\theme" "$to\engine\engine"
    Copy-Item "$root\LICENSE" "$to\LICENSE-bloodbit.txt"
    Copy-Item "$root\THIRD_PARTY.md" $to
    if (Test-Path "assets") { Copy-Item -Recurse "assets" $to }
    if (Test-Path "examples\$Name") {
        New-Item -ItemType Directory -Force -Path "$to\examples\$Name" | Out-Null
        Get-ChildItem -File "examples\$Name" | Where-Object Extension -ne ".blood" | Copy-Item -Destination "$to\examples\$Name"
    }
    Copy-CRuntime $to
    $env:BLOODBIT_SHADERS = "$to\shaders"
    & "$to\$Name.exe"; Stop-OnFailure "compiling the shaders"
    $env:BLOODBIT_SHADERS = $null
    if ($env:STEAMWORKS) { Copy-Item "$env:STEAMWORKS\redistributable_bin\win64\steam_api64.dll" $to }
    if ($env:SIGN) {
        signtool sign /sha1 $env:SIGN /fd SHA256 /tr http://timestamp.digicert.com /td SHA256 "$to\$Name.exe"; Stop-OnFailure "signing $Name.exe"
    }
    Write-Host "The game is in $to"
}

if ($Do -eq "setup" -or $Do -eq "check" -or -not (Test-Path "workspace.blood")) { Push-Location $root } else { Push-Location $PWD }
try {
    Set-Tools
    switch ($Do) {
        "setup" { Install-All }
        "build" { Build-Program }
        "run" { Build-Program; if (-not $env:BLOODBIT_METER) { $env:BLOODBIT_METER = "1" }; & ".\dist\$Name.exe"; exit $LASTEXITCODE }
        "bit" { Start-Bit @(@($Name) + $Steps | Where-Object { $_ -ne "" }); exit $LASTEXITCODE }
        "pack" { Build-Finished }
        "check" {
            Start-Bit "api", "--check"; Stop-OnFailure "tools/bit api --check"
            Start-Bit "sizes"; Stop-OnFailure "tools/bit sizes"
            blood check; Stop-OnFailure "blood check"
            blood test --release; Stop-OnFailure "blood test"
            blood lint; Stop-OnFailure "blood lint"
        }
    }
} finally { Pop-Location }
