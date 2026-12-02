param(
 [ValidateSet(9600,19200)][int]$Baud=19200,
 [ValidateSet('USB','DIN')][string]$Output='USB',
 [string]$TinyUsbPath="$env:USERPROFILE\.pico-sdk\tinyusb-midi",
 [switch]$Clean
)
$ErrorActionPreference='Stop'
. "$env:USERPROFILE\.pico-sdk\picorc.ps1"
$env:PICO_SDK_PATH="$env:USERPROFILE\.pico-sdk\sdk\2.3.0"
$ArgsList=@('-S',$PSScriptRoot,'-G','Ninja','-DPICO_BOARD=pico2','-DCMAKE_BUILD_TYPE=Release',"-DPICO_SDK_PATH=$env:PICO_SDK_PATH","-DSERIAL_BAUD=$Baud","-DMIDI_OUTPUT=$Output")
if($Output -eq 'DIN'){
 $Name='PICODIN'
 $Build=Join-Path $PSScriptRoot "build-din-$Baud"
} else {
 $Name='PICONATIVE'
 $Resolved=(Resolve-Path $TinyUsbPath).Path
 if(!(Test-Path (Join-Path $Resolved 'src\class\midi\midi_host.h'))){throw 'TinyUSB MIDI host header missing'}
 $env:PICO_TINYUSB_PATH=$Resolved
 $Default=Join-Path $env:USERPROFILE '.pico-sdk\tinyusb-midi'
 if($Resolved -eq $Default){$Build=Join-Path $PSScriptRoot "build-$Baud"}
 else {
  $Tag=(git -C $Resolved rev-parse --short HEAD)
  if($LASTEXITCODE -ne 0){throw 'Cannot identify TinyUSB checkout'}
  $Build=Join-Path $PSScriptRoot "build-usb-$Tag-$Baud"
 }
 $ArgsList += "-DPICO_TINYUSB_PATH=$Resolved"
 git -C $Resolved rev-parse HEAD
}
if($Clean -and (Test-Path $Build)){Remove-Item $Build -Recurse -Force}
cmake @ArgsList -B $Build
if($LASTEXITCODE -ne 0){throw 'Configure failed'}
cmake --build $Build --parallel
if($LASTEXITCODE -ne 0){throw 'Compile failed'}
Get-Item (Join-Path $Build "$Name.uf2")
Get-FileHash (Join-Path $Build "$Name.uf2")
