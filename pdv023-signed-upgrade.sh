#!/usr/bin/env bash
set -euo pipefail
for attempt in $(seq 1 30); do
  if adb shell pm path android 2>/dev/null | tr -d '\r' | grep -q '^package:'; then break; fi
  sleep 2
done
adb shell pm path android | tr -d '\r' | grep -q '^package:'
package=cam.monitoria.agent.privatepilot
adb install "$RUNNER_TEMP/pdv022.apk"
before="$(adb shell pm list packages -U "$package" | tr -d '\r')"
[[ "$before" == "package:$package uid:"* ]]
adb shell dumpsys package "$package" | grep -E 'versionCode=24( |$)' >/dev/null
adb install -r "$RUNNER_TEMP/pdv023-final/$FILENAME"
[[ "$(adb shell pm list packages -U "$package" | tr -d '\r')" == "$before" ]]
adb shell dumpsys package "$package" | grep -E 'versionCode=25( |$)' >/dev/null
echo 'Signed upgrade code24 to code25 passed; installation UID preserved'
