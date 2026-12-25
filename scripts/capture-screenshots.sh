#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

MAC_HOST="${MAC_HOST:-const}"
REMOTE_DIR="${REMOTE_DIR:-~/builds/hangul-practice-ios}"
IPHONE_UDID="${IPHONE_UDID:-E3E31BF9-6265-4679-9837-32D5AA7DCA16}"
IPAD_UDID="${IPAD_UDID:-C591B6D7-C229-464F-B244-3FA2DB3F4B2F}"
BUNDLE_ID="dev.louis1001.hangul"

LOCALES_CSV="en-US,ja,es-MX,es-ES,de-DE,fr-FR"
DEVICES_CSV="iphone,ipad"
SCREENS_CSV="read,packs,quiz,trace,paywall"
SKIP_BUILD="false"
OUTPUT_DIR="${REPO_ROOT}/.local/screenshots/raw"

usage() {
  cat <<'EOF'
Usage: capture-screenshots.sh [options]

Build hangul-practice on Mac host and capture localized simulator screenshots.

Options:
  --locales <csv>     Comma-separated locales (default: en-US,ja,es-MX,es-ES,de-DE,fr-FR)
  --devices <csv>     Comma-separated devices: iphone,ipad (default: iphone,ipad)
  --screens <csv>     Comma-separated screens: read,packs,quiz,trace,paywall
                      (default: read,packs,quiz,trace,paywall)
  --paywall-only      Shortcut for --locales en-US --devices iphone --screens paywall
  --skip-build        Skip xcodebuild on the Mac host
  --output-dir <dir>  Output directory (default: <repo>/.local/screenshots/raw)
  -h, --help          Show this help message and exit

Environment overrides:
  MAC_HOST            SSH host for Xcode/simulators (default: const)
  REMOTE_DIR          Build directory on MAC_HOST (default: ~/builds/hangul-practice-ios)
  IPHONE_UDID         iPhone simulator UDID
  IPAD_UDID           iPad simulator UDID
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
    --locales)
      require_arg "$1" "${2:-}"
      LOCALES_CSV="$2"
      shift 2
      ;;
    --devices)
      require_arg "$1" "${2:-}"
      DEVICES_CSV="$2"
      shift 2
      ;;
    --screens)
      require_arg "$1" "${2:-}"
      SCREENS_CSV="$2"
      shift 2
      ;;
    --paywall-only)
      LOCALES_CSV="en-US"
      DEVICES_CSV="iphone"
      SCREENS_CSV="paywall"
      shift
      ;;
    --skip-build)
      SKIP_BUILD="true"
      shift
      ;;
    --output-dir)
      require_arg "$1" "${2:-}"
      OUTPUT_DIR="$2"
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

IFS=',' read -r -a DEVICES <<< "${DEVICES_CSV}"
IFS=',' read -r -a LOCALES <<< "${LOCALES_CSV}"
IFS=',' read -r -a SCREENS <<< "${SCREENS_CSV}"

if [[ ${#DEVICES[@]} -eq 0 || ${#LOCALES[@]} -eq 0 || ${#SCREENS[@]} -eq 0 ]]; then
  echo "Error: --devices, --locales, and --screens must each contain at least one item." >&2
  exit 2
fi

for device in "${DEVICES[@]}"; do
  case "${device}" in
    iphone|ipad) ;;
    *)
      echo "Error: Unsupported device '${device}'. Expected iphone or ipad." >&2
      exit 2
      ;;
  esac
done

for locale in "${LOCALES[@]}"; do
  case "${locale}" in
    en-US|ja|es-MX|es-ES|de-DE|fr-FR) ;;
    *)
      echo "Error: Unsupported locale '${locale}'." >&2
      exit 2
      ;;
  esac
done

for screen in "${SCREENS[@]}"; do
  case "${screen}" in
    read|packs|quiz|trace|paywall) ;;
    *)
      echo "Error: Unsupported screen '${screen}'." >&2
      exit 2
      ;;
  esac
done

FIRST_DEVICE="${DEVICES[0]}"
if [[ "${FIRST_DEVICE}" == "iphone" ]]; then
  FIRST_UDID="${IPHONE_UDID}"
else
  FIRST_UDID="${IPAD_UDID}"
fi

REMOTE_HOME="$(ssh "${MAC_HOST}" 'printf "%s\n" "$HOME"')"
case "${REMOTE_DIR}" in
  "~"/*) REMOTE_DIR_ABS="${REMOTE_HOME}/${REMOTE_DIR#\~/}" ;;
  "~")   REMOTE_DIR_ABS="${REMOTE_HOME}" ;;
  *)     REMOTE_DIR_ABS="${REMOTE_DIR}" ;;
esac

echo "[1/5] Syncing repo to ${MAC_HOST}:${REMOTE_DIR_ABS}..."
ssh "${MAC_HOST}" "mkdir -p \"${REMOTE_DIR_ABS}\""
rsync -az --delete \
  --exclude '.git/' \
  --exclude '.local/' \
  --exclude '.build/' \
  --exclude '.local_shots/' \
  --exclude 'DerivedData/' \
  --exclude 'xcuserdata/' \
  --exclude '.DS_Store' \
  "${REPO_ROOT}/" "${MAC_HOST}:${REMOTE_DIR_ABS}/"

echo "[2/5] Running build and simulator capture on ${MAC_HOST}..."
ssh "${MAC_HOST}" bash -s -- \
  "${REMOTE_DIR_ABS}" \
  "${BUNDLE_ID}" \
  "${IPHONE_UDID}" \
  "${IPAD_UDID}" \
  "${FIRST_UDID}" \
  "${DEVICES_CSV}" \
  "${LOCALES_CSV}" \
  "${SCREENS_CSV}" \
  "${SKIP_BUILD}" <<'REMOTE_EOF'
set -euo pipefail

REMOTE_DIR="$1"
BUNDLE_ID="$2"
IPHONE_UDID="$3"
IPAD_UDID="$4"
FIRST_UDID="$5"
DEVICES_CSV="$6"
LOCALES_CSV="$7"
SCREENS_CSV="$8"
SKIP_BUILD="$9"

export PATH="$HOME/.maestro/bin:/opt/homebrew/bin:$PATH"
export MAESTRO_CLI_NO_ANALYTICS=1
export MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true

cd "${REMOTE_DIR}"

if [[ "${SKIP_BUILD}" != "true" ]]; then
  echo "Building hangul-practice for iOS Simulator (${FIRST_UDID})..."
  xcodebuild build \
    -project hangul-practice.xcodeproj \
    -scheme hangul-practice \
    -configuration Debug \
    -sdk iphonesimulator \
    -destination "platform=iOS Simulator,id=${FIRST_UDID}" \
    -derivedDataPath .build/DerivedData
else
  echo "Skipping xcodebuild (--skip-build)."
fi

APP_PATH="${REMOTE_DIR}/.build/DerivedData/Build/Products/Debug-iphonesimulator/hangul-practice.app"
if [[ ! -d "${APP_PATH}" ]]; then
  echo "Error: Built app not found at ${APP_PATH}" >&2
  exit 1
fi

rm -rf "${REMOTE_DIR}/.local_shots"
mkdir -p "${REMOTE_DIR}/.local_shots"

IFS=',' read -r -a DEVICES <<< "${DEVICES_CSV}"
IFS=',' read -r -a LOCALES <<< "${LOCALES_CSV}"
IFS=',' read -r -a SCREENS <<< "${SCREENS_CSV}"

device_udid() {
  case "$1" in
    iphone) printf '%s\n' "${IPHONE_UDID}" ;;
    ipad)   printf '%s\n' "${IPAD_UDID}" ;;
  esac
}

locale_app_lang() {
  case "$1" in
    en-US) printf 'en\n' ;;
    ja)    printf 'ja\n' ;;
    es-MX) printf 'es-MX\n' ;;
    es-ES) printf 'es\n' ;;
    de-DE) printf 'de\n' ;;
    fr-FR) printf 'fr\n' ;;
  esac
}

locale_apple_locale() {
  case "$1" in
    en-US) printf 'en_US\n' ;;
    ja)    printf 'ja_JP\n' ;;
    es-MX) printf 'es_MX\n' ;;
    es-ES) printf 'es_ES\n' ;;
    de-DE) printf 'de_DE\n' ;;
    fr-FR) printf 'fr_FR\n' ;;
  esac
}

screen_stem() {
  case "$1" in
    read)    printf '01_read\n' ;;
    quiz)    printf '02_quiz\n' ;;
    packs)   printf '03_packs\n' ;;
    trace)   printf '04_trace\n' ;;
    paywall) printf '05_paywall\n' ;;
  esac
}

screen_flow() {
  case "$1" in
    paywall) printf 'maestro/capture_paywall.yaml\n' ;;
    *)       printf 'maestro/capture_screen.yaml\n' ;;
  esac
}

cleanup_status_bars() {
  for device in "${DEVICES[@]}"; do
    local udid
    udid="$(device_udid "${device}")"
    xcrun simctl status_bar "${udid}" clear || true
  done
}
trap cleanup_status_bars EXIT

for device in "${DEVICES[@]}"; do
  UDID="$(device_udid "${device}")"
  echo "[3/5] Preparing simulator ${device} (${UDID})..."
  xcrun simctl boot "${UDID}" || true
  xcrun simctl bootstatus "${UDID}" -b
  xcrun simctl status_bar "${UDID}" override \
    --time "9:41" \
    --batteryState charged \
    --batteryLevel 100 \
    --wifiBars 3 \
    --cellularBars 4
  xcrun simctl install "${UDID}" "${APP_PATH}"

  for locale in "${LOCALES[@]}"; do
    APP_LANG="$(locale_app_lang "${locale}")"
    APPLE_LOCALE="$(locale_apple_locale "${locale}")"
    SHOT_DIR="${REMOTE_DIR}/.local_shots/${device}/${locale}"
    mkdir -p "${SHOT_DIR}"

    for screen in "${SCREENS[@]}"; do
      STEM="$(screen_stem "${screen}")"
      FLOW_REL="$(screen_flow "${screen}")"

      xcrun simctl terminate "${UDID}" "${BUNDLE_ID}" || true

      LAUNCH_ARGS=(
        -AppleLanguages "(${APP_LANG})"
        -AppleLocale "${APPLE_LOCALE}"
        -screenshotMode
        -screenshotScreen "${screen}"
      )
      if [[ "${screen}" != "paywall" ]]; then
        LAUNCH_ARGS+=(-screenshotPro)
      fi

      xcrun simctl launch "${UDID}" "${BUNDLE_ID}" "${LAUNCH_ARGS[@]}" >/dev/null

      if [[ "${screen}" == "paywall" ]]; then
        sleep 5
      else
        sleep 2
      fi

      pushd "${SHOT_DIR}" >/dev/null
      rm -f "${STEM}.png"
      if command -v maestro >/dev/null 2>&1 && maestro --device "${UDID}" test -e "OUTPUT_NAME=${STEM}" "${REMOTE_DIR}/${FLOW_REL}"; then
        if [[ -s "${STEM}.png" ]]; then
          echo "[capture:maestro] ${device}/${locale}/${STEM}.png"
        else
          echo "[warn] Maestro exited 0 without creating ${STEM}.png; falling back to simctl" >&2
          xcrun simctl io "${UDID}" screenshot "${STEM}.png"
          echo "[capture:simctl] ${device}/${locale}/${STEM}.png"
        fi
      else
        echo "[warn] Maestro capture failed for ${device}/${locale}/${screen}; falling back to simctl" >&2
        xcrun simctl io "${UDID}" screenshot "${STEM}.png"
        echo "[capture:simctl] ${device}/${locale}/${STEM}.png"
      fi
      popd >/dev/null
    done
  done
done

echo "[5/5] Clearing status bar overrides..."
cleanup_status_bars
trap - EXIT
REMOTE_EOF

echo "[4/5] Syncing screenshots back to ${OUTPUT_DIR}..."
mkdir -p "${OUTPUT_DIR}"
rsync -az "${MAC_HOST}:${REMOTE_DIR_ABS}/.local_shots/" "${OUTPUT_DIR}/"

echo "Done. Screenshots saved under ${OUTPUT_DIR}."
