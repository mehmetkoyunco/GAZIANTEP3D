#!/bin/bash
# kullanim: calistir.sh sahne1,sahne2   (goruntu/ klasorune yazar). IMP=1: once dosyalari yeniden al
R="$(cygpath -m "$(cd "$(dirname "$0")" && pwd)")"; cd "$R"; G=motor/Godot_v4.8-stable_win64_console.exe
rm -f goruntu/log.txt goruntu/imp.txt
[ "$IMP" = 1 ] && timeout 60 $G --headless --path oyun --import > goruntu/imp.txt 2>&1
if ! grep -q "Parse Error\|Compile Error" goruntu/imp.txt 2>/dev/null; then
  # gizli.py: oyun kullanicinin ekranina, odagina ve faresine dokunmadan ayri bir masaustunde calisir
  python -I -X utf8 araclar/gizli.py ${SURE:-70} goruntu/log.txt $G --audio-driver Dummy --path oyun $EK -- $UEK --test="$R/goruntu" ${1:+--sahne=$1}
fi
cat goruntu/imp.txt goruntu/log.txt 2>/dev/null | grep -vE "^\s*$|reimport|loading_editor|DONE|first_scan|Godot Engine|^Vulkan|update_sc|BUG: Unref|leaked at exit|PagedAlloc|string_name.cpp|^.\[0m$" | cut -c1-240 | awk '!g[$0]++' | head -60
