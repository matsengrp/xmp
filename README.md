# xmp: exact parsimony with XMP and the MinMax Squeeze

This repository revives two exact maximum-parsimony (MP) programs for DNA
alignments, both from Barbara Holland's group. They now build with current
compilers, and tests show that they give the same output as the original
code.

- **`fastdnamp` (XMP)** finds all most parsimonious trees by branch and
  bound. It works up to about 25–40 taxa, depending on the data.
- **`mms`** computes the MinMax Squeeze, a lower bound on the MP score that
  does not depend on a tree.

The two programs bracket the MP score. Any tree gives an upper bound, and
mms gives a lower bound. If the two bounds are equal, the tree is a most
parsimonious tree.

## What this fork is

This is a fork of github.com/wtwhite/xmp, and it keeps that history. Will
White put the XMP code there in 2020, as it stood in 2010, with an MIT
license. He also fixed crashes in the TBR search and added the mms 1.5
sources as a zip. `master` was that repository until this fork's first
changes.

The fork changes the build, not the algorithms:

- One CMake build makes both programs. Before, XMP did not build with
  GCC 14 or later, and the mms 1.5 Makefile failed for missing headers.
- The source changes are only what the compilers need: pointer casts,
  missing headers, and two mms functions that could return no value.
  `git log` gives each change.
- `tests/golden/` holds the output of the original code. `ctest` checks
  that the current build gives the same output. `tests/README.md` tells how
  the original code was built and how its output was checked.
- CI builds with GCC 13, GCC 14 and Clang, and runs the tests.

Not changed: the known bugs (see [Known issues](#known-issues)) and the code
style. The Windows code is kept but not built. The MPI version builds only
on request (`TARGETMULTI`) and has not been tested since 2010.

## Layout

| path | contents |
|---|---|
| `xmp/` | XMP sources (`fastdnamp`) |
| `mms/` | mms 1.5 sources, with `mms/LICENSE` |
| `third_party/useful_libs/` | two files from Will White's `useful_libs` |
| `tests/` | golden outputs, the test script, a Fitch scorer |
| `data/` | test alignments from the original repository |
| `docs/` | Will White's development notes, his SPIN model of the MPI protocol, and the mms help page |

## Lineage and license

**XMP** is by Will White and Barbara Holland:

> W. T. J. White and B. R. Holland (2011). Faster exact maximum parsimony
> search with XMP. *Bioinformatics* 27:1359–1367.
> <https://doi.org/10.1093/bioinformatics/btr147>

The XMP code has Will White's MIT license (`LICENSE`). The two files from
`useful_libs` (github.com/wtwhite/useful_libs) also have an MIT license.

**The MinMax Squeeze** is by Barbara Holland, Katharina Huber, David Penny and
Vincent Moulton:

> B. R. Holland, K. T. Huber, D. Penny and V. Moulton (2005). The MinMax
> Squeeze: guaranteeing a minimal tree for population data. *Molecular
> Biology and Evolution* 22:235–242. <https://doi.org/10.1093/molbev/msi010>

It applies the Partition Theorem of Hendy, Foulds and Penny (1980): the sum of
the exact MP scores of the parts of any column partition is a lower bound on
the MP score. Pierson et al. (2006, <https://doi.org/10.1093/molbev/msl063>)
used a rewritten, faster MinMax Squeeze program for 127 mtDNA genomes.

`mms` version 1.5 (2006) is a C++ program. Its source headers name Glenn
Conner as author, and one file names Tim White. Glenn Conner wrote `mms` as
a summer student in Barbara Holland's group. The original sources carry no
license statement. On 2026-12-09 Barbara Holland agreed to the release of
the updated code under the MIT license (`mms/LICENSE`). Glenn Conner could
not be reached.

## Build and test

You need CMake 3.20 or later, C17 and C++17 compilers, and Python 3 (for
the tests).

```
cmake -S . -B build
cmake --build build
ctest --test-dir build
```

This makes `build/fastdnamp` and `build/mms`. Each prints its version and the
git SHA of the checkout and the build type with `--version`, for example
`mms 1.5 (f5fdd3b) Release`; a fastdnamp built with `-DDEBUG=ON` adds `DEBUG`.
CMake records the SHA when it configures the build, so reconfigure after a
`git pull`. A build from a tarball reports `unknown` unless you configure it
with `-DXMP_GIT_SHA=<sha>`.

CMake options for `fastdnamp`:

| option | default | effect |
|---|---|---|
| `DEBUG` | OFF | Print debugging output on stdout and stderr |
| `MEASURE` | ON | Count operations and print statistics at the end of a run |
| `TARGETMULTI` | OFF | Build the MPI parallel version (untested since 2010) |

The tests compare the output with `tests/golden/`. These outputs come from
the original 2010 and 2006 sources. `tests/README.md` tells how they were
made and how they were checked with an independent Fitch scorer and, for
one longer run, PAUP\*.

## Use

```
fastdnamp [options] alignment.phy
```

The input is a PHYLIP DNA alignment. Gaps (`-`) count as missing data, and
IUPAC ambiguity codes count as sets of bases. This is PAUP\*'s
`GAPMODE=MISSING`. Run `fastdnamp` with no arguments to see the main options.
Useful ones:

- `-r` writes Newick trees, not NEXUS.
- `-b <n>` sets an initial upper bound.
- `--seed=<n>` fixes the random seed (0, the default, picks one).
- `--updatesecs=<n>` sets the progress interval (0 turns it off).

`fastdnamp` writes the file `restBound.txt` into the working directory.

## mms

```
mms alignment=x.phy [iterations=5] [nochanges=5] [seed=n] [tree=t.tre] ...
```

`docs/mms_help.htm` is the original help page and lists all arguments.

**mms reads `-` and every IUPAC code as its own state.** Its bound is
therefore a bound on that scoring, not on the gaps-as-missing score of
`fastdnamp` or PAUP\*. On `data/its/its10.phy`, mms gives 39, but the
optimum with gaps as missing is 35. For a bound on the usual score, give mms
only columns of A, C, G and T: `tests/strip_acgt.py` removes the other
columns. mms also rejects files with CRLF line endings.

## Known issues

- **The branch and bound does not start from the TBR tree's score.**
  `fastdnamp` first builds a greedy tree and then improves it with TBR. On
  `data/measure/mt-10.phy`, TBR finds a tree of length 16181, but the search
  starts from the greedy tree's 16211. It then scores all 2,027,025 trees on
  10 taxa. The result (16179) is still exact.
- The FASTC and BASIC Fitch implementations in the code segfault, so the
  build uses only the 64-bit implementation (FASTC64).
- `mms` with `upper=` or `tree=` ends with `Error: argument "upper" is not
  a string` and exit status 1, after it has printed its results.
- The MPI version has not been built or tested since 2010.
- The Windows sources (`*_win.c`, SSE2 assembly) are kept but not built or
  tested.
- `fastdnamp` with no arguments does not list all its options.
