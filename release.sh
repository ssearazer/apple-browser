#!/bin/bash
# Выпуск новой версии: bash release.sh 1.2.0 <путь к exe> <путь к apk>
# Перед запуском: номер в Cargo.toml и VN при сборке APK — тот же, в CHANGELOG.md есть раздел «## 1.2.0 — дата».
set -e; cd "$(dirname "$(readlink -f "$0")")"
REPO=ssearazer/apple-browser; V=$1; EXE=$2; APK=$3
[[ $V =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && [ -f "$EXE" ] && [ -f "$APK" ] || { echo "bash release.sh 1.2.0 <exe> <apk>"; exit 1; }
grep -q "^## $V " CHANGELOG.md || { echo "В CHANGELOG.md нет раздела $V"; exit 1; }
BT="$(cygpath -m "$LOCALAPPDATA")/Android/Sdk/build-tools/36.0.0"
"$BT/aapt2" dump badging "$(cygpath -m "$APK")" | grep -q "versionName='$V'" || { echo "В APK другая версия"; exit 1; }
[ "$(powershell -NoProfile -Command "(Get-Item '$(cygpath -w "$EXE")').VersionInfo.ProductVersion" | tr -d '\r' | cut -d. -f1-3)" = "$V" ] || { echo "В exe другая версия"; exit 1; }
rm -rf out; mkdir out; cp "$EXE" out/Apple-Browser-windows-x64.exe; cp "$APK" out/Apple-Browser.apk
(cd out; sha256sum Apple-Browser-windows-x64.exe Apple-Browser.apk > SHA256SUMS.txt)
awk -v v="$V" '/^## /{p=($2==v);next} p' CHANGELOG.md > out/notes.md
[ "$CHECK" ] && { cat out/SHA256SUMS.txt; exit 0; }   # CHECK=1 — только подготовить и проверить
git add -A; git diff --cached --quiet || git commit -qm "Apple Browser $V"; git push -q origin main
# Сначала черновик: браузеры увидят выпуск, только когда все файлы уже на месте.
gh release create "v$V" --repo $REPO --draft --title "Apple Browser $V" --notes-file out/notes.md out/*.exe out/*.apk out/SHA256SUMS.txt
gh release edit "v$V" --repo $REPO --draft=false --latest
