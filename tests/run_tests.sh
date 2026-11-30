#!/usr/bin/env bash
# Scripted tests for PETSCII Editor (make test).
#
# Each test assembles a variant with -define TEST -define TEST_<NAME>: the
# keyboard scanner then reads key presses from the script in src/tests.asm.
# VICE runs it in warp mode with true 1541 emulation and saves a screenshot
# to build/tests/<name>.png; files written to the disk are checked with c1541.
#
# Environment: KICKASS (jar), X64 (default x64sc), C1541 (default c1541).
set -uo pipefail
cd "$(dirname "$0")/.."

JAR="${KICKASS:-/data/gdrive/bin/kickass/current/KickAss.jar}"
X64="${X64:-x64sc}"
C1541="${C1541:-c1541}"
OUT=build/tests
rm -rf "$OUT"
mkdir -p "$OUT"
failed=0

ok()   { echo "PASS  $1"; }
bad()  { echo "FAIL  $1"; failed=1; }
shot() { echo "      look at: $OUT/$1.png  ($2)"; }

build() {   # name [define...]
    local name=$1; shift
    local defs=(-define TEST)
    for d in "$@"; do defs+=(-define "$d"); done
    java -jar "$JAR" src/main.asm "${defs[@]}" -o "$OUT/$name.prg" > "$OUT/$name.log" 2>&1 \
        || { cat "$OUT/$name.log"; echo "assembly failed: $name" >&2; exit 1; }
}

run() {     # name [vice options...]
    local name=$1; shift
    "$X64" -default +sound -warp -autostartprgmode 1 "$@" \
        -limitcycles 60000000 -exitscreenshot "$OUT/$name.png" \
        -autostart "$OUT/$name.prg" > "$OUT/$name.vice.log" 2>&1
}

blank_disk() { "$C1541" -format "petscii test,pt" d64 "$1" > /dev/null 2>&1; }
read_file()  { "$C1541" -attach "$1" -read "$2,s" "$3" > /dev/null 2>&1; }   # a SEQ file
count_file() { "$C1541" -attach "$1" -dir 2>/dev/null | grep -c "\"$2\" *seq"; }

echo "== keyboard, exit prompt, About"
build keys
run keys
shot keys "SAFD, spade, red D; next row XXXXX, Z, 2"
build exit TEST_EXIT
run exit
shot exit "READY. prompt"

echo "== F3 save as"
build field TEST_FIELD
run field
shot field "SAVE AS: window, ART typed in the name field"
blank_disk "$OUT/save.d64"
build save TEST_SAVE
run save -8 "$OUT/save.d64"
if read_file "$OUT/save.d64" art "$OUT/art.prg" && r=$(python3 tests/check_pic.py "$OUT/art.prg" HI 2); then
    ok "save: ART is a SEQ file holding red HI"
else
    bad "save: ART ${r:-not on disk}"
fi

echo "== F3 save as: name exists"
cp "$OUT/save.d64" "$OUT/exists.d64"
build exists TEST_EXISTS
run exists -8 "$OUT/exists.d64"
shot exists "FILE EXISTS. REPLACE? (Y)ES OR (N)O"
read_file "$OUT/exists.d64" art "$OUT/art_exists.prg"
if r=$(python3 tests/check_pic.py "$OUT/art_exists.prg" HI 2); then
    ok "exists: ART left unchanged"
else
    bad "exists: $r"
fi

echo "== F3 save as: replace"
cp "$OUT/save.d64" "$OUT/replace.d64"
build replace TEST_REPLACE
run replace -8 "$OUT/replace.d64"
n=$(count_file "$OUT/replace.d64" art)
read_file "$OUT/replace.d64" art "$OUT/art_replace.prg"
if [[ "$n" == 1 ]] && r=$(python3 tests/check_pic.py "$OUT/art_replace.prg" YO 5); then
    ok "replace: one ART, now green YO"
else
    bad "replace: $n ART file(s); ${r:-}"
fi

echo "== F1 explorer"
python3 tests/make_pic.py picture "$OUT/pic.seq"
python3 tests/make_pic.py decoy "$OUT/decoy.prg"
"$C1541" -format "petscii test,pt" d64 "$OUT/pics.d64" \
    -write "$OUT/pic.seq" "pic,s" -write "$OUT/decoy.prg" decoy > /dev/null 2>&1
for t in dir load decoy; do cp "$OUT/pics.d64" "$OUT/$t.d64"; done
build dir TEST_DIR
run dir -8 "$OUT/dir.d64"
shot dir "listing: 8 PIC SEQ, 8 DECOY PRG, blocks free"
build decoy TEST_DECOY
run decoy -8 "$OUT/decoy.d64"
shot decoy "NOT A PETSCII PICTURE (DECOY is a PRG)"
build load TEST_LOAD
run load -8 "$OUT/load.d64"
shot load "rainbow stripes, LOADED OK, red border"
if read_file "$OUT/load.d64" copy "$OUT/copy.seq" && r=$(python3 tests/check_pic.py "$OUT/copy.seq" --same "$OUT/pic.seq"); then
    ok "load: PIC loaded and saved again as COPY, byte for byte"
else
    bad "load: COPY ${r:-not on disk}"
fi

echo "== no drive"
build nodrive TEST_NODRIVE
run nodrive -drive8type 0 +virtualdev8
shot nodrive "DEVICE NOT PRESENT"

(( failed )) && { echo "Some tests FAILED"; exit 1; }
echo "All byte checks passed; check the screenshots by eye."
