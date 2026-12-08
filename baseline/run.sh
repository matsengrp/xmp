#!/usr/bin/env bash
# Regenerate the baseline outputs into <out-dir>; compare with: diff -r baseline/golden <out-dir>
# Usage: baseline/run.sh <work-dir from build.sh> <out-dir>
# Only inputs that finish in seconds are here. The its36 runs (about an hour each) are in README.md.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(cd "$1" && pwd)
out=$(mkdir -p "$2" && cd "$2" && pwd)
xmp="$work/xmpbuild/fastdnamp"
mms="$work/mms/mms_source/distribution/mms"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$out/xmp" "$out/mms"

# fastdnamp prints debug text on stdout before the trees; keep the Newick trees only, sorted.
run_xmp() {  # name phylip
  (cd "$tmp" && "$xmp" -r --seed=1 --updatesecs=0 "$2" 2>"$tmp/$1.err") |
    grep -oE '\([^;]*\);' | sort > "$out/xmp/$1.trees"
  grep -oE 'with score [0-9]+' "$tmp/$1.err" | tail -1 | sed 's/with score //' > "$out/xmp/$1.score"
}

# mms rejects CRLF line endings, so give it an LF copy.
run_mms() {  # name phylip [extra args...]
  local name=$1 aln=$2; shift 2
  tr -d '\r' < "$aln" > "$tmp/mms_$name.phy"
  (cd "$tmp" && "$mms" alignment="mms_$name.phy" seed=1 "$@" > "$out/mms/$name.out" 2>&1) || true
}

for f in data/quick_test/two_incompat_sites_of_weight_2.phy data/its/its10.phy data/its/its15.phy measure/mt-10.phy; do
  run_xmp "$(basename "$f" .phy)" "$repo/$f"
done

# mms reads '-' and IUPAC codes as extra states, so compare the tools on ACGT-only columns.
for b in its10 its15; do
  python3 -I "$repo/baseline/tools/strip_acgt.py" "$repo/data/its/$b.phy" "$tmp/${b}_acgt.phy"
  run_xmp "${b}_acgt" "$tmp/${b}_acgt.phy"
  run_mms "${b}_acgt" "$tmp/${b}_acgt.phy" iterations=20 nochanges=10
done
run_mms its10 "$repo/data/its/its10.phy"
run_mms its15 "$repo/data/its/its15.phy"

# The run behind mms_1.5/log.txt, with a fixed seed (log.txt used an unknown seed on Windows).
tr -d '\r' < "$repo/mms_1.5/a_tree.tre" > "$tmp/a_tree.tre"
run_mms its36_nomissambig "$repo/mms_1.5/its36_nomissambig.dat" tree=a_tree.tre generatepart=likelygroup iterations=1000
