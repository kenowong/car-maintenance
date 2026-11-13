#!/usr/bin/env bash
# 一键构建「车管家」完全离线自包含 APK（WebView 版）
# 用法：改完 car-maintenance/docs/ 里的网页后，双击或在 Git Bash 里运行本脚本即可出新包。
# 注意：如需升版本号，先改 android-offline/app/build.gradle 里的 versionCode / versionName。
set -e
cd "$(dirname "$0")"

echo "==> 1/3 同步最新网页到 APK assets"
cp docs/index.html docs/manifest.json docs/sw.js docs/icon-192.png docs/icon-512.png \
   android-offline/app/src/main/assets/

echo "==> 2/3 gradle 构建（直连 + 阿里云镜像）"
unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY
# 自动探测 JDK17+（Eclipse Adoptium / Oracle Java / 系统 PATH），不再写死版本号
_JH=""
for _d in "/c/Program Files/Eclipse Adoptium" "/c/Program Files/Java" "/c/Program Files/AdoptOpenJDK"; do
  if [ -d "$_d" ]; then _JH="$(ls -d "$_d"/jdk* 2>/dev/null | sort -rV | head -1)"; [ -n "$_JH" ] && break; fi
done
if [ -z "$_JH" ] && command -v java >/dev/null 2>&1; then _JH="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"; fi
[ -n "$_JH" ] && export JAVA_HOME="$_JH"
echo "==> 使用 JAVA_HOME=$JAVA_HOME"
# 自动探测 Android SDK（ANDROID_HOME）
_AH=""
for _s in "$ANDROID_HOME" "/e/tools/android-sdk" "/e/Android/Sdk" "/e/tools/Android/Sdk" "/c/Users/OFFICE/AppData/Local/Android/Sdk" "/d/Android/Sdk" "/c/Android/Sdk"; do
  if [ -n "$_s" ] && [ -d "$_s/platforms" ] && [ -d "$_s/build-tools" ]; then _AH="$_s"; break; fi
done
if [ -z "$_AH" ]; then
  _hit="$(find /e /c /d -maxdepth 5 -type d -name platform-tools 2>/dev/null | head -1)"
  [ -n "$_hit" ] && _AH="$(dirname "$_hit")"
fi
if [ -n "$_AH" ]; then
  export ANDROID_HOME="$_AH" ANDROID_SDK_ROOT="$_AH"
  # 写回 local.properties（转成 Windows 格式并转义冒号，Gradle 才能正确识别）
  _WIN_SDK="$(echo "$_AH" | sed -E 's|^/([a-zA-Z])/|\1:/|' | sed 's/:/\\:/')"
  printf 'sdk.dir=%s\n' "$_WIN_SDK" > android-offline/local.properties
fi
echo "==> 使用 ANDROID_HOME=$ANDROID_HOME"
export no_proxy="*"
( cd android-offline && ./gradlew assembleRelease )

echo "==> 3/3 输出成品"
VER=$(grep -o 'versionName "[^"]*"' android-offline/app/build.gradle | cut -d'"' -f2)
OUT="车管家-离线自包含-v${VER}.apk"
cp android-offline/app/build/outputs/apk/release/app-release.apk "$OUT"

echo ""
echo "✅ 构建完成: $(pwd)/$OUT"
echo "   发给别人：微信/蓝牙发送 → 对方允许未知来源 → 安装（装完断网也能用）"
