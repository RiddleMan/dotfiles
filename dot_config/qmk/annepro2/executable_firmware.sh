#!/usr/bin/env bash

set -euo pipefail

QMK_COMMIT=8c04f471f6ddb0aefb06230c090d297ef00cfdda
SHINE_COMMIT=0bcaf1c0cbd16ef89f9eade110d267980603f3cd
TOOLS_COMMIT=a13b82c362e928f4f867cb47d3644e07768b40a8
QMK_CLI_VERSION=1.2.0
TOOLCHAIN_URL=https://github.com/qmk/qmk_toolchains/releases/download/v15.2.0-1/qmk_toolchains-gcc15.2.0-host_macosARM64.tar.zst
TOOLCHAIN_SHA256=e0be63992dc2fd87d8a0fa03e2e27e37f889dcbac41dc9096764f44601fdb63a

# Must match on both chips, or the lights stop working. At the default 115200
# keys flash randomly on the C18: https://github.com/qmk/qmk_firmware/issues/23900
LED_BAUD=57600

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
CACHE=${ANNEPRO2_CACHE:-$HOME/.cache/annepro2}
QMK=$CACHE/qmk_firmware-$QMK_COMMIT
SHINE=$CACHE/shine-$SHINE_COMMIT
TOOLS=$CACHE/tools-$TOOLS_COMMIT
TOOLCHAIN=$CACHE/toolchain-$TOOLCHAIN_SHA256
VENV=$CACHE/qmk-cli-$QMK_CLI_VERSION

die() {
  echo "error: $*" >&2
  exit 1
}

usage() {
  cat <<EOF
Usage: $(basename "$0") <command>

  build           compile the keymap
  flash           compile the keymap and flash it
  flash-lighting  compile the lighting firmware and flash it
EOF
}

fetch_source() {
  local url=$1 commit=$2 dir=$3
  shift 3
  [[ -e $dir/.ready ]] && return
  rm -rf "$dir"
  git init -q "$dir"
  git -C "$dir" fetch -q --depth 1 "$url" "$commit"
  git -C "$dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
  if (($#)); then
    git -C "$dir" submodule --quiet update --init --depth 1 --jobs 4 "$@"
  fi
  touch "$dir/.ready"
}

setup_toolchain() {
  if [[ ! -e $TOOLCHAIN/.ready ]]; then
    rm -rf "$TOOLCHAIN"
    mkdir -p "$TOOLCHAIN"
    curl -fsSL -o "$TOOLCHAIN/toolchain.tar.zst" "$TOOLCHAIN_URL"
    echo "$TOOLCHAIN_SHA256  $TOOLCHAIN/toolchain.tar.zst" | shasum -a 256 -c - >/dev/null || die "compiler checksum mismatch"
    tar -xf "$TOOLCHAIN/toolchain.tar.zst" -C "$TOOLCHAIN" --strip-components 1
    rm "$TOOLCHAIN/toolchain.tar.zst"
    touch "$TOOLCHAIN/.ready"
  fi
  export PATH="$TOOLCHAIN/bin:$PATH"
}

build_keymap() {
  fetch_source https://github.com/qmk/qmk_firmware.git "$QMK_COMMIT" "$QMK" \
    lib/chibios lib/chibios-contrib lib/printf lib/lufa lib/vusb lib/pico-sdk
  setup_toolchain
  if [[ ! -x $VENV/bin/qmk ]]; then
    python3 -m venv "$VENV"
    "$VENV/bin/pip" install -q "qmk==$QMK_CLI_VERSION"
  fi

  sed -i '' -E "s/(define LED_UART_BAUD_RATE) [0-9]+/\1 $LED_BAUD/" "$QMK/keyboards/annepro2/annepro2.c"
  mkdir -p "$QMK/keyboards/annepro2/keymaps/mac"
  cp "$HERE/keymap.c" "$QMK/keyboards/annepro2/keymaps/mac/"
  PATH="$VENV/bin:$PATH" QMK_HOME=$QMK SKIP_GIT=yes \
    make -C "$QMK" -j"$(sysctl -n hw.ncpu)" annepro2/c18:mac
  cp "$QMK/annepro2_c18_mac.bin" "$CACHE/"
  echo "Built $CACHE/annepro2_c18_mac.bin"
}

build_lighting() {
  fetch_source https://github.com/OpenAnnePro/AnnePro2-Shine.git "$SHINE_COMMIT" "$SHINE" \
    lib/chibios lib/chibios-contrib
  setup_toolchain
  sed -i '' -E "s/(usart1Config = \{\.speed =) [0-9]+/\1 $LED_BAUD/" "$SHINE/main.c"
  make -C "$SHINE" -j"$(sysctl -n hw.ncpu)" C18
  cp "$SHINE/build/annepro2-shine-C18.bin" "$CACHE/"
  echo "Built $CACHE/annepro2-shine-C18.bin"
}

flash() {
  local target=$1 file=$2 log=$CACHE/flash-$1.log usb replies accepted

  fetch_source https://github.com/OpenAnnePro/AnnePro2-Tools.git "$TOOLS_COMMIT" "$TOOLS"
  cargo build -q --release --manifest-path "$TOOLS/Cargo.toml"

  if pgrep -xq ObinsKit; then
    die "quit ObinsKit first, it uses the same connection"
  fi
  usb=$(ioreg -p IOUSB -l -w0)
  [[ $usb == *'"USB-HID IAP"'* && $usb == *'"idProduct" = 32777'* ]] ||
    die "no C18 in update mode: unplug it, then hold the top-left key while plugging it back in"

  "$TOOLS/target/release/annepro2_tools" --boot -t "$target" "$file" >"$log" 2>&1 || die "flashing failed, see $log"

  # The tool reports success even when the keyboard rejects a write.
  replies=$(grep -c '^0000:' "$log" || true)
  accepted=$(grep -cE '^0000: +7b 10 1[34] 10  03 00 00 7d  02 (31|32|43) 00 ' "$log" || true)
  if ((replies == 0 || replies != accepted)) || grep -qE 'WARNING|^err|Flash error' "$log"; then
    die "the keyboard rejected some writes, flash again before using it, see $log"
  fi
  echo "Flashed $(basename "$file")"
}

case ${1:-} in
build)
  build_keymap
  ;;
flash)
  build_keymap
  flash main "$CACHE/annepro2_c18_mac.bin"
  ;;
flash-lighting)
  build_lighting
  flash led "$CACHE/annepro2-shine-C18.bin"
  ;;
*)
  usage
  exit 1
  ;;
esac
