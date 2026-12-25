#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

MAC_HOST="${MAC_HOST:-const}"
REMOTE_DIR="${REMOTE_DIR:-~/builds/hangul-practice-ios}"
SIMULATOR_ID="${SIMULATOR_ID:-E3E31BF9-6265-4679-9837-32D5AA7DCA16}"

REGEN=0
REGEN_ONLY=0
FILTERS=()

usage() {
  cat <<'EOF'
Usage: scripts/ios-test.sh [OPTIONS]

Sync the repository to Mac build host, optionally regenerate the Xcode project,
and run headless xcodebuild tests on the iOS simulator.

Options:
  --regen              Regenerate hangul-practice.xcodeproj on Mac and sync back before testing
  --regen-only         Regenerate hangul-practice.xcodeproj on Mac and sync back, then exit
  --filter <spec>      Pass -only-testing:<spec> to xcodebuild test (repeatable)
  --simulator <udid>   Override target simulator UDID
  -h, --help           Show this help message and exit

Environment overrides:
  MAC_HOST             Remote Mac SSH host (default: const)
  REMOTE_DIR           Remote build directory (default: ~/builds/hangul-practice-ios)
  SIMULATOR_ID         Target iOS simulator UDID (default: E3E31BF9-6265-4679-9837-32D5AA7DCA16)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --regen)
      REGEN=1
      shift
      ;;
    --regen-only)
      REGEN=1
      REGEN_ONLY=1
      shift
      ;;
    --filter)
      if [[ $# -lt 2 || -z "${2}" ]]; then
        echo "Error: --filter requires a <spec> argument." >&2
        exit 2
      fi
      FILTERS+=("$2")
      shift 2
      ;;
    --simulator)
      if [[ $# -lt 2 || -z "${2}" ]]; then
        echo "Error: --simulator requires a <udid> argument." >&2
        exit 2
      fi
      SIMULATOR_ID="$2"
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

echo "==> Ensuring remote build directory exists on ${MAC_HOST}:${REMOTE_DIR}"
ssh "${MAC_HOST}" "mkdir -p ${REMOTE_DIR}"

echo "==> Syncing repository to ${MAC_HOST}:${REMOTE_DIR}"
rsync -az --delete \
  --exclude '.git/' \
  --exclude '.local/' \
  --exclude 'DerivedData/' \
  --exclude 'xcuserdata/' \
  --exclude '.DS_Store' \
  "${REPO_ROOT}/" "${MAC_HOST}:${REMOTE_DIR}/"

if [[ "${REGEN}" -eq 1 ]]; then
  echo "==> Regenerating hangul-practice.xcodeproj on ${MAC_HOST}"
  ssh "${MAC_HOST}" "cd ${REMOTE_DIR} && /opt/homebrew/bin/xcodegen generate"

  echo "==> Syncing hangul-practice.xcodeproj back to ${REPO_ROOT}"
  rsync -az --delete \
    --exclude 'xcuserdata/' \
    --exclude '.DS_Store' \
    "${MAC_HOST}:${REMOTE_DIR}/hangul-practice.xcodeproj/" \
    "${REPO_ROOT}/hangul-practice.xcodeproj/"
fi

if [[ "${REGEN_ONLY}" -eq 1 ]]; then
  echo "==> Regen complete (--regen-only); skipping xcodebuild test."
  exit 0
fi

XCODEBUILD_CMD=(
  xcodebuild test
  -project hangul-practice.xcodeproj
  -scheme hangul-practice
  -destination "platform=iOS Simulator,id=${SIMULATOR_ID}"
)

if [[ ${#FILTERS[@]} -gt 0 ]]; then
  for spec in "${FILTERS[@]}"; do
    XCODEBUILD_CMD+=("-only-testing:${spec}")
  done
fi

REMOTE_TEST_ARGS=""
for arg in "${XCODEBUILD_CMD[@]}"; do
  REMOTE_TEST_ARGS+=" $(printf '%q' "${arg}")"
done

echo "==> Running xcodebuild test on ${MAC_HOST} (simulator: ${SIMULATOR_ID})"
set +e
ssh "${MAC_HOST}" "cd ${REMOTE_DIR} &&${REMOTE_TEST_ARGS}"
TEST_EXIT=$?
set -e

exit "${TEST_EXIT}"
