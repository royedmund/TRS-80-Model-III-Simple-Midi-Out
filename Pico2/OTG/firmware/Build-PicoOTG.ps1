param(
 [ValidateSet('Test','Player','Visual','Both')][string]$Target='Both',
 [ValidateSet(9600,19200)][int]$Baud=19200,
 [switch]$Clean
)
$ErrorActionPreference='Stop'
. "$env:USERPROFILE\.pico-sdk\picorc.ps1"
$env:PICO_SDK_PATH="$env:USERPROFILE\.pico-sdk\sdk\2.3.0"
$Build=Join-Path $PSScriptRoot "build-$Baud"
if($Clean -and (Test-Path $Build)){Remove-Item $Build -Recurse -Force}
cmake -S $PSScriptRoot -B $Build -G Ninja -DPICO_BOARD=pico2 -DCMAKE_BUILD_TYPE=Release "-DPICO_SDK_PATH=$env:PICO_SDK_PATH" "-DSERIAL_BAUD=$Baud"
if($LASTEXITCODE -ne 0){throw 'Configure failed'}
$Names=switch($Target){'Test'{'PICOOTGTEST'} 'Player'{'PICOOTG'} 'Visual'{'PICOOTGV'} 'Both'{'PICOOTGTEST';'PICOOTG'}}
foreach($Name in $Names){
 cmake --build $Build --target $Name --parallel
 if($LASTEXITCODE -ne 0){throw "Compile failed: $Name"}
 Get-Item (Join-Path $Build "$Name.uf2")
 Get-FileHash (Join-Path $Build "$Name.uf2")
}
