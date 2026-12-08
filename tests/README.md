# Golden outputs and the baseline they come from

`golden/` holds outputs of the original XMP and mms 1.5 sources, built with
as few changes as possible before any modernization. The current build must
reproduce them:

```
ctest --test-dir build                        # runs the next line
tests/run_golden.sh xmp build/fastdnamp
```

## How the original sources were built

At commit 90aafcb, `baseline/build.sh <work-dir>` builds the original
sources (then in `src/` and `mms_1.5/mms 1.5.zip`), and `baseline/run.sh`
writes `golden/`. To rebuild them:

```
git worktree add ../xmp-baseline 90aafcb
../xmp-baseline/baseline/build.sh <work-dir>
```

The script builds both tools with as few changes as possible:

- **XMP (`fastdnamp`).** It needs Will White's `useful_libs`
  (github.com/wtwhite/useful_libs, commit `ce5e463`). Both CMake files need
  `-DCMAKE_POLICY_VERSION_MINIMUM=3.5`, because CMake 4 rejects their
  `CMAKE_MINIMUM_REQUIRED(VERSION 2.6)`. There are no source edits. GCC 13
  gives 140 warnings: 131 `-Wincompatible-pointer-types` (most in `tbr.c`,
  `common.c` and `yanbader.c`) and 2 `-Wimplicit-function-declaration`.
  GCC 14 and later make both kinds errors.
- **mms.** The original Makefile fails because headers are missing
  (`<cstring>`, `<algorithm>`). The script adds them with `-include` and adds
  `-fpermissive` for one `const char*` conversion. There are no source edits.

Tested with GCC 13.3, CMake 4.3, and Ubuntu 24.04 on x86-64.

## What the golden outputs check

`run_golden.sh` takes about 1 s for XMP. Two runs give identical output.
`golden/xmp/` holds each input's sorted optimal trees and score.
`golden/mms/` holds the full mms output with `seed=1`. These were made by
`baseline/run.sh` at commit 90aafcb; the mms test will run once the mms
sources are in the build.

| input | sites | XMP optimum | mms max lower bound |
|---|---|---|---|
| `data/quick_test/two_incompat_sites_of_weight_2.phy` | 4 | 6 | (mms rejects CRLF) |
| `data/its/its10.phy` | 607 | 35 | 39 (gaps as states; see below) |
| `data/its/its15.phy` | 607 | 57 | 65 (gaps as states; see below) |
| `data/measure/mt-10.phy` | 10539 | 16179 | 12515 (not in `golden/`: slow) |
| its10, ACGT-only columns | 597 | 31 | 31 |
| its15, ACGT-only columns | 594 | 51 | 51 |

An independent Fitch scorer (`fitch.py`, gaps as missing, IUPAC codes
as sets) gives the score XMP reports for every output tree.

## Long runs (not in the tests)

| run | result | time |
|---|---|---|
| `fastdnamp -r --seed=1 data/measure/its36.phy` | 233; 62,370 optimal binary trees | 34 min |
| `fastdnamp -r --seed=1 data/mms_its36/its36_nomissambig.dat` (LF copy) | 195; 459,270 optimal binary trees | 14 min |
| `mms alignment=its36_nomissambig.dat tree=a_tree.tre generatepart=likelygroup iterations=1000 seed=1` | max bound 187 | 32 s |

PAUP\* branch and bound gives 233 for its36 with gaps as missing
(`data/its/its36_paup_bandb.tre`, 2004). XMP agrees.

`data/mms_its36/log.txt` is an mms run on `its36_nomissambig.dat` with the
`a_tree.tre` options above. Its header matches ours line for line: initial
bound 138, tree bound 195, difficulty 0.6718. The run itself cannot be
replayed. Its CRLF line endings show that it came from the Windows build,
which uses the MSVC `rand()`. We emulated that `rand()` and tried seeds
0–999. None reproduces its first pass, so the run probably used the default
clock seed. The distributions of the per-pass maximum bound agree instead:

| bound | 177 | 178 | 179 | 180 | 181 | 182 | 183 | 184 | 185 | 186 | 187 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| log.txt (1000 passes) | 4 | 11 | 62 | 166 | 237 | 224 | 154 | 104 | 27 | 11 | 0 |
| ours, seed=1 | 5 | 22 | 69 | 142 | 229 | 248 | 156 | 81 | 36 | 11 | 1 |

A χ² test of homogeneity gives χ² = 12.5, df = 10, p = 0.25. The tail counts
are small, so treat this as a rough check.

## Things to know before using these tools

- **mms reads `-` and every IUPAC code as its own state.** On alignments with
  gaps or ambiguity codes, its bound applies to that scoring, not to the
  gaps-as-missing score from XMP or PAUP. That is why its10 gives 39 > 35.
  Use ACGT-only alignments (`strip_acgt.py`), as Holland et al. (2005) did.
- **mms rejects CRLF line endings** ("invalid character '' in alignment").
- **mms with `tree=` always ends with exit status 1** and prints
  `Error: argument "upper" is not a string`. log.txt ends with the same line.
- **XMP writes debug text to stdout before the trees**, because the CMake
  option `DEBUG` is on by default. `run.sh` keeps only the Newick trees.
- **XMP does not pass the TBR tree's score to the branch and bound.** On
  mt-10, TBR finds a tree of length 16181. The search starts from the greedy
  tree's 16211 and scores all 2,027,025 trees on 10 taxa.
