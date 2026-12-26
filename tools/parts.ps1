# Builds the two C libraries for Windows into packages\*\vendor. `tools\bloodbit.ps1 setup` loads it when there are no ready ones; tools/ready.sh counts this file as their source.
$nriVersion = "v192"
$sdlVersion = "release-3.4.20"

function New-WorkFolder {
    $folder = Join-Path ([IO.Path]::GetTempPath()) ("bloodbit-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Path $folder | Out-Null
    $folder
}

function Build-Nri {
    $to = "$root\packages\gpu\vendor\nri"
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
