# AGENTS.md

## Tests

- `ctest --test-dir build` runs `golden_xmp` (about 1 s). On the `mms`
  branch it also runs `golden_mms` (about 33 s).
- To regenerate the golden outputs:
  `tests/run_golden.sh xmp build/fastdnamp tests/golden`.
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

## mms

- It rejects CRLF line endings with `invalid character ''`. Several files
  in `data/` are CRLF; strip `\r` first.
- It reads `-` and each IUPAC code as its own state. Use
  `tests/strip_acgt.py` for a bound on the gaps-as-missing score.
- With `upper=` or `tree=` (which sets `upper`), it exits with status 1
  after printing its results (`argument "upper" is not a string`).
- One pass on 4,000 variable sites and 243 taxa takes about 2.5 h; the
  time grows as about (variable sites)^2.2.
