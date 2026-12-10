#!/usr/bin/env bash
# Compare a tool's output with tests/golden.
# Usage: tests/run_golden.sh xmp <path to fastdnamp> [out-dir]
#        tests/run_golden.sh mms <path to mms> [out-dir]
# With out-dir, the outputs are kept there (use it to regenerate tests/golden).
set -euo pipefail
export LC_ALL=C  # sort order must not depend on the locale
tool=$1
bin=$(realpath "$2")
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
out=${3:-$tmp/out}
mkdir -p "$out/$tool"

# fastdnamp writes restBound.txt into the working directory, so run it in $tmp.
# It prints debug text on stdout before the trees; keep the Newick trees only, sorted.
run_xmp() {  # name phylip
  (cd "$tmp" && "$bin" -r --seed=1 --updatesecs=0 "$2" 2>"$tmp/$1.err") |
    grep -oE '\([^;]*\);' | sort > "$out/xmp/$1.trees"
  grep -oE 'with score [0-9]+' "$tmp/$1.err" | tail -1 | sed 's/with score //' > "$out/xmp/$1.score"
}

# mms rejects CRLF line endings, so give it an LF copy.
run_mms() {  # name alignment [extra args...]
  local name=$1 aln=$2; shift 2
  tr -d '\r' < "$aln" > "$tmp/mms_$name.phy"
  (cd "$tmp" && "$bin" alignment="mms_$name.phy" seed=1 "$@" > "$out/mms/$name.out" 2>&1) || true
}

case $tool in
  xmp)
    for f in data/quick_test/two_incompat_sites_of_weight_2.phy data/its/its10.phy \
             data/its/its15.phy data/measure/mt-10.phy; do
      run_xmp "$(basename "$f" .phy)" "$repo/$f"
    done
    for b in its10 its15; do
      python3 -I "$here/strip_acgt.py" "$repo/data/its/$b.phy" "$tmp/${b}_acgt.phy"
      run_xmp "${b}_acgt" "$tmp/${b}_acgt.phy"
    done
    ;;
  mms)
    # mms reads '-' and IUPAC codes as states; the _acgt inputs have neither.
    for b in its10 its15; do
      python3 -I "$here/strip_acgt.py" "$repo/data/its/$b.phy" "$tmp/${b}_acgt.phy"
      run_mms "${b}_acgt" "$tmp/${b}_acgt.phy" iterations=20 nochanges=10
      run_mms "$b" "$repo/data/its/$b.phy"
    done
    # The run behind data/mms_its36/log.txt, with a fixed seed. mms exits with
    # status 1 after any run with tree=; run_mms ignores the status.
    tr -d '\r' < "$repo/data/mms_its36/a_tree.tre" > "$tmp/a_tree.tre"
    run_mms its36_nomissambig "$repo/data/mms_its36/its36_nomissambig.dat" \
      tree=a_tree.tre generatepart=likelygroup iterations=1000
    ;;
  *) echo "unknown tool: $tool" >&2; exit 2 ;;
esac

# mms prints its wall-clock time ("completed in 00:00:00"); a slow runner differs there.
diff -r -I 'completed in [0-9:]*$' "$here/golden/$tool" "$out/$tool"
echo "golden $tool: all outputs match"
