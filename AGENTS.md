# Working on roc-time

## What belongs in the repository

Everything we commit must earn its place. Keep material that helps someone use,
maintain, or verify the repository and makes sense without the context of the
original change. Use comments to explain invariants, surprising choices, and
constraints that still apply. Preserve historical context only when it helps a
future reader make a decision. Leave other history in Git and delete material
when it stops serving a purpose.

## Sources of truth

- Read [design.md](design.md) before changing temporal behavior or public APIs. Its requirements R01–R16 are architectural contracts.
- If an active project or task has a plan under `planning/`, read it before working on that scope. Plans do not silently override the design.
- `design.md` is the enduring ideal architecture, not an implementation tracker. Edit it only for a new or changed requirement, an invalidated assumption, or a necessary clarification of an architectural contract. State that reason when changing it. Landing a feature, choosing an internal algorithm, passing tests or collecting measurements does not by itself justify a design edit. Keep API details in module documentation, workflows in CONTRIBUTING.md, and reproducible evidence in tests/tooling.
- Completed-work history belongs in Git commits. Do not duplicate commit narratives, test-run logs, milestone inventories or benchmark transcripts in the design or plans. Active plans retain only unfinished deliverables, dependencies, unresolved decisions and information needed to finish them; delete obsolete entries rather than moving them to another document.
- This file contains methodology and guardrails. CONTRIBUTING.md provides contributor setup and workflows. README introduces package capabilities and usage. Keep each document focused on that role.
- Two compilers are in use. The packages and examples float on the latest nightly, with no `roc` header field anywhere; `ROC_NIGHTLY` can select its executable. Automation scripts run on `roc-stable`, named in `Blueprint.roc` and pinned by `Blueprint.lock`. Never use `roc-stable` to check, test or bundle the packages, and report `roc version` with results rather than assuming which nightly is on PATH.
- Write new automation as Roc scripts under `scripts/` following [CONTRIBUTING.md](CONTRIBUTING.md#scripts), with pure logic and `expect` tests in `scripts/src/`. Do not add Python or shell automation.
- Keep disposable binaries, downloaded sources, generated probes, and raw exploratory outputs under ignored `.roc-time-tmp/`. Preserve architectural contracts in the design and reproducible checks in tests or tooling; do not require ignored files to understand a decision.

## Method

1. Identify the affected requirement IDs and a realistic caller scenario. State input domain, successful result, failure cases, range, and expected cost before implementing.
2. Try to break the proposal. Include a smallest counterexample involving an endpoint, an ambiguous interpretation, sharing/allocation, or a limit as appropriate. Resolve material findings in the design or implementation; record outstanding task-specific findings in an existing plan when useful.
3. Implement a vertical slice through the real package. Validate public construction once, then preserve invariants internally. Avoid a second interpretation engine for a new parser or adapter.
4. Add meaningful executable evidence using the property-based testing method below, alongside scenario fixtures and compile-failure cases as applicable. Tests that only restate the implementation are insufficient for semantic claims.
5. Run the relevant checks, then report exact commands, results, limitations, and remaining questions. Update an existing task plan when relevant. Mark work complete only when its acceptance criteria are met.

Resolve routine engineering choices within the authorized task. These rules do not introduce an approval step for ordinary edits. If a design contract needs to change, update the design and explain the semantic consequence alongside the implementation rather than silently weakening it.

## Discrete project plans

Use `planning/` only for a concrete project or task that benefits from a written plan. Do not create it for generic checklists, architecture summaries, broad future roadmaps, or transcripts of completed reviews. Small changes do not require a plan.

Use a descriptive filename without a number prefix. A useful plan states the objective, scope, dependencies, specific unresolved decisions, deliverables, and completion criteria. Include implementation detail or evidence only when it helps finish that task; link to design requirements instead of duplicating them.

At completion, incorporate only newly established architectural contracts into `design.md`; keep useful verification in tests or tooling. Do not migrate implementation history into the design. Remove the plan when it no longer adds value. Completed plans normally disappear; Git retains their history. Put a still-relevant implementation invariant beside its code, rather than retaining a completed plan as a log. Do not create an empty directory or placeholder index just to preserve this convention.

## Semantic guardrails

- Use the chosen signed I64 microsecond representation for resolved boundaries and elapsed quantities; default to 64-bit machines. Keep nominal domain distinctions. Reject sub-microsecond input by default; require explicit rounding for precision reduction. No floating-point endpoints, silent overflow, hidden precision reduction, or integer infinity sentinels.
- Keep coordinate domains, calendar quantities, elapsed quantities, events, and coverage distinct. Do not use structural/raw numeric equality where the domain contract requires extent or identity comparison.
- Do not silently assume UTC, use the machine's zone, replace an unsupported calendar with Gregorian, choose a fold occurrence, or convert incomplete evaluation into an empty success.
- Do not resolve arbitrary civil selections by taking their earliest and latest endpoints. Preserve disconnected coverage and distinguish selection from appointment semantics.
- Keep interpretation context explicit and immutable. No implicit clock reads, network calls, global provider registry, or unbounded cache in the core.
- Preserve recurring-series state across query windows and resumptions. Clamped calendar addition is not an implementation of RFC recurrence rules.
- Public malformed data returns structured errors. Do not hide failures with invented dates, default spans, catch-all empty results, or unchecked casts. Use internal unchecked operations only under documented, tested invariants.
- Review public types against Roc's static-dispatch conventions using the package compiler: equality/order, hashing, iteration, inspection and literals where their meaning is defined. Preserve domain distinctions and checked failures; operator convenience must not silently introduce overflow, units, an epoch or a timezone. Literal adapters must use real validated constructors/parsers, and serialization must preserve the semantic format rather than expose opaque backing records.
- Keep `to_inspect` concise, semantic and bounded. Debug inspection must not resolve zones, enumerate recurrences or materialize selections. Detailed explanation uses shared semantic facts with explicit context, work limits and incomplete/unsupported outcomes; neither diagnostic prose nor display formatting is a persistence format. Follow [the design contract](design.md#inspection-explanation-and-presentation).
- Unsupported feature scopes remain explicit. Do not claim all of ISO, EDTF, RRULE, leap-aware time, or Allen reasoning based on a narrower implementation.

## Examples and evidence

- Maintain `examples/` as focused, realistic applications demonstrating public package capabilities from a caller's perspective. Cover the implemented capabilities broadly across the collection while keeping each application centered on one useful task. Prefer clear inputs, meaningful results and ergonomic flow over assertion-heavy demonstrations; test fixtures, exhaustive cases and harnesses belong under `tests/`.
- Give each application its own folder and name its entrypoint `main.roc`, for example `examples/coverage/main.roc`. Put most pure domain logic in a separate capitalized type module; keep the app root focused on inputs, effects and presentation. Use the same layout for test applications so multiple app or test roots can drive pure cores. Type modules expose a matching nominal type and associated items, as described in the [Roc language reference](https://github.com/roc-lang/roc/blob/main/docs/langref/modules.md#type-modules).
- Examples depend on the packages by relative path and are never rewritten for a release; each release's examples archive is built from them. When moving or adding example applications, update their expected output and documentation links, and verify the application both in place and through the release dry run.
- Label future API snippets as proposed. Formatting/parsing acceptance proves syntax only. Stubs or mocks of the intended library do not prove that a usage works.
- When a feature lands, promote its design scenario to an executable example or test using the actual public modules. Update user/API documentation as needed; do not annotate the design with implementation status.
- Use fixed zone/calendar fixtures with provenance. Include synthetic transition fixtures for edge cases; do not depend on the host's current database.
- Use Tempo as a source of ideas and differential cases, not the sole correctness oracle. Retain credit to Kip Cole and contributors. Record upstream file/revision and applicable notices when adapting implementation code.
- For compile-failure tests, check the intended diagnostic; a failure caused by an unrelated missing import is not evidence of domain safety.

## Property-based testing

[roc-star](https://github.com/lukewilliamboswell/roc-star) is the default property-based testing platform for temporal implementation work. For changes to temporal semantics, add or extend a test root under `tests/` through the real public modules. Where generated testing is unsuitable, explain the alternative executable evidence. Until roc-star is released, `tests/fuzz/dependency.json` names the local checkout's platform directory and the revision measured; each fuzz test must name that exact path. Update the record and test declarations together when deliberately upgrading the dependency. `scripts/fuzz.roc` is the single runner for builds, replay, bounded searches, and failure-lifecycle checks. See [contributor guide](CONTRIBUTING.md#tests) for commands.

Treat newly discovered invariants as executable properties. A finding from a code
review, bug report, or failed experiment should name the general law, the inputs
that can falsify it, and the independent expectation. Extend the existing
public-API target when it can express the law. Add a target to the appropriate
suite when the law needs a different input model. In review, ask where the law
runs in CI. If generated testing cannot express it, document the reason and the
executable evidence that checks it.

- Generate the interaction that failed, and vary the inputs that matter. A
  generator that exercises gaps and inclusions separately provides no evidence
  about a gap after a valid inclusion. Keep the smallest counterexample as a
  named example or curated regression, and show it fails on the unfixed
  behavior. Run the property with a bounded search in addition to replay.
- Identify the applicable requirements in the test inventory or review notes. Use test comments to explain the input domain, preconditions, and independent expectation. Keep targets narrow and deterministic, with explicit interpretation fixtures and bounded input sizes and work.
- Generate useful valid inputs directly and deliberately include signed limits, adjacent endpoints, empty collections, duplicates, and touching/overlapping spans as applicable. Exercise owned, shared, and sliced collections where ownership can affect behavior. Small exhaustive models complement exploration across the full supported range.
- Test malformed public inputs for the required structured errors. Reject a generated input only when it is outside the property's domain; do not discard expected error paths or turn ordinary public errors into harness crashes.
- Check inverse and round-trip preconditions explicitly. Checked arithmetic may overflow in an intermediate step; clamped calendar arithmetic is not invertible; semantic round trips need not preserve source spelling. Pair algebraic laws with independent models or sourced fixtures so mutually consistent bugs can be detected.
- Reproduce and minimize failures, then preserve a readable deterministic regression using public APIs. Retain useful minimized raw inputs with target/generator, compiler, and roc-star revisions needed for replay. Keep disposable campaigns, binaries, downloads, and raw exploratory output under `.roc-time-tmp/`; curated regression inputs and their provenance belong in versioned tests.
- Run affected targets with explicit finite budgets and replay their saved regressions. Record exact commands, revisions, backend/target, seed, budgets, and results. Normal CI must build targets, replay curated regressions, and run bounded searches on supported hosts; longer campaigns supplement that gate, with unfinished automation work tracked in an active plan. Unsupported hosts and failed setup remain explicit limitations.

Fuzzing supplements fixed fixtures, compile-failure checks, public examples, and resource measurements. A passing campaign establishes evidence for its tested properties and budget, not exhaustive correctness, allocation bounds, or portability to untested backends.

### Spec-first models and proofs

- Start from a caller-visible contract and a failure the existing checks could
  miss. Identify the entry point that owns the contract, the facts it accepts,
  its structured errors and its observable result. Derive expectations from
  the contract using an independent representation or a different calculation.
- Use roc-star `Model` for interactions across calls. List events, reachable
  configurations and history bounds. Require meaningful goals and check
  whether the search exhausted the domain. Review shortest goal witnesses
  to check that they exercise the intended interaction. The state key must preserve every
  distinction that can affect later actions or observations, including
  retained values. Use `verify: EveryStep` when state rules must inspect
  every returned value before pruning duplicates. Use step rules for facts
  that depend on the incoming action.
  For an opaque cursor, a short complete action history can preserve progress
  that is absent from the latest public output. Bound the number of actions
  before using such a key. When an abstract key merges histories, replay a
  short caller sequence separately if it must consume a particular returned
  continuation.
  Choose inputs that distinguish budgets for supplied entries, retained
  results, and work across a batch. Duplicates and empty results can expose
  cases where these counts differ.
  For a pipeline, resume a partial item with later work queued and verify
  both results. A lost continuation can otherwise look like forward progress.
  When an immutable declaration changes while a cursor is live, resume the
  retained cursor and open a new one. Check the distinct results against
  the original and edited declarations.
- Add a generated walk when it reaches relevant histories beyond the
  deterministic search. An exhausted finite action grammar can run in a
  deterministic test root with no separate fuzz baseline.
  For a stateless query, use a direct fixture or bounded input grid when
  it exercises the same contract. Assert result ordering explicitly if
  membership observations can hide it.
  For interval algebra, use cells between chosen endpoints to cover wide
  coordinates with a small oracle. Cell membership needs only endpoint
  order, so the oracle can include intervals whose width overflows.
  When a limit applies after projection, pair cases where the projection
  moves the value into and out of the accepted range. Verify any error
  attribution exposed to callers.
  When a query discards declaration details, compare equal query answers
  from distinct declarations and check the retained details through a
  caller that uses them, such as a dictionary keyed by declaration identity.
  For `Incomplete` input, exhibit a valid completion within the remaining
  budget and check the adjacent budget where the completion cannot fit.
- Use roc-star `Solve` for fixed-width arithmetic. State the signedness,
  widths, preconditions and conflict budget. Check the exact verdict and pass
  concrete boundary cases or solver witnesses through the public API. When a
  proof encodes an arithmetic term separately, record how the public check
  connects it to actual behavior.
  A witness search can also find where an alternative calculation disagrees
  with the contract. State the ordering when claiming a smallest witness.
  Check the witness through the public entry point.
  If a proof is expensive, derive fixed anchors with exact arithmetic, then
  prove the decision over the variables within the boundary cells. Measure
  it in the test backend used by CI.
- Change one production decision in a scratch worktree and check that the new
  evidence detects the intended failure. Run the closest existing check on
  that mutation to see what the new evidence adds. Restore the production
  code, keep minimized regressions for real defects, and stop adding models
  when plausible remaining failures already have independent checks.
  [roc-pdf correctness-oracle method](https://github.com/lukewilliamboswell/roc-pdf/blob/75a9b4880838dd7cab7a4a55d4a655bc890b8a74/docs/testing.adoc#designing-correctness-oracles)

## Oracle evidence

Use at least one oracle when adding temporal behavior or changing an algorithm; this is a standing implementation requirement. Use the opt-in `scripts/oracles.roc` development comparisons, an independent bounded reference model, or sourced executable fixtures as appropriate. Establish the intended caller meaning from the design and primary evidence, then compare the public API against independently sourced expectations or a deliberately different bounded model. Round trips and agreement between libraries can preserve the same incorrect interpretation.

- Record what makes each oracle independent, its supported semantic intersection, shared assumptions and remaining gaps. Distinguish sourced facts, external-library outputs and model-derived extensions; never claim an oracle supports a domain it cannot represent.
- Pin source revisions, data, generators and adapters with provenance, integrity hashes and applicable notices. Review expected-result refreshes; never derive or automatically bless expectations from the package under test. Keep normal replay deterministic and independent of the host's clock, zone database or live network data.
- Generate bulk reference collections locally from pinned tools into ignored `.roc-time-tmp/` storage; retain generators, dependency pins, reviewed expected digests and small regressions in Git. External oracle comparisons are development tools, not routine PR CI. Compile each native fixture once, then let the Roc harness validate records, dispatch inputs with bounded parallelism and compare outputs in deterministic order. Pass case inputs, not their expected results, to the native operation under test. Generated data must match reviewed digests before replay; never derive expectations from the package under test. Dependency acquisition is explicit, integrity-checked and separate from offline generation/replay.
- Make comparison failures, missing results and setup failures fail visibly. Validate the harness with deliberately wrong results and malformed output. Minimize disagreements without discarding their preconditions, resolve them against the contract rather than majority vote, and preserve readable regressions.
- Treat functional comparisons, compile-time domain safety and measured resource behavior as distinct evidence. Report exact coverage and limitations; implementation work and outstanding harness acceptance belong in the active plan.

## Performance discipline

- For bounded or lazy APIs, add a regression with a large logical domain and a small consumption budget. Measure construction and first consumption separately; verify early stop, incomplete outcomes and resumption. Pair resource assertions with semantic observations and a failing control. Distinguish input storage, temporary buffers, materialized output and retained snapshots. An `Iter` signature or self-reported work count alone does not establish incremental execution; use allocation observations and bounded subprocess execution to catch hidden eager work.

- Measure construction, interpretation, core computation, and formatting separately, as well as end to end. Report compiler, backend, target, workload, ownership/sharing, warmup, samples, and observable outputs.
- Use the custom test fixture platform for executable allocation assertions and trace marks around observable operations. State counter scope and ownership; allocation/reallocation call counts and cumulative requested bytes are not live or retained memory. Keep runtime inputs and consume outputs so optimization cannot erase the workload. Verify failing assertions: optimized builds can remove `expect`, so use the always-active hosted assertion for optimized resource gates.
- Measure allocations and retained memory separately from time and process RSS. Inspect generated layout or instrument the platform before claiming exact record size or zero allocations.
- Vary input sizes and distributions to test complexity. Include owned/shared lists and retained slices. Preserve correctness checks while optimizing the chosen I64 implementation.
- Optimize only demonstrated costs. Do not add unsafe conversions, implicit caches, bespoke indexes, or compiler workarounds to improve a benchmark while changing its semantics.
- Investigate compiler defects with a minimal reproduction and report the affected task and limitation. Do not disguise an unsupported backend as a passing portability result.

## Verification and handoff

Keep unit `expect` tests in the implementation file. Run package unit tests once through `roc test package/main.roc`; the CLI discovers tests in its module graph. Do not create parallel `*Tests.roc` unit modules or loop over implementation modules in the default runner. Keep separate roots for executable applications, fuzzing, independent oracles and compile-failure scenarios. Place tests of composed behavior with the higher-level implementation so test imports do not introduce dependency cycles.

For code changes, run `roc check package/main.roc`, `roc test package/main.roc` and affected executable examples with the package compiler. Before handing off changes that affect package integration, run `blueprint run check`. A failed environmental step remains unverified until rerun successfully; report it accurately.

For documentation-only changes, review contracts and examples, check local links and Mermaid structure, and use the package compiler's formatter to validate new Roc sketch syntax. Do not run unrelated benchmarks or claim unimplemented sketches were typechecked. Keep unresolved API choices explicit; do not fill the package with scaffolding to make documentation appear executable.

Keep changes scoped. When commits are requested, create clean, coherent commits at verified milestones as work progresses; do not defer all changes to one final commit. Do not commit, publish, or contact upstream contributors unless requested. A final handoff states what changed, what was verified, and which material questions remain open.

## Documentation

Keep unfinished work in issues and release changes in release records. Preserve
required public anchors. Follow the
[shared documentation guidance](https://lukewilliamboswell.github.io/roc-automation/documentation.html#write-project-documentation).
