#!/bin/sh
# Lay the site out in $1: the page, and everything it fetches or imports, as it is in the repo.
set -eu
out=${1:-_site}
rm -rf "$out"; mkdir -p "$out"
cp index.html "$out"/
cp -r app cobol docs "$out"/
mkdir -p "$out/vendor/cob3d/vendor" "$out/test"
cp -r vendor/cob3d/src vendor/cob3d/cobol "$out/vendor/cob3d/"
cp -r vendor/cob3d/vendor/cobgl "$out/vendor/cob3d/vendor/"
cp test/render.mjs "$out/test/"
touch "$out/.nojekyll"
echo "built $out"
