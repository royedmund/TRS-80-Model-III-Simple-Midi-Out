#!/usr/bin/env bash
# Build all four RP2350 Arm UF2 targets on Ubuntu/Debian or WSL2.
# Install dependencies and SDK 2.2.0 first; see LINUX.md.
set -euo pipefail

src="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
sdk="${1:-${PICO_SDK_PATH:-$HOME/pico-projects/pico-sdk}}"
build="${BUILD_DIR:-$src/build-linux}"
jobs="${JOBS:-2}"

for tool in cmake ninja git gcc g++ arm-none-eabi-gcc arm-none-eabi-g++ python3 sha256sum; do
    command -v "$tool" >/dev/null || { echo "Missing tool: $tool (see LINUX.md)" >&2; exit 1; }
done
if [[ ! -f "$sdk/external/pico_sdk_import.cmake" ]]; then
    echo "SDK root not found: $sdk. Pass the Pico SDK directory as argument 1." >&2
    exit 1
fi
sdk="$(cd -- "$sdk" && pwd)"
# Pico SDK provides the Arm default for the pico2 board; use a fresh
# build directory if changing SDK, board or compiler.
cmake -S "$src" -B "$build" -G Ninja \
    -DPICO_BOARD=pico2 -DPICO_SDK_PATH="$sdk" -DCMAKE_BUILD_TYPE=Release
cmake --build "$build" --parallel "$jobs"

# Check the exact expected names and basic UF2 block structure.
# Full RP2350 family/sequence validation is performed by GitHub Actions.
files=(picomidi_native_9600.uf2 picomidi_native_19200.uf2 gmidi_pico2_9600.uf2 gmidi_pico2_19200.uf2)
(
    cd -- "$build"
    python3 - "${files[@]}" <<'PY'
import pathlib, struct, sys
for name in sys.argv[1:]:
    data = pathlib.Path(name).read_bytes()
    if not data or len(data) % 512:
        raise SystemExit(f"Invalid UF2 length: {name}")
    for i in range(0, len(data), 512):
        if struct.unpack_from("<II", data, i) != (0x0A324655, 0x9E5D5157) or struct.unpack_from("<I", data, i+508)[0] != 0x0AB16F30:
            raise SystemExit(f"Invalid UF2 magic: {name}, block {i//512}")
    print(f"{name}: {len(data)} bytes")
PY
    sha256sum "${files[@]}" > SHA256SUMS.txt
    sha256sum -c SHA256SUMS.txt
)
printf 'UF2 output: %s\n' "$build"
