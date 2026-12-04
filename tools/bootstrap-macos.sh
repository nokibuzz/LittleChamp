#!/bin/sh
# Downloads development tools only. No regeneration of the child's assets.
set -eu
cd "$(dirname "$0")/.."
mkdir -p .tools
version=4.7.2-stable
if [ ! -x .tools/Godot.app/Contents/MacOS/Godot ]; then
  curl -fL --retry 2 -o .tools/godot.zip "https://github.com/godotengine/godot/releases/download/$version/Godot_v${version}_macos.universal.zip"
  unzip -q -o .tools/godot.zip -d .tools
fi
touch .tools/._sc_
if [ ! -f .tools/android_debug.apk ]; then
  curl -fL --retry 2 -o .tools/templates.tpz "https://github.com/godotengine/godot/releases/download/$version/Godot_v${version}_export_templates.tpz"
  unzip -p .tools/templates.tpz templates/android_debug.apk > .tools/android_debug.apk
  unzip -p .tools/templates.tpz templates/android_release.apk > .tools/android_release.apk
fi
if [ ! -x .tools/android-sdk/cmdline-tools/latest/bin/sdkmanager ]; then
  curl -fL --retry 2 -o .tools/android-cli.zip https://dl.google.com/android/repository/commandlinetools-mac-13114758_latest.zip
  mkdir -p .tools/android-sdk/cmdline-tools
  unzip -q -o .tools/android-cli.zip -d .tools/android-sdk/cmdline-tools
  mv .tools/android-sdk/cmdline-tools/cmdline-tools .tools/android-sdk/cmdline-tools/latest
fi
java_path=$(/usr/libexec/java_home 2>/dev/null) || {
  printf 'Install a JDK (17 or 21), then run this script again.\n' >&2
  exit 1
}
export JAVA_HOME="$java_path"
yes | .tools/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root="$PWD/.tools/android-sdk" --licenses > .tools/android-licenses.log 2>&1
.tools/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root="$PWD/.tools/android-sdk" 'platform-tools' 'build-tools;36.0.0' 'platforms;android-36'
.tools/Godot.app/Contents/MacOS/Godot --headless --editor --path . --import --quit
BOBA_JAVA="$java_path" python3 - <<'PY'
import json, os, re
from pathlib import Path
path = Path('.tools/editor_data/editor_settings-4.7.tres')
text = path.read_text()
values = {
    'export/android/java_sdk_path': os.environ['BOBA_JAVA'],
    'export/android/android_sdk_path': str(Path('.tools/android-sdk').resolve()),
}
for key, value in values.items():
    line = key + ' = ' + json.dumps(value)
    pattern = '^' + re.escape(key) + r' = .*?$'
    if re.search(pattern, text, flags=re.M):
        text = re.sub(pattern, lambda _: line, text, flags=re.M)
    else:
        text += '\n' + line + '\n'
path.write_text(text)
PY
printf 'Ready. Run ./tools/test.sh or ./tools/build-android.sh\n'
