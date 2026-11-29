# Allocation observations

These host-specific baselines cover source-declared boundary examples and
retained regressions for all eighteen semantic targets. Typed example makers
produce the platform's logical input encoding; regression witnesses retain
their exact original bytes. Input hashes are checked in baseline entries and
replay reports.
The platform binding and revision are in [dependency.json](../dependency.json).

Scope: LLVM `--opt=speed --fuzz --no-cache`, profile `speed`, metric version
`roc-star-allocations/1` (renamed from `roc-fuzz-allocations/1` with the
same observations when the targets moved to roc-star). Linux `x64musl` and Apple Silicon `arm64mac` entries
use roc-fuzz 0.7.0 suites and `nightly-2026-11-18-a520eed`. The nanosecond entries were measured on
Apple Silicon macOS and in an x86-64 Ubuntu 24.04 Docker guest on Apple Silicon.
The Linux suite also matches these observations on roc-fuzz 0.8.0 with
`nightly-2026-11-24-ff5e544` for unchanged targets. Both interchange entries
use roc-fuzz 0.8.0 and `nightly-2026-11-25-d5a4f1e`. They reflect skipping the
duplicate check when an incomplete annotation has no earlier tag.
Each named property executes once in a fresh
process. Counters cover the platform's `$property` region, including the
property's independent models and assertions; they are not isolated production
API costs. Requested bytes are cumulative,
while entry/exit/peak live bytes describe the region's tracked allocations.
Owned input collections can be live at region entry and consumed by the property;
coverage/event examples therefore release entry allocations rather than ending
with the same live count. All accepted examples end with zero tracked live
allocations. These observations do not establish general allocation bounds, retained process
memory, portability, or performance. Existing native fixture resource assertions
remain a separate gate.

The runner checks each root and then builds its measured executable with the
compiler cache disabled. Cached compiler artifacts can change allocation
observations or make a build fail after a preceding check;
independent compilation removes that history from the measured executable's
inputs. Raw compiler arguments and diagnostics remain in the retained logs.
See [Roc issue #12930](https://github.com/roc-lang/roc/issues/12930) for the
check/build cache crash. This policy does not replace the fresh runtime process
or baseline comparison.

Intentional acceptance, after reviewing property inputs and observations:

```sh
ROC_NIGHTLY=/absolute/path/to/roc blueprint run fuzz -- --operation accept
ROC_NIGHTLY=/absolute/path/to/roc blueprint run fuzz -- --operation all --runs 100 --seconds 1 --seed 1
```

Ordinary replay/search checks never accept changes. Review baseline diffs rather
than automatically refreshing them for a compiler update. Add a reviewed entry
for another host/profile before claiming that combination passes. Disposable
quality reports and supervisor/native logs remain under `.roc-time-tmp/fuzz/`.
The failure lifecycle includes real changed-baseline and missing-baseline
controls; the first must stop exploration and fail, and the second must be
rejected by repository policy despite the platform's successful exit status.
