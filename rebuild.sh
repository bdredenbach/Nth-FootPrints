#!/usr/bin/env bash
# Run from a full Git clone. All writes go to a new directory or normal tool caches.
set -euo pipefail
cd "$(dirname "$0")"
base=8a7a1e5fb60020be1fddad3c6e7e1ba09b8af102
expected_tree=b203c5bfcd9a9fc3b339432a538c513f1423f436
case "${1:-check}" in
  check) [[ $# -le 1 ]] || exit 2 ;;
  build) [[ $# -eq 2 && -n "$2" ]] || { echo "Pass a new output directory" >&2; exit 2; } ;;
  *) echo "Usage: bash rebuild.sh [check | build NEW_DIRECTORY]" >&2; exit 2 ;;
esac
actual=$(git rev-parse --verify "$base^{tree}")
[[ "$actual" == "$expected_tree" ]] || { echo "Source tree mismatch" >&2; exit 1; }
git fsck --full --no-dangling "$base"
for file in 'native/bridge.js' \
            'native/prepare-widget.mjs' \
            'native/prepare-health.mjs' \
            'dist/index.html' \
            'dist/app.js' \
            'package.json'
do
  [[ "$(git cat-file -t "$base:$file")" == blob && "$(git cat-file -s "$base:$file")" -gt 0 ]] || {
    echo "Required file missing or empty: $file" >&2
    exit 1
  }
done
echo "Verified pinned Git source for Nth-FootPrints at $base"
[[ "${1:-check}" == build ]] || exit 0
out=$2
[[ "$out" == /* ]] || out="$PWD/$out"
mkdir -- "$out"
git archive --format=tar "$base" | tar -xf - -C "$out"
cd "$out"
export GITHUB_RUN_NUMBER="${GITHUB_RUN_NUMBER:-1}"
[[ "$GITHUB_RUN_NUMBER" =~ ^[1-9][0-9]*$ ]] || exit 2
npm install --package-lock=false
npm test
npm run icons
node --input-type=module <<'NODE'
import {
  cpSync,
  readFileSync,
  writeFileSync
} from "node:fs";

cpSync("dist", "native-web", { recursive: true });

const path = "native-web/app.js";
const source = readFileSync(path, "utf8");
const registration =
  "if('serviceWorker'in navigator)navigator.serviceWorker.register('./sw.js').catch(()=>{});";

writeFileSync(path, source.replace(registration, ""));

const htmlPath = "native-web/index.html";
const html = readFileSync(htmlPath, "utf8");
writeFileSync(htmlPath, html.replace(
  '<html lang="en">',
  '<html lang="en" class="native-app">'
).replace('<script type="module" src="app.js"></script>',
  '<script src="native-bridge.js"></script><script type="module" src="app.js"></script>'));

writeFileSync("capacitor.config.json", JSON.stringify({
  appId: "com.nthexperience.footprints",
  appName: "Nth FootPrints",
  webDir: "native-web",
  appendUserAgent: " NthFootPrints/0.11.0 (+https://github.com/bdredenbach/Nth-FootPrints)",
  plugins: {
    SystemBars: {
      insetsHandling: "css",
      style: "DARK",
      hidden: false,
      animation: "NONE"
    }
  }
}, null, 2));
NODE
npx esbuild native/bridge.js --bundle --format=iife --outfile=native-web/native-bridge.js
npm run test:large
npx cap add android
cp native/android/*.java native/android/*.kt android/app/src/main/java/com/nthexperience/footprints/
node native/prepare-widget.mjs
node native/prepare-health.mjs
python3 - <<'PYVERSION'
import json, os, re
from pathlib import Path
version = json.loads(Path("package.json").read_text())["version"]
code = int(os.environ["GITHUB_RUN_NUMBER"])
path = Path("android/app/build.gradle")
source = re.sub(r"versionCode\s+\d+", f"versionCode {code}", path.read_text())
source = re.sub(r'versionName\s+"[^"\n]+"', f'versionName "{version}"', source)
path.write_text(source)
PYVERSION
python3 - <<'PY'
from pathlib import Path

path = Path("android/app/src/main/AndroidManifest.xml")
source = path.read_text()

permissions = [
    "CAMERA",
    "RECORD_AUDIO",
    "ACCESS_FINE_LOCATION",
    "ACCESS_COARSE_LOCATION",
    "ACCESS_MEDIA_LOCATION",
]

for permission in permissions:
    entry = (
        '<uses-permission android:name="android.permission.'
        + permission + '" />\n'
    )
    source = source.replace(
        "</manifest>", entry + "</manifest>"
    )

path.write_text(source)
PY
(cd android && bash gradlew assembleDebug --no-daemon)
test -s 'android/app/build/outputs/apk/debug/app-debug.apk'
echo "Debug APK: $PWD/android/app/build/outputs/apk/debug/app-debug.apk"
if command -v apksigner >/dev/null; then
  apksigner verify --print-certs 'android/app/build/outputs/apk/debug/app-debug.apk'
else
  echo 'Use the Android SDK apksigner to verify the debug certificate before testing.'
fi
