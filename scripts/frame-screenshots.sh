#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

CONVERT_BIN="${CONVERT_BIN:-/usr/bin/convert}"
IDENTIFY_BIN="${IDENTIFY_BIN:-/usr/bin/identify}"

INPUT_DIR="${INPUT_DIR:-${REPO_ROOT}/.local/screenshots/raw}"
OUTPUT_DIR="${OUTPUT_DIR:-${REPO_ROOT}/.local/screenshots/framed}"
DEVICES_CSV="${DEVICES_CSV:-iphone,ipad}"
LOCALES_CSV="${LOCALES_CSV:-en-US,ja,es-MX,es-ES,de-DE,fr-FR}"

SCREENS=("01_read" "02_quiz" "03_packs" "04_trace" "05_paywall")

usage() {
  cat <<'EOF'
Usage: frame-screenshots.sh [options]

Frame raw App Store simulator screenshots with localized headlines and
exact Apple App Store Connect canvas dimensions.

Options:
  --input-dir <dir>   Input directory (default: <repo>/.local/screenshots/raw)
  --output-dir <dir>  Output directory (default: <repo>/.local/screenshots/framed)
  --devices <csv>     Comma-separated devices: iphone,ipad (default: iphone,ipad)
  --locales <csv>     Comma-separated locales (default: en-US,ja,es-MX,es-ES,de-DE,fr-FR)
  -h, --help          Show this help message and exit

Environment overrides:
  INPUT_DIR           Override default input directory
  OUTPUT_DIR          Override default output directory
  DEVICES_CSV         Override default devices CSV
  LOCALES_CSV         Override default locales CSV
  CONVERT_BIN         Path to ImageMagick convert (default: /usr/bin/convert)
  IDENTIFY_BIN        Path to ImageMagick identify (default: /usr/bin/identify)
EOF
}

require_arg() {
  local flag="$1"
  local value="${2:-}"
  if [[ -z "${value}" || "${value}" == -* ]]; then
    echo "Error: ${flag} requires a non-empty value." >&2
    exit 2
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --input-dir)
      require_arg "$1" "${2:-}"
      INPUT_DIR="$2"
      shift 2
      ;;
    --output-dir)
      require_arg "$1" "${2:-}"
      OUTPUT_DIR="$2"
      shift 2
      ;;
    --devices)
      require_arg "$1" "${2:-}"
      DEVICES_CSV="$2"
      shift 2
      ;;
    --locales)
      require_arg "$1" "${2:-}"
      LOCALES_CSV="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: Unknown option '$1'. Run with --help for usage." >&2
      exit 2
      ;;
  esac
done

if [[ ! -x "${CONVERT_BIN}" ]]; then
  echo "Error: ImageMagick convert not found or not executable at '${CONVERT_BIN}'." >&2
  exit 1
fi

if [[ ! -x "${IDENTIFY_BIN}" ]]; then
  echo "Error: ImageMagick identify not found or not executable at '${IDENTIFY_BIN}'." >&2
  exit 1
fi

IFS=',' read -r -a DEVICES <<< "${DEVICES_CSV}"
IFS=',' read -r -a LOCALES <<< "${LOCALES_CSV}"

if [[ ${#DEVICES[@]} -eq 0 || ${#LOCALES[@]} -eq 0 ]]; then
  echo "Error: --devices and --locales must each contain at least one item." >&2
  exit 2
fi

for device in "${DEVICES[@]}"; do
  case "${device}" in
    iphone|ipad) ;;
    *)
      echo "Error: Unsupported device '${device}'. Supported: iphone, ipad." >&2
      exit 2
      ;;
  esac
done

for locale in "${LOCALES[@]}"; do
  case "${locale}" in
    en-US|ja|es-MX|es-ES|de-DE|fr-FR) ;;
    *)
      echo "Error: Unsupported locale '${locale}'. Supported: en-US, ja, es-MX, es-ES, de-DE, fr-FR." >&2
      exit 2
      ;;
  esac
done

get_font() {
  local locale="$1"
  if [[ "${locale}" == "ja" ]]; then
    printf '%s' "Droid-Sans-Fallback"
  else
    printf '%s' "DejaVu-Sans-Bold"
  fi
}

get_headline() {
  local locale="$1"
  local screen="$2"
  case "${locale}:${screen}" in
    en-US:01_read)    printf 'Read Hangul in\n5 Min a Day' ;;
    en-US:02_quiz)    printf 'Hear & Quiz Real\nPronunciation' ;;
    en-US:03_packs)   printf 'Master Batchim &\nK-Drama Words' ;;
    en-US:04_trace)   printf 'Trace Characters\nOn-Screen' ;;
    en-US:05_paywall) printf 'Free Core &\nLifetime Option' ;;

    ja:01_read)    printf '1日5分で\nハングルが読める' ;;
    ja:02_quiz)    printf '発音を聞いて\nクイズで定着' ;;
    ja:03_packs)   printf 'パッチムや\n韓ドラ単語を網羅' ;;
    ja:04_trace)   printf '画面になぞって\n書いて覚える' ;;
    ja:05_paywall) printf '基本無料・\n買い切りも選べる' ;;

    es-MX:01_read)    printf 'Lee Hangul en\n5 Min al Día' ;;
    es-MX:02_quiz)    printf 'Escucha y Practica\nla Pronunciación' ;;
    es-MX:03_packs)   printf 'Domina Batchim y\nPalabras de K-Drama' ;;
    es-MX:04_trace)   printf 'Traza Cada Letra\nen Pantalla' ;;
    es-MX:05_paywall) printf 'Base Gratis y\nPago Único' ;;

    es-ES:01_read)    printf 'Lee Hangul en\n5 Min al Día' ;;
    es-ES:02_quiz)    printf 'Escucha y Domina\nla Pronunciación' ;;
    es-ES:03_packs)   printf 'Domina Batchim y\nVocabulario K-Pop' ;;
    es-ES:04_trace)   printf 'Traza Cada Letra\nen Pantalla' ;;
    es-ES:05_paywall) printf 'Base Gratis y\nPago Único' ;;

    de-DE:01_read)    printf 'Hangul in 5 Min.\npro Tag lesen' ;;
    de-DE:02_quiz)    printf 'Hören & echte\nAussprache üben' ;;
    de-DE:03_packs)   printf 'Batchim & K-Drama-\nWörter meistern' ;;
    de-DE:04_trace)   printf 'Zeichen direkt auf\ndem Display üben' ;;
    de-DE:05_paywall) printf 'Basis gratis &\nEinmalkauf-Option' ;;

    fr-FR:01_read)    printf 'Lisez le Hangul\nen 5 min par jour' ;;
    fr-FR:02_quiz)    printf 'Écoutez et testez\nla prononciation' ;;
    fr-FR:03_packs)   printf 'Maîtrisez Batchim\net mots K-Drama' ;;
    fr-FR:04_trace)   printf 'Tracez les lettres\nsur votre écran' ;;
    fr-FR:05_paywall) printf 'Base gratuite &\noption à vie' ;;

    *)
      echo "Error: Missing headline mapping for ${locale}:${screen}." >&2
      exit 1
      ;;
  esac
}

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

frame_one() {
  local device="$1"
  local locale="$2"
  local screen="$3"
  local input_path="$4"
  local output_path="$5"

  local canvas_w canvas_h radius
  local max_shot_w max_shot_h bottom_pad
  local pointsize interline pill_w pill_h pill_y text_y

  if [[ "${device}" == "iphone" ]]; then
    canvas_w=1284
    canvas_h=2778
    radius=48
    max_shot_w=1080
    max_shot_h=2060
    bottom_pad=72
    pointsize=76
    interline=18
    pill_w=120
    pill_h=10
    pill_y=92
    text_y=214
  else
    canvas_w=2064
    canvas_h=2752
    radius=36
    max_shot_w=1760
    max_shot_h=2040
    bottom_pad=72
    pointsize=92
    interline=22
    pill_w=160
    pill_h=12
    pill_y=88
    text_y=214
  fi

  local font headline
  font="$(get_font "${locale}")"
  headline="$(get_headline "${locale}" "${screen}")"

  local resized_png="${TMP_DIR}/resized.png"
  local rounded_png="${TMP_DIR}/rounded.png"
  local framed_shot_png="${TMP_DIR}/framed_shot.png"
  local bg_png="${TMP_DIR}/bg.png"

  # Resize raw screenshot within safe bounding box while preserving aspect ratio.
  "${CONVERT_BIN}" "${input_path}" -resize "${max_shot_w}x${max_shot_h}" "${resized_png}"

  local shot_dims shot_w shot_h
  shot_dims="$("${IDENTIFY_BIN}" -format "%w %h" "${resized_png}")"
  shot_w="${shot_dims%% *}"
  shot_h="${shot_dims##* }"

  # Apply rounded corner alpha mask.
  "${CONVERT_BIN}" "${resized_png}" \
    \( -size "${shot_w}x${shot_h}" xc:none -fill white \
       -draw "roundrectangle 0,0 $((shot_w - 1)),$((shot_h - 1)) ${radius},${radius}" \) \
    -alpha set -compose DstIn -composite "${rounded_png}"

  # Add subtle border (#D0D7E5) and soft drop shadow around the rounded screenshot.
  local border_w=$((shot_w + 4))
  local border_h=$((shot_h + 4))
  local border_r=$((radius + 2))
  "${CONVERT_BIN}" -size "${border_w}x${border_h}" xc:none \
    -fill "#D0D7E5" \
    -draw "roundrectangle 0,0 $((border_w - 1)),$((border_h - 1)) ${border_r},${border_r}" \
    "${rounded_png}" -geometry +2+2 -compose Over -composite \
    \( +clone -background "#1A2233" -shadow 24x20+0+18 \) \
    +swap -background none -layers merge +repage "${framed_shot_png}"

  local framed_dims framed_w framed_h
  framed_dims="$("${IDENTIFY_BIN}" -format "%w %h" "${framed_shot_png}")"
  framed_w="${framed_dims%% *}"
  framed_h="${framed_dims##* }"

  local pill_x0=$(( (canvas_w - pill_w) / 2 ))
  local pill_x1=$(( pill_x0 + pill_w ))
  local pill_y1=$(( pill_y + pill_h ))
  local pill_r=$(( pill_h / 2 ))

  # Build soft vertical gradient background, cobalt accent pill, and localized headline.
  "${CONVERT_BIN}" -size "${canvas_w}x${canvas_h}" "gradient:#FAF9F6-#E8EEFA" \
    -fill "#3454D1" \
    -draw "roundrectangle ${pill_x0},${pill_y} ${pill_x1},${pill_y1} ${pill_r},${pill_r}" \
    -gravity North \
    -font "${font}" \
    -pointsize "${pointsize}" \
    -interline-spacing "${interline}" \
    -fill "#1A2233" \
    -annotate "+0+${text_y}" "${headline}" \
    "${bg_png}"

  # Anchor framed screenshot centered horizontally near the bottom.
  local shot_x=$(( (canvas_w - framed_w) / 2 ))
  local shot_y=$(( canvas_h - bottom_pad - shot_h ))

  mkdir -p "$(dirname "${output_path}")"
  "${CONVERT_BIN}" "${bg_png}" "${framed_shot_png}" \
    -geometry "+${shot_x}+${shot_y}" -compose Over -composite \
    -background "#E8EEFA" -alpha remove -alpha off -strip "PNG24:${output_path}"
}

framed_count=0
skipped_count=0

for device in "${DEVICES[@]}"; do
  for locale in "${LOCALES[@]}"; do
    for screen in "${SCREENS[@]}"; do
      input_file="${INPUT_DIR}/${device}/${locale}/${screen}.png"
      output_file="${OUTPUT_DIR}/${device}/${locale}/${screen}.png"

      if [[ ! -f "${input_file}" ]]; then
        echo "Warning: Missing input file '${input_file}', skipping." >&2
        skipped_count=$((skipped_count + 1))
        continue
      fi

      frame_one "${device}" "${locale}" "${screen}" "${input_file}" "${output_file}"
      framed_count=$((framed_count + 1))
      echo "Framed: ${device}/${locale}/${screen}.png"
    done
  done
done

if [[ ${framed_count} -eq 0 ]]; then
  echo "Error: Zero screenshots were framed from '${INPUT_DIR}'." >&2
  exit 1
fi

echo "Done. Framed ${framed_count} screenshot(s) (skipped ${skipped_count})."
