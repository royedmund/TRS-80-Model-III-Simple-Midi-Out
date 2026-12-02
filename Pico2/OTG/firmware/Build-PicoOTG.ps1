param([switch]$Clean)
$ErrorActionPreference='Stop'
. "$env:USERPROFILE\.pico-sdk\picorc.ps1"
$env:PICO_SDK_PATH="$env:USERPROFILE\.pico-sdk\sdk\2.3.0"
$Build=Join-Path $PSScriptRoot 'build'
if($Clean -and (Test-Path $Build)){Remove-Item $Build -Recurse -Force}
cmake -S $PSScriptRoot -B $Build -G Ninja -DPICO_BOARD=pico2 -DCMAKE_BUILD_TYPE=Release "-DPICO_SDK_PATH=$env:PICO_SDK_PATH"
if($LASTEXITCODE -ne 0){throw 'Configure failed'}
cmake --build $Build --parallel
if($LASTEXITCODE -ne 0){throw 'Compile failed'}
Get-Item (Join-Path $Build 'PICOOTGTEST.uf2')
Get-FileHash (Join-Path $Build 'PICOOTGTEST.uf2')
