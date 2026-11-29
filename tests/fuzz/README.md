# Temporal property targets

The recurrence target also checks a composed local-zone model with gap/fold
starts, non-hour shifts, source and UTC exclusions, inclusions and PERIOD endings.
Its independent model, deterministic corpus, seed provenance and resource scopes
are described in [the local recurrence evidence](../local_recurrence/README.md).

The test roots `tests/core_suite/main.roc`, `tests/civil_suite/main.roc` and
`tests/interpretation_suite/main.roc` combine eighteen properties using
[roc-star](https://github.com/lukewilliamboswell/roc-star), bound by path to a
local checkout until it is released.
Core groups precision, spans, coverage, retention, events and nano POSIX; civil groups Gregorian,
arithmetic, calendars, clock, nano clock, offsets and nano local; interpretation groups
zones, patterns, recurrence, descriptions and interchange. The runner builds each selected suite
once and uses `--target=NAME` for each member's examples, replay and search.
Property packages keep their pure generators and checks beside reusable
`*Target.roc` modules, with no duplicated examples.
`dependency.json` records the platform directory, relative to the repository
root, and the roc-star revision measured. The runner checks that every target
names that path and records the digest of the checkout's host library with the
evidence. Pin the release URL and archive digest here once roc-star is released.

Targets encode semantic laws against independently written bounded models.
Readable boundary examples use `Fuzz.example` beside each app declaration;
`Fuzz.saved` is reserved for discovered binary regressions whose exact entropy
or storage shape matters. Nominal input types expose the platform codecs, so
named logical inputs and generated entropy exercise the same property.
Named examples execute in fresh processes and compare reviewed allocation
observations under `baselines/` before exploration. Reports retain input hashes,
complete metrics, accepted/rejected counts and platform/compiler provenance.
Measured executables are built with `--no-cache` after the source check to
exclude persistent compiler-cache artifacts from the allocation profile.
The runner rejects zero accepted inputs, missing baselines and incomplete
evidence. See [baseline scope and reproduction](baselines/README.md).

## Deterministic models and proofs

The integration gate runs these roots with `roc test PATH --no-cache`.
Roots that use roc-star share the platform binding. Outcome checks through the
public package accompany the symbolic arithmetic and finite histories.

| Root | Contract and domain |
| --- | --- |
| [spec_precision](../spec_precision/main.roc) | R01, R03, R04 and R14. Solve checks span width and accumulation cutoffs and finds witnesses for Dec rounding and aggregate iCalendar duration overflow. Public cases include disconnected coverage whose enclosing hull overflows and an iCalendar duration whose individually representable fields overflow in combination. |
| [spec_coverage](../spec_coverage/main.roc) | R03, R04 and R12. Model checks all reachable abstract histories for seven intervals over five unit cells, capacities 0–3, and one retained preview. A separate replay resumes the actual builder returned at capacity. Four cells between signed I64 limits also check canonical algebra and whole-member queries over widths that can overflow. |
| [spec_recurrence](../spec_recurrence/main.roc) | R11 and R12. Model covers two windows over one finite daily rule with COUNT, inclusions and exclusions. It exhausts up to three changing-budget reads, then drains both the active and retained cursors against an independent list of dates. |
| [spec_nano_local](../spec_nano_local/main.roc) | R01 and R05. Solve checks every clock count on the two partial Gregorian days at the signed I64 nanosecond limits. Public text fixtures check each exact limit and its nearest out-of-range label. |
| [spec_nano_posix](../spec_nano_posix/main.roc) | R01 and R02. Solve proves the exact signed microsecond interval whose product with 1,000 fits an I64 nanosecond carrier. Both public nominal conversions check the limits and adjacent values against I128 products. |
| [spec_zone_selection](../spec_zone_selection/main.roc) | R07 and R12. Model projects an 18-cell timeline forward through five fixed segments. It checks a selection with three disjoint runs, varying segment and member limits, and retention of earlier continuations. A gap fixture checks completion with a zero-member cap. |
| [spec_calendar_evidence](../spec_calendar_evidence/main.roc) | R12 and R13. Model uses one or four civil second cells around a synthetic fold. It checks the exact earliest decisive prefix under changing limits and retention of a partially examined query. |
| [spec_timed_cursor](../spec_timed_cursor/main.roc) | R11 and R12. Model pauses and resumes a two-segment fold while classifying a rule start or explicit inclusion. It checks shrinking candidate capacity, the retained classification branch, and first, last and unique-occurrence policies. |
| [spec_zone_classification](../spec_zone_classification/main.roc) | R07 and R12. Model checks classification across six segments with two exact matches and two gap witnesses. Both kinds of evidence count toward retained capacity. Saved and active cursors recover the witnesses and the same fold policies. |
| [spec_zone_admission](../spec_zone_admission/main.roc) | R01, R07 and R12. A possible offset absent from the observed table distinguishes signed axis overflow from narrower provider validity. Public point and half-open selection queries check both signed edges in Gregorian and Julian. |
| [spec_all_day_resume](../spec_all_day_resume/main.roc) | R10–R12. Model shares one zone work budget across two events at a synthetic dateline jump, preserves the skipped day's identity, and resumes the pending date from active and saved cursors. A separate case checks the shared date work budget. |
| [spec_period_order](../spec_period_order/main.roc) | R05 and R11. Solve finds a weekly index that would wrap to period zero in a U64 product. Public cases distinguish period-start ordering from construction of a whole frame and check week numbering at both Gregorian provider limits. Ordered clock tuples and linear rank counts check candidate indexing and subdaily slices across the epoch. |
| [spec_timed_ending_state](../spec_timed_ending_state/main.roc) | R07, R11 and R12. Model changes budgets while a fold or gap ending is pending and an inclusion is queued. Both active and retained schedules recover the chosen calendar anchor, the coordinate tail, and the queued explicit ending. |
| [spec_ixdtf_prefixes](../spec_ixdtf_prefixes/main.roc) | R14. A table of shortest valid completions checks each adjacent raw byte budget. It distinguishes a partial key that can still grow, a committed key that must repeat a critical value, and a critical flag on the zone alone. |
| [spec_rrule_fields](../spec_rrule_fields/main.roc) | R11 and R14. Signed year-day selectors check leap-year DATE output and filter secondly, minutely, and hourly candidates across the epoch. The fixtures check canonical field order and specific syntax, range and frequency errors. |

## Generated properties

Each property package wires the platform to a separate pure type module (`PrecisionCase`,
`SpanCase`, `CoverageCase`, `GregorianCase`, `ArithmeticCase`, `CalendarCase`, or `NanoClockCase`). Generators and semantic checks live in those
modules; the runner records their source hashes along with the root and public
package modules. Moving code into type modules does not change the saved-input
decoders, and the named-case replay checks validate that contract.

| Target | Domain and property |
| --- | --- |
| `precision-v1` | R01: all signed I64 coordinates/displacements with extra limit/zero cases; checked addition/subtraction against I128; microsecond-aligned nanoseconds and deliberate precision errors; nearest rounding bounded by half a microsecond with even ties; comparison operators against raw I64 order and dictionary lookup for equal boundaries. |
| `spans-v1` | R03: all signed endpoint coordinates, deliberate invalid constructors, and valid ordered spans; all 13 relation predicates and inverses against endpoint order, plus an enumerated small-domain membership/overlap oracle. |
| `coverage-v2` | R04: two lists of up to sixteen spans with starts in [-8, 8] and integer widths in [1, 17]; every integer point in [-9, 26] checks construction, union, intersection, difference, finite complement, count and width against raw-field membership; algebraic laws and owned/shared/sliced inputs; dictionary lookup across equal canonical values and whole-span iterator output. |
| `gregorian-v1` | R05: full Gregorian provider day range with endpoint/year-zero bias; coordinate and field round trips, independent next-day field progression, malformed fields and out-of-provider coordinates. An independent month-length walk checks the first and last day of every month at each generated year. Fixed tests enumerate a complete 400-year cycle and translate its sequential day counter across year zero and near both provider limits. |
| `arithmetic-v1` | R05: full provider years with endpoint/year-zero bias; years ±2, months ±24 and days ±60 against a field-walking oracle for Reject/Clamp/Carry; I64 extreme components assert range failures. The model shares Gregorian month/leap conventions but neither production civil conversion nor month-index arithmetic. |
| `calendars-v1` | R06: full Julian provider coordinates with endpoint/epoch bias; cross-calendar shared-day equality vs description identity, Gregorian overlap range errors, Julian four-year periodicity, unsupported-name rejection, local calendar conversion preserving clock labels and distinguishing position from description. Independent generated Julian oracle modules anchor the conversion algorithm. |
| `descriptions-v1` | R02/R07/R13–R14: full-day decimal grids at all six fractional resolutions, hour/minute/second/day widths and midnight carries; independently constructed two-segment gap/fold preimages, zero-work stops and resumptions; qualification set preservation under reordering/sharing, omitted-component and duplicate-scope errors, and no inferred certain coverage from qualifiers. Finite alternative truth is compared with direct cell enumeration, including singleton/duplicate models, endpoint adjacency and resumptions. Paired and independent interval models are checked by explicit enumeration of valid pairs over up to six boundary values, including I64 extremes, every membership breakpoint and inconsistent/empty evidence. |
| `clock-v1` | R01/R07/R08: numeric positions from -1 through 86400000000; explicit range errors, field reconstruction, microsecond adjacency and ordering. An exhaustive field-counter oracle independently checks all 86,400 seconds at three fractional positions. |
| `nano-clock-v1` | R01/R02/R14: nanosecond positions from -1 through 86400000000000, each with its whole-microsecond floor and the rounding tie above it; explicit range errors, field reconstruction, nanosecond adjacency and ordering. Shortest and nine-digit text come from an independent digit model, and a tenth digit must fail. Each `to_clock` policy and `split_microseconds` are compared with integer quotient and remainder by 1000, including the 24:00 range error. Unit tests add an exhaustive field counter for all 86,400 seconds. |
| `nano-posix-v1` | R01/R02/R08: signed I64 nanosecond positions and displacements, checked shifts and differences against widened integer arithmetic, and signed rounding against adjacent microsecond lattice points. |
| `nano-local-v1` | R01/R02/R14: signed I64 naive Gregorian counts checked against independent half-open day cells, negative epoch decomposition and exact export. |
| `offsets-v1` | R01/R07/R08: full I64 POSIX coordinates with limit bias and full I32 offsets; both calendar projections, exact round trips, explicit offset sign and final range errors; immutable rule lookup against an independent step-function model, including excluded validity endpoints. RFC 3339 section 4.2 supplies a separate sign-convention fixture. |
| `events-v1` | R10: up to twelve spans with source-order U64 identities, bounded numeric starts/widths; independent cell membership verifies contributor partitions, coverage projection and disconnected clipping, with duplicate-ID rejection and retained/shared source entries. |
| `patterns-v1` | R11 candidate layer: full Gregorian years with limit/year-zero bias, monthly intervals 1–3 and period indices 0–6; month-field walking verifies period bounds, and an independently enumerated 400-year weekday cycle checks signed month-day/weekday-position intersections. Zero selectors and out-of-range exclusive ends must fail explicitly. Fixed/source oracle cases cover the other date-selector combinations. |
| `recurrence-v1` | R11–R12/R14: 2024–2025 monthly schedules on day 31 or the last Monday, intervals 1–3, COUNT 1–6, duplicate inclusions, exclusions and query starts in every month. An independent month-table/weekday walk builds the finite set before query filtering. Native resumptions with 1–128 work steps and one output slot, and equivalent parsed RFC date values, must yield exactly that set. Duplicate COUNT parts must fail. Generated positive RFC H/M/S durations lower through TimedOccurrence and agree with an independent integer-second sum, without zone work; canonical text reparses semantically and malformed suffixes fail. The schedule model alternates native ending overrides with parsed ICalPeriod additions, preserving existing inclusions, source identities and UTC-grid widths under resumption. A separate half-hour grid with a forward or backward offset jump filters native UntilBoundary results against a piecewise arithmetic model, with one zone segment per resumption. Fixed tests add UNTIL, positive positions, zero/reduced buffer limits and provider endpoints. |
| `zones-v1` | R07: two synthetic transitions imported through the structural database adapter, offsets -2 through 2 seconds, local labels within a complete finite rule domain and arbitrary microsecond fractions; classification, explicit occurrence policies, snapshot provenance/re-resolution and half-second selection membership compared with independent timeline-cell enumeration. Fixed fixtures add three-occurrence folds, a skipped local day and incomplete-domain errors. |

The `interchange-v1` target covers R01–R02/R13–R14 through EdtfDate and
OffsetTimestamp. It generates Gregorian years 1900–2100, valid dates, three
date resolutions, four qualification choices, offsets from -23:59 to +23:59
and zero through six fractional digits. An independent year/month counter from
1900 predicts POSIX boundaries, sharing Gregorian leap rules but no production
date-conversion algorithm. Native fields and source resolution are checked
separately from canonical round trips. Invalid dates, incomplete prefixes,
out-of-profile offsets, leap seconds and seventh fractional digits require
specific errors. Generated inputs also drive each fixed-field byte mutation,
valid short prefixes and mixed-fault cases that pin syntax, range, leap-second,
offset and precision error precedence.
The mutations remain ordinary inputs and must return their structured errors.
Four synthetic corpus patterns exercise this generator; they are not minimized
discoveries. Module unit fixtures independently transcribe LOC date/qualification
examples and RFC 3339/9557 offset facts, and cover the
four-digit year endpoints outside this generated domain. Each generated input
also drives a bounded direct-construction formatter grid at years 0000 and 9999,
all seven fractional widths and unasserted UTC, asserted UTC and extreme offsets.
Expected text uses decimal conversion and zero padding independently of the
formatter's ASCII buffer algorithm, including retained values and fractions
with leading and trailing zeroes.

The same unchanged generator also drives ExactInterval and Ixdtf. Independent
one-second spans check exact interval parsing and computed-span serialization;
a fixed pair reverses local-label order while retaining valid resolved order.
IXDTF cases retain ordered elective annotations and fractional width, compare
constant-zone projection with integer offset arithmetic, require explicit
context, and distinguish numeric assertion conflicts from unasserted UTC.
Re-resolution changes presentation under new supplied rules while the old
snapshot retains its result and both keep the same instant. Unsupported calendar
presentation and critical tags fail explicitly; fixed RFC module fixtures cover
annotation grammar, critical duplicates and alias provenance separately.

The coverage target compares native spans with an independent unit-cell scan
of generated raw inputs. The scan derives maximal runs without calling native
coverage normalization, retaining every gap between members.

The descriptions target checks Gregorian and Julian native identity, fractional
resolution and provider year limits. Generated qualification flags are supplied
in reverse scope order and compared with an independently ordered list.
Duplicate scopes and qualifiers on omitted components must fail.

Description explanation checks compare typed facts with generated calendar,
clock and fractional-resolution fields, and require scoped qualifications and
an explicit model requirement. Interchange explanation checks compare snapshot
position facts with the independent date-count oracle and retain unsupported
calendar presentation as a separate fact. Both exercise zero/small fact and byte
budgets; incomplete rendering must never report `Complete`. Exact-interval facts
are compared with independently calculated POSIX endpoints and the original
source offsets and fractional widths, including reversed local-label order.
RFC primitive facts retain local/UTC form, endpoint roles and separate calendar
days and coordinate seconds; PERIOD facts do not infer a zone or expand a
recurrence. These checks do not parse diagnostic prose to establish temporal
meaning or establish allocation bounds.

Snapshot properties compare positions and offsets with the independent integer
model and retain source/presentation facts. A five-microsecond synthetic rule
table changes its offset one microsecond after the queried point. Another table
reuses the same name, version and current result with a different later offset.
The snapshots retain both tables distinctly and answer the later query with the
modeled offset; equality and dictionary lookup preserve the distinction.

Civil snapshot checks use independent two-second fold and gap models. Generated
shifts preserve First/Last/MatchingOffset policy, modeled boundary positions,
empty/disconnected coverage and mixed Gregorian/Julian endpoint identities. The
expected preimages come from the declared piecewise integer offset function.

The recurrence target also compares `next`, stopped/resumed scalar folds and
Roc `Iter` chunks with its independent calendar set and ordered weighted sum.
Each traversal must preserve the same dates and respect work/output budgets.

Bounds apply before production calls. None of the targets discards expected
structured error paths. The small-domain coverage oracle complements full-range
boundary/span checks and deterministic extreme-width package unit tests.
It is not an allocation measurement or evidence of Wasm support.

The calendar interoperability target also checks year/month description bounds
across both provider ranges, including their signed limits, against independent
bounded enumeration of valid fields (at most 372 candidate dates per year).

## Curated inputs and replay contract

`coverage/subtraction-inner-loop-stop` retains a 16-byte reduction of an
allocation leak found while upgrading to `nightly-2026-10-18-1df370f`.
Its SHA-256 is `06cd81b7bbf093eedd1bcc6dd47ea6b2d2ecadce2ce7668a257c77a3916d0928`.
The generator is `coverage-v2` at commit
`d976acb7dbcfeff56dcd09c57ef51b87e0245763`, with roc-fuzz 0.4.3 at
`1abb6f0f76fc3ed6016cdf5da4e16e8ed1cfdfc4`, LLVM speed / x64musl.
The original search used seed 1, 10,000 runs / 5 seconds, 256-byte inputs,
256 MB RSS and a two-second per-input timeout. `coverage minimize` reduced the
47-byte discovery to this input; it is not claimed globally minimal.
The same source/input passes on October 9 and reports one leaked allocation
on October 18. A public-API probe isolates the leak to `Coverage.difference`;
placing its right-start stop bound in the loop condition removes it without
changing the subtraction law or asymptotic cost. The test still uses the
independent unit-cell oracle, sharing checks and algebraic laws above.
Replay with `blueprint run fuzz -- --operation replay --targets coverage`.
The readable endpoint regression lives beside `Coverage.difference`'s unit
tests; this raw input additionally exercises the fuzz host's leak detector.

Named boundary inputs state caller meaning directly: signed limits, adjacent
endpoints, invalid bounds, empty or duplicate collections, touching spans,
provider limits, gap/fold transitions and small resumption budgets. The span
root declares all thirteen Allen relations around the anchor [0, 3); the
property compares public predicates with independent endpoint inequalities.
These examples are not substitutes for generated exploration.

Campaigns seed their disposable corpus from the exact prepared named inputs
reported by roc-fuzz, after checking their hashes and byte limits. Additional
findings live in the ignored evolving corpus until minimized and deliberately
retained. Ordinary replay and searches never rewrite source examples or
regression witnesses.

Raw-to-typed decoding depends on the target generator and roc-fuzz revision.
Changing field order, generator choice, or the platform can change its meaning.
Bump the target's `-v1` name on such changes, review `show` output, and retain
the old generator/revision or migrate named semantic regressions deliberately.
Do not treat printed `show` text as the raw replay format.

`corpus/lifecycle_fixed/byte-42` is the single byte `0x2a`. Its provenance is the
failure lifecycle exercised on 2026-09-05, compiler
`nightly-2026-09-04-c125b82`, LLVM speed backend with `--fuzz`, `arm64mac`, roc-fuzz
revision `ec137edcf0fa2530e3dbb175fec4ddff5281cc6d`. The deliberately failing
`tests/lifecycle/main.roc` drives the pure check that asserted byte 42 was forbidden. Seed `before*after`, seed
number 1, 100-run/5-second bounds produced exit 77 and a saved reproducer;
`show`, `replay`, and `minimize` reduced it to `[42]`. The fixed harness accepts
all bytes and replays it successfully. This verifies the failure pipeline; it
is intentionally separate from the passing semantic targets and is not claimed
as a roc-time bug. The lifecycle check repeats these assertions in normal CI.

The offsets target also drives `ICalDateTime` with generated whole-second labels
on the days immediately before and after the epoch. An independent integer-second
grid checks UTC boundaries, local values must require context, canonical text
retains UTC/local form, and numeric-offset suffixes are rejected.

## Execution scope

The default gate verifies Linux x86-64/musl using LLVM speed with `--fuzz` and
the pinned platform. Named allocation baselines identify their compiler, target
and profile. Other host/profile combinations need their own reviewed baseline
and execution evidence; historical runs do not establish current portability.

Typed seed mutations are admitted against each bounded model's declared input
domain before the property executes. Generated malformed public inputs within
that domain are still checked for their structured errors. Domain-admission
unit checks live beside their properties. Searches must report
nonzero accepted inputs; finite budgets do not establish exhaustive correctness.
Runnable commands live in CONTRIBUTING.md and `scripts/fuzz.roc`.

Selection explanation properties use those independent fold/gap preimages to
check stored boundary policies, canonical members and source calendar identity.
Collection budgets of zero, one and eight distinguish limited evaluation from
complete empty coverage. Rendering completeness is checked independently of the
typed evaluation status, with zero/tiny output budgets and out-of-range fact
indexes. Fact access does not reinterpret the saved context.

Recurrence declaration facts are checked against the same independently modeled
monthly/date and timed inputs before querying. Expected anchors, pre-exclusion
COUNT, normalized inclusions/exclusions and selector fields come from generated
inputs and small explicit models, not diagnostic prose. Subdaily checks separate
unrestricted limiting fields from effective expansion fields and preserve the
anchor microsecond. RFC fixtures distinguish floating local UNTIL from UTC/zoned
POSIX UNTIL using the independent 1970-01-02 epoch anchor, and preserve durations,
PERIOD declarations and adapter policy. Zero/tiny/full rendering budgets and
out-of-range fact indexes supplement these semantic checks without expanding
unbounded rules.

The interchange target also checks EDTF intervals through CalendarInterval and
EdtfInterval. Generated endpoints keep independent year/month/day resolutions;
an independent bounded month enumeration checks provable unqualified reversal.
Unknown and explicitly open endpoints remain distinct, qualified reverse-looking
labels do not invent a tolerance, and zero/one-fact explanation budgets remain
limited. The existing interchange-v1 input decoder and pinned platform are
unchanged. LOC sourced meanings and model boundaries are documented in
[interchange evidence](../interchange/README.md).

## Runner and evolving corpus

`blueprint run fuzz -- ...` runs the Roc driver on `roc-stable`; `ROC_NIGHTLY`
selects the separate package compiler. The driver validates the pinned platform,
keeps compiler and target stdout/stderr separately, and records source, runner,
corpus and platform identities beside each search. Unsupported hosts, launch
errors, signals, output limits and process deadlines fail explicitly.

Local searches reuse `.roc-time-tmp/fuzz/persistent`. Each target starts from
that evolving corpus plus its prepared named examples. Named examples refresh
their seed slots and are never changed by exploration. A successful search
replaces its persistent corpus after validating at most 10,000 ordinary files of
at most 256 bytes each. Missing corpora start fresh. Failure artifacts and raw
command logs remain separate from this corpus.

The PR gate uses 100 runs and one search second per target, plus curated replay
and the failure lifecycle within the main CI job. Longer campaigns run locally,
for example `blueprint run fuzz -- --operation all --runs 10000000 --seconds 120 --seed 20260905`.
A process deadline or missing completion record never counts as successful
bounded execution.

Fuzz builds use `--opt=speed`: `nightly-2026-10-28-bad769b` rejects
`roc build --fuzz --opt=dev` because fuzz instrumentation requires the LLVM
backend (`speed` or `size`). The bounded PR workload is smoke evidence, not a
performance measurement. Ordinary executable checks still use development
builds, with optimized variants retained where backend behavior is tested.


The recurrence target also applies a last-supported-year date model and a
two-segment zone fixture that varies an explicit start before a gap. The
interchange target varies years, dates, and fractions across committed endpoint
and annotation delimiters. These properties check independently expected
results and errors even when the added suffix is incomplete.
