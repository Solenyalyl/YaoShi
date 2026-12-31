#!/usr/bin/env bash
# Linux x64. The Huawei CLI contains the API 18 SDK and its own Node runtime.
set -euo pipefail
cd "$(dirname "$0")"
cache="${HOME}/yaoshi-tools"
zip="$cache/commandline-tools-linux-x64-5.1.0.840.zip"
sha=1dcefa4741dc289277560b2802040e0c45b433898d8db453d711d5376e0478f1
mkdir -p "$cache"
if [[ ! -f "$zip" ]]; then
  curl -fSL --retry 3 --retry-all-errors --connect-timeout 30 --max-time 780 \
    --no-progress-meter "https://repo.huaweicloud.com/harmonyos/ohpm/5.1.0/${zip##*/}" -o "$zip"
fi
printf '%s  %s\n' "$sha" "$zip" | sha256sum --check
dest="$(mktemp -d)"
unzip -q "$zip" -d "$dest"
export DEVECO_SDK_HOME="$dest/command-line-tools/sdk"
export PATH="$dest/command-line-tools/node/bin:$dest/command-line-tools/bin:$dest/command-line-tools/ohpm/bin:$dest/command-line-tools/hvigor/bin:$PATH"
export JAVA_HOME="${JAVA_HOME_17_X64:-$JAVA_HOME}"
export PATH="$JAVA_HOME/bin:$PATH"
node -v
ohpm -v
ohpm install --all --registry https://ohpm.openharmony.cn/ohpm/
hvigorw --mode module -p product=default -p module=entry@default -p buildMode=release assembleHap --no-daemon
mkdir -p build/dist
file=entry/build/default/outputs/default/entry-default-unsigned.hap
unzip -tq "$file"
unzip -p "$file" module.json | node -e '
  const m = JSON.parse(require("node:fs").readFileSync(0,"utf8"));
  if (m.app.bundleName !== "cn.solenya.yaoshi" || m.module.mainElement !== "EntryAbility") throw Error("Unexpected bundle");
  if ((m.module.requestPermissions || []).some(p=>p.name==="ohos.permission.INTERNET")) throw Error("Network permission");
  console.log(m.app.bundleName, m.app.versionName, m.app.minAPIVersion);
'
unzip -p "$file" ets/modules.abc > build/modules.abc
test -s build/modules.abc
cp "$file" build/dist/YaoShi-HarmonyOS-unsigned.hap
cd build/dist
sha256sum YaoShi-HarmonyOS-unsigned.hap | tee SHA256SUMS.txt
