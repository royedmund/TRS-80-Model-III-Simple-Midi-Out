# Native Windows build wrapper. Install tools first; see WINDOWS11.md.
[CmdletBinding()]
param(
 [string]$SdkPath = $env:PICO_SDK_PATH,
 [string]$ToolchainPath = $env:PICO_TOOLCHAIN_PATH,
 [string]$PicotoolDir = $env:picotool_DIR
)
$ErrorActionPreference = 'Stop'
function Run-Checked {
 param([string]$Exe, [string[]]$Arguments)
 & $Exe @Arguments
 if ($LASTEXITCODE -ne 0) { throw "$Exe failed: $LASTEXITCODE" }
}
if (-not $SdkPath -or -not (Test-Path (Join-Path $SdkPath 'external/pico_sdk_import.cmake'))) {
 throw 'Set -SdkPath to the Pico SDK 2.2.0 root with submodules.'
}
$SdkPath = (Resolve-Path $SdkPath).Path
if ($ToolchainPath) {
 $ToolchainPath = (Resolve-Path $ToolchainPath).Path
 $env:PATH = "$(Join-Path $ToolchainPath 'bin');$env:PATH"
}
foreach ($tool in @('cmake','ninja','arm-none-eabi-gcc','arm-none-eabi-g++','git')) {
 if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "Missing $tool on PATH. See WINDOWS11.md." }
}
$build = Join-Path $PSScriptRoot 'build-win'
$configure = @('-S',$PSScriptRoot,'-B',$build,'-G','Ninja','-DPICO_BOARD=pico2','-DCMAKE_BUILD_TYPE=Release',"-DPICO_SDK_PATH=$SdkPath")
if ($ToolchainPath) { $configure += "-DPICO_TOOLCHAIN_PATH=$ToolchainPath" }
if ($PicotoolDir) {
 if (-not (Test-Path $PicotoolDir)) { throw 'PicotoolDir does not exist.' }
 $configure += "-Dpicotool_DIR=$PicotoolDir"
}
Run-Checked -Exe cmake -Arguments $configure
Run-Checked -Exe cmake -Arguments @('--build',$build,'--parallel')
foreach ($name in @('picomidi_native_9600.uf2','picomidi_native_19200.uf2','gmidi_pico2_9600.uf2','gmidi_pico2_19200.uf2')) {
 $f = Join-Path $build $name
 if (-not (Test-Path $f)) { throw "Missing $f" }
 $info = Get-Item $f
 if ($info.Length -eq 0 -or $info.Length % 512 -ne 0) { throw "Invalid UF2 length: $f" }
 Get-FileHash -Algorithm SHA256 $f | Format-List
}
Write-Host "Firmware built in $build. Match baud and player before flashing."
