# AGENTS.md

## Tests

- `ctest --test-dir build` runs `golden_xmp` (about 1 s), `golden_mms`
  (about 32 s) and the two `version_*` checks (instant).
- To regenerate the golden outputs:
  `tests/run_golden.sh xmp build/fastdnamp tests/golden`, and the same with
  `mms build/mms`.
- `run_golden.sh` sorts trees with `LC_ALL=C`. A list sorted in another
  locale has a different line order and fails on CI.
- `.gitignore` ignores `*.out` everywhere except `tests/golden/`. A new
  `.out` file elsewhere is silently left out of `git add`.
- Full runs on its36 take 34 min (`data/measure/its36.phy`) and 14 min
  (`data/mms_its36/its36_nomissambig.dat`). They are not in the tests.

## fastdnamp

- It writes `restBound.txt` into the working directory. Run it from a
  scratch directory, not the repo.
- With `-DDEBUG=ON`, debug text goes to stdout, mixed with the trees.
- The progress, bounds and "Found tree ... with score" lines go to stderr.
- By default it lists every tied optimal tree, which can take hours on
  data with many ties (a 17-sequence, 7-site part of the rotavirus
  alignment did not finish in 10 min). `-m 1` keeps one tree and is still
  exact (110 s there). With `-q` it prints no score: score the tree with
  `tests/fitch.py`.

## mms

- It rejects CRLF line endings with `invalid character ''`. Several files
  in `data/` are CRLF; strip `\r` first.
- It reads `-` and each IUPAC code as its own state. Use
  `tests/strip_acgt.py` for a bound on the gaps-as-missing score.
- With `upper=` or `tree=` (which sets `upper`), it exits with status 1
  after printing its results (`argument "upper" is not a string`).
- One pass on 4,084 variable sites and 243 taxa (larch dengue_denv4) takes
  2.6 h, and the time grows as about (variable sites)^2.2. Measurements:
  `/fh/fast/matsen_e/matsen/xmp-mms-poc/2026-12-09/`.
