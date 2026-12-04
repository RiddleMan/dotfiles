#!/usr/bin/env bash
#
# apply_lut.sh — Apply a DJI Mini 5 Pro LUT (.cube) to every MP4 in a directory.
#
# The Mini 5 Pro records in D-Log M. Download DJI's official
# "D-Log M to Rec.709" .cube LUT from https://www.dji.com/downloads/products/mini-5-pro
# (or use any .cube you like) and pass it via -l.
#
# Usage:
#   ./apply_lut.sh -l LUT.cube [-d ./clips] [-o ./graded] [-e vt] [-q 55] [-p slow]
#
# Options:
#   -l  Path to the .cube LUT file (required)
#   -d  Input directory with .mp4 files (default: current directory)
#   -o  Output directory (default: <input>/graded)
#   -e  Encoder: vt (h264_videotoolbox, hardware/fast, DEFAULT on Apple Silicon),
#               hevc (hevc_videotoolbox, hardware, smaller files),
#               prores (prores_videotoolbox, editing intermediate),
#               x264 (libx264, CPU, best compression/slowest)
#   -q  Quality. VideoToolbox: -q:v 1-100 (higher = better, default 55).
#               x264/prores ignore this differently (x264 uses it as CRF, default 18).
#   -p  x264 preset only (default: slow)
#   -h  Show this help

set -euo pipefail

LUT=""
IN_DIR="."
OUT_DIR=""
ENCODER="hevc"
QUALITY=""
PRESET="slow"

usage() {
  sed -n '2,27p' "$0"
  exit "${1:-0}"
}

while getopts "l:d:o:e:q:p:h" opt; do
  case "$opt" in
  l) LUT="$OPTARG" ;;
  d) IN_DIR="$OPTARG" ;;
  o) OUT_DIR="$OPTARG" ;;
  e) ENCODER="$OPTARG" ;;
  q) QUALITY="$OPTARG" ;;
  p) PRESET="$OPTARG" ;;
  h) usage 0 ;;
  *) usage 1 ;;
  esac
done

[[ -z "$LUT" ]] && {
  echo "Error: -l LUT file is required." >&2
  usage 1
}
[[ ! -f "$LUT" ]] && {
  echo "Error: LUT not found: $LUT" >&2
  exit 1
}
[[ ! -d "$IN_DIR" ]] && {
  echo "Error: input dir not found: $IN_DIR" >&2
  exit 1
}
command -v ffmpeg >/dev/null || {
  echo "Error: ffmpeg not installed (brew install ffmpeg)." >&2
  exit 1
}

OUT_DIR="${OUT_DIR:-$IN_DIR/graded}"
mkdir -p "$OUT_DIR"

# Build encoder-specific ffmpeg args. Hardware decode (-hwaccel videotoolbox)
# speeds up decode; lut3d runs on CPU; encode goes to the media engine.
HWACCEL=()
case "$ENCODER" in
vt)
  HWACCEL=(-hwaccel videotoolbox)
  ENC_ARGS=(-c:v h264_videotoolbox -q:v "${QUALITY:-55}" -pix_fmt yuv420p)
  ;;
hevc)
  HWACCEL=(-hwaccel videotoolbox)
  ENC_ARGS=(-c:v hevc_videotoolbox -q:v "${QUALITY:-55}" -tag:v hvc1 -pix_fmt yuv420p)
  ;;
prores)
  HWACCEL=(-hwaccel videotoolbox)
  # profile 3 = ProRes 422 HQ
  ENC_ARGS=(-c:v prores_videotoolbox -profile:v 3)
  ;;
x264)
  ENC_ARGS=(-c:v libx264 -preset "$PRESET" -crf "${QUALITY:-18}" -pix_fmt yuv420p)
  ;;
*)
  echo "Error: unknown encoder '$ENCODER' (use vt, hevc, prores, or x264)." >&2
  exit 1
  ;;
esac

# ffmpeg's lut3d filter needs the path escaped (colons, spaces).
LUT_ESC=$(printf '%s' "$LUT" | sed -e 's/\\/\\\\/g' -e 's/:/\\:/g' -e "s/'/\\\\'/g")

shopt -s nullglob nocaseglob
files=("$IN_DIR"/*.mp4)
shopt -u nocaseglob

((${#files[@]} == 0)) && {
  echo "No .mp4 files found in $IN_DIR" >&2
  exit 0
}

echo "LUT:     $LUT"
echo "Encoder: $ENCODER"
echo "Input:   $IN_DIR (${#files[@]} file(s))"
echo "Output:  $OUT_DIR"
echo

ext="mp4"
[[ "$ENCODER" == "prores" ]] && ext="mov"

for f in "${files[@]}"; do
  base=$(basename "$f")
  out="$OUT_DIR/${base%.*}_graded.${ext}"
  if [[ -e "$out" ]]; then
    echo "Skip (exists): $out"
    continue
  fi
  echo "Grading: $base"
  ffmpeg -hide_banner -loglevel error -stats "${HWACCEL[@]}" -i "$f" \
    -map_metadata 0 \
    -vf "lut3d='${LUT_ESC}'" \
    "${ENC_ARGS[@]}" \
    -c:a copy -movflags +faststart+use_metadata_tags \
    "$out"

  # Preserve filesystem timestamps (Finder/Photos "Created" & "Modified" dates).
  touch -r "$f" "$out" # access + modification time
  if command -v SetFile >/dev/null && command -v GetFileInfo >/dev/null; then
    SetFile -d "$(GetFileInfo -d "$f")" "$out" # creation date (birthtime)
  fi

  echo "  -> $out"
done

echo
echo "Done. Graded files in: $OUT_DIR"
