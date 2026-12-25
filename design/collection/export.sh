#!/bin/bash
# Usage: export.sh OUT_DIR   Renders the generated pages with headless Chrome and writes the collection.
set -e
here=$(cd "$(dirname "$0")" && pwd); out=$1; work=$(mktemp -d)
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
# Chrome can stay open after saving, so it is stopped once the picture is complete.
shot() {
  "$chrome" --headless=new --user-data-dir="$work/profile$4" --no-first-run --disable-extensions --hide-scrollbars \
    --allow-file-access-from-files --force-device-scale-factor=2 --default-background-color=00000000 \
    --window-size="$3" --screenshot="$2" "file://$1" >/dev/null 2>&1 &
  local pid=$! n=0
  until sips -g pixelWidth "$2" 2>/dev/null | grep -q pixelWidth && [ "$(tail -c 8 "$2" | xxd -p)" = 49454e44ae426082 ]; do
    sleep 0.5; n=$((n + 1)); [ $n -lt 160 ] || { kill $pid; echo "no picture for $1" >&2; exit 1; }
  done
  kill $pid 2>/dev/null || true; wait $pid 2>/dev/null || true
}
mkdir -p "$work/w" "$work/png" "$out/Wallpapers"
(cd "$work/w" && node "$here/last-wallpapers.mjs" && node "$here/readme-collage.mjs" && node "$here/dada-works.mjs" && node "$here/dream-wallpapers.mjs" && node "$here/chaos-wallpapers.mjs"); (cd "$work" && node "$here/styles.mjs")
shot "$work/icons.html" "$work/icons.png" 2048,3328 0
swiftc "$here/slice.swift" -o "$work/slice"; "$work/slice" "$work/icons.png" "$work/names.txt" "$out"
# The other styles use a compact format that keeps transparency.
style() {
  shot "$work/style-$1.html" "$work/style-$1.png" 2048,3328 "s$2"
  mkdir -p "$work/s$2"; "$work/slice" "$work/style-$1.png" "$work/style-$1.txt" "$work/s$2"
  for kind in Folders Files; do
    mkdir -p "$out/Styles/$1/$kind"
    sips -s format heic -s formatOptions 80 "$work/s$2/$kind"/*.png --out "$out/Styles/$1/$kind" >/dev/null 2>&1
  done
}
n=0; jobs=()
while read -r name; do n=$((n + 1)); style "$name" $n & jobs+=($!); done < "$work/styles.txt"
for j in "${jobs[@]}"; do wait $j; done
# Four pages at a time, each with its own browser profile.
page() {
  mv "$1" "$work/w/page$2.html"
  shot "$work/w/page$2.html" "$work/png/$3.png" 1496,967 "$2"
  sips -s format heic -s formatOptions 80 "$work/png/$3.png" --out "$out/Wallpapers/$3.heic" >/dev/null
}
i=0; jobs=()
for f in "$work"/w/*.html; do
  i=$((i + 1)); page "$f" $i "$(basename "$f" .html)" & jobs+=($!)
  if [ ${#jobs[@]} = 4 ]; then for j in "${jobs[@]}"; do wait $j; done; jobs=(); fi
done
for j in ${jobs[@]+"${jobs[@]}"}; do wait $j; done
echo "$work"
