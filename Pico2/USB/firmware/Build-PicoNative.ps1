param([ValidateSet(9600,19200)][int]$Baud=19200)
$ErrorActionPreference='Stop'
. "$env:USERPROFILE\.pico-sdk\picorc.ps1"
$env:PICO_SDK_PATH="$env:USERPROFILE\.pico-sdk\sdk\2.3.0"
$env:PICO_TINYUSB_PATH="$env:USERPROFILE\.pico-sdk\tinyusb-midi"
$Build=Join-Path $PSScriptRoot "build-$Baud"
cmake -S $PSScriptRoot -B $Build -G Ninja -DPICO_BOARD=pico2 -DCMAKE_BUILD_TYPE=Release "-DPICO_SDK_PATH=$env:PICO_SDK_PATH" "-DPICO_TINYUSB_PATH=$env:PICO_TINYUSB_PATH" "-DSERIAL_BAUD=$Baud"
if($LASTEXITCODE -ne 0){throw 'Configure failed'}
cmake --build $Build --parallel
if($LASTEXITCODE -ne 0){throw 'Compile failed'}
Get-Item (Join-Path $Build 'PICONATIVE.uf2')
Get-FileHash (Join-Path $Build 'PICONATIVE.uf2')
