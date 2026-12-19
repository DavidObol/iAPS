#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

team=${IAPS_TEAM_ID:-}
iphone_only=${IAPS_IPHONE_ONLY:-false}
if [[ ! "$team" =~ ^[A-Z0-9]{10}$ ]]; then
  echo "Set IAPS_TEAM_ID to the 10 uppercase letters/digits of TeamIdentifier in the signing profile." >&2
  exit 1
fi
if [[ "$iphone_only" != true && "$iphone_only" != false ]]; then
  echo "IAPS_IPHONE_ONLY must be true or false." >&2
  exit 1
fi

out="$PWD/unsigned-output"
mkdir -p "$out"
work=$(mktemp -d "${TMPDIR:-/tmp}/iaps-unsigned.XXXXXX")
trap 'rm -rf "$work"' EXIT

xcodebuild -workspace FreeAPS.xcworkspace \
  -scheme FreeAPSWorkspace -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$work/dd" \
  DEVELOPER_TEAM="$team" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" build 2>&1 | tee "$out/build.log"

app="$work/dd/Build/Products/Release-iphoneos/FreeAPS.app"
test -x "$app/FreeAPS"
for kit in AidexKit AidexKitUI AidexPlugin \
           OttaiKit OttaiKitUI OttaiPlugin; do
  test -s "$app/Frameworks/$kit.framework/$kit" || {
    echo "Missing framework: $kit" >&2
    exit 1
  }
done
mkdir "$work/Payload"
ditto "$app" "$work/Payload/FreeAPS.app"
app="$work/Payload/FreeAPS.app"
if [[ "$iphone_only" == true ]]; then
  # A single app profile may not cover the two additional bundle IDs.
  rm -rf "$app/Watch/FreeAPSWatch.app" "$app/PlugIns/LiveActivityExtension.appex"
fi

check_plist() {
  local actual
  actual=$(plutil -extract "$2" raw -o - "$1/Info.plist")
  if [[ "$actual" != "$3" ]]; then
    echo "Unexpected $2 in $1: expected $3, found $actual" >&2
    exit 1
  fi
}

bundle="ru.artpancreas.$team.FreeAPS"
group="group.com.$team.loopkit.LoopGroup"
check_plist "$app" CFBundleIdentifier "$bundle"
check_plist "$app" AppGroupID "$group"
if [[ "$iphone_only" == false ]]; then
  check_plist "$app/PlugIns/LiveActivityExtension.appex" CFBundleIdentifier "$bundle.LiveActivity"
  check_plist "$app/Watch/FreeAPSWatch.app" CFBundleIdentifier "$bundle.watchkitapp"
  check_plist "$app/Watch/FreeAPSWatch.app" WKCompanionAppBundleIdentifier "$bundle"
fi
printf 'Unsigned iAPS\nBundle ID: %s\nApp Group: %s\niPhone only: %s\n' \
  "$bundle" "$group" "$iphone_only" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"

(cd "$work" && zip -qry iAPS-unsigned.ipa Payload)
mv "$work/iAPS-unsigned.ipa" "$out/iAPS-unsigned.ipa"
