import CivilDay
import SemanticFact
import ClockTime
import Coverage
import Calendar
import FixedOffset
import LocalDateTime
import PosixBoundary
import PosixSpan

## Immutable finite rules supplied by the caller; no registry or host lookup.
##
## Example
##
## Supply rules explicitly: use `from_database` with the optional zone-data
## package, or construct a bounded snapshot for an application's own clock schedule.
## Offsets are local minus timeline in seconds. A rules snapshot only interprets
## labels inside its declared validity; it never falls back to the machine's zone.
##
## For an ambiguous label, `RequireUnique` returns an error; `First`, `Last`, or
## `MatchingOffset` select an occurrence. `classification_cursor` separates bounded
## interpretation from choosing a result. `select` instead finds all coverage of a
## local-label range, which may be disconnected.
##
## ```roc
## import time.ZoneRules
## import time.FixedOffset
## import time.PosixSpan
## import time.PosixBoundary
## import time.GregorianDate
## import time.Calendar
## import time.ClockTime
## import time.LocalDateTime
##
## expect {
##     validity = PosixSpan.from_seconds({ start: -86400, end: 86400, rounding: RejectSubmicrosecond })?
##     rules = ZoneRules.Provider.new_bounded({
##         name: "UTC",
##         version: "fixed",
##         validity,
##         initial: FixedOffset.from_seconds(0),
##         transitions: [],
##         bounds: { minimum: 0, maximum: 0 },
##     })?
##     date = GregorianDate.from_fields({ year: 1970, month: 1, day: 1 })?
##     clock = ClockTime.from_microseconds_since_midnight(0)?
##     local = LocalDateTime.new({ date: Calendar.Date.from_gregorian(date), clock })
##     resolved = ZoneRules.resolve_occurrence(rules, { local, occurrence: RequireUnique })
##     resolved == Ok(PosixBoundary.from_microseconds(0))
## }
## ```
##
## When a batch returns `Limited`, resume the returned cursor with sufficient
## budgets. The cursor retains partial work; the batch exposes only complete
## classifications or coverage. Increase the capacity after a buffer limit.
ZoneRules :: {
	name : Str,
	version : Str,
	validity : PosixSpan,
	initial : FixedOffset,
	bounds : OffsetBounds,
	provenance : Provenance,
	transitions : List(Transition),
}.{

	## Structural input from the optional zone-data package. Boundaries and
	## transitions are POSIX seconds; offsets are signed seconds. from_database
	## validates schema, axis, future handling, provenance and finite table bounds.
	Database : {
		schema : U16,
		axis : Str,
		requested_name : Str,
		canonical_name : Str,
		source_version : Str,
		source_digest : Str,
		profile : Str,
		future_handling : Str,
		start_second : I64,
		end_second : I64,
		initial_offset : I32,
		minimum_offset : I32,
		maximum_offset : I32,
		transitions : List({ second : I64, offset : I32 }),
	}

	## Caller-supplied rules or database origin metadata. Database metadata records
	## the requested alias, canonical name, source digest and extraction profile.
	Provenance : [Supplied, DatabaseSource({ requested_name : Str, canonical_name : Str, source_digest : Str, profile : Str })]

	## An exact POSIX boundary and the new offset active from that boundary onward.
	Transition : { at : PosixBoundary, offset : FixedOffset }

	## Provider-guaranteed minimum/maximum offsets in seconds, including outside
	## the finite table. These bounds establish whether inverse queries are complete.
	OffsetBounds : { minimum : I32, maximum : I32 }

	## A complete rules definition for inspection or reconstruction with from_definition.
	## Boundaries and transition positions retain exact POSIX microseconds;
	## offsets/bounds retain whole seconds. Provenance is preserved in full.
	Definition : { name : Str, version : Str, validity : PosixSpan, initial : FixedOffset, bounds : OffsetBounds, provenance : Provenance, transitions : List(Transition) }

	## Complete inverse classification: no occurrence, one occurrence, or multiple
	## occurrences in increasing POSIX order. A gap is not an adjusted occurrence.
	Resolution : [Gap, Unique(PosixBoundary), Fold(List(PosixBoundary))]

	## Require one occurrence, select the earliest/latest, or require the stated
	## offset. These choices never silently adjust a gap.
	OccurrencePolicy : [RequireUnique, First, Last, MatchingOffset(FixedOffset)]

	## Validate structural zone-data input and retain its database provenance.
	## Reject unsupported schema, axis or future handling rather than guessing
	## their meaning; no provider lookup occurs.
	from_database : Database -> Try(ZoneRules, [UnsupportedSchema(U16), UnsupportedAxis(Str), UnsupportedFutureHandling(Str), MissingProvenance, EmptyName, EmptyVersion, TransitionOutsideValidity, UnorderedTransitions, InvalidOffsetBounds, OffsetOutsideBounds, EmptySpan, ReversedBounds, OutOfRange])
	from_database = |data| {
		if data.schema != 1 {
			return Err(UnsupportedSchema(data.schema))
		}
		if data.axis != "posix-seconds-1970" {
			return Err(UnsupportedAxis(data.axis))
		}
		if data.future_handling != "expanded-through-validity" {
			return Err(UnsupportedFutureHandling(data.future_handling))
		}
		if data.requested_name.is_empty() or data.source_digest.is_empty() or data.profile.is_empty() {
			return Err(MissingProvenance)
		}
		lower = database_boundary(data.start_second)?
		upper = database_boundary(data.end_second)?
		validity_value = PosixSpan.new({ start: lower, end: upper })?
		var $transitions = []
		for entry in data.transitions {
			at = database_boundary(entry.second)?
			$transitions = $transitions.append({ at, offset: FixedOffset.from_seconds(entry.offset) })
		}
		rules = Provider.new_bounded({ name: data.canonical_name, version: data.source_version, validity: validity_value, initial: FixedOffset.from_seconds(data.initial_offset), transitions: $transitions, bounds: { minimum: data.minimum_offset, maximum: data.maximum_offset } })?
		Ok({ ..rules, provenance: DatabaseSource({ requested_name: data.requested_name, canonical_name: data.canonical_name, source_digest: data.source_digest, profile: data.profile }) })
	}

	## Return the retained supplied/database origin metadata without a provider lookup.
	provenance : ZoneRules -> Provenance
	provenance = |rules| rules.provenance

	## Return the rules snapshot name; equal names do not imply equal transition data.
	name : ZoneRules -> Str
	name = |rules| rules.name

	## Return the supplied version label; it does not identify the rules by itself.
	version : ZoneRules -> Str
	version = |rules| rules.version

	## Return the half-open POSIX span over which the transition table is authoritative.
	validity : ZoneRules -> PosixSpan
	validity = |rules| rules.validity

	## Render the validity and transition count for diagnostics in constant work.
	## The package nightly reports duplicate definitions when this hook and the
	## nested cursor inspection hooks all use the name to_inspect.
	inspect_snapshot : ZoneRules -> Str
	inspect_snapshot = |rules| "ZoneRules(validity=${Str.inspect(rules.validity)}, transitions=${rules.transitions.len().to_str()})"

	## A transition's new offset applies at its exact boundary. O(log n) lookup.
	offset_at : ZoneRules, PosixBoundary -> Try(FixedOffset, [OutsideValidity])
	offset_at = |rules, boundary| {
		if boundary < PosixSpan.start(rules.validity) or boundary >= PosixSpan.end(rules.validity) {
			return Err(OutsideValidity)
		}
		var $low = 0.U64
		var $high = rules.transitions.len()
		while $low < $high {
			mid = $low + ($high - $low) // 2
			transition = rules.transitions.get(mid) ?? crash "ZoneRules.offset_at: midpoint is below transition count"
			if transition.at <= boundary {
				$low = mid + 1
			} else {
				$high = mid
			}
		}
		if $low == 0 {
			Ok(rules.initial)
		} else {
			transition = rules.transitions.get($low - 1) ?? crash "ZoneRules.offset_at: predecessor is in the table"
			Ok(transition.offset)
		}
	}

	## Project a resolved boundary into an explicitly selected calendar.
	## Returns its local label and actual offset with one offset lookup. A fold
	## needs no occurrence policy here: the supplied boundary selects the instant.
	## Cost is logarithmic transition lookup plus scalar projection.
	project : ZoneRules, { boundary : PosixBoundary, calendar : Calendar } -> Try({ local : LocalDateTime, offset : FixedOffset }, [OutsideValidity, OutOfRange])
	project = |rules, { boundary, calendar }| {
		offset = offset_at(rules, boundary)?
		local = FixedOffset.project(offset, { boundary, calendar })?
		Ok({ local, offset })
	}

	## Complete classification only when every possible candidate is covered.
	## Cost is a logarithmic transition lookup plus one step per segment that
	## meets the label's candidate range under the offset bounds.
	resolve : ZoneRules, LocalDateTime -> Try(Resolution, [OutsideValidity, OutOfRange])
	resolve = |rules, local| Ok(Classification.resolution(classify_near(rules, local)?))

	## A forward transition and its offsets before/after, retained as evidence of
	## a skipped local interval containing the classified label.
	GapTransition : { at : PosixBoundary, before : FixedOffset, after : FixedOffset }

	## A chosen POSIX coordinate and whether it was exact or used a pre-gap offset.
	## An adjustment retains the transition that justified it.
	BoundaryChoice : { boundary : PosixBoundary, adjustment : [Exact, BeforeGap(GapTransition)] }

	## Complete inverse evidence for one civil label under retained immutable rules.
	## Inspect resolution or choose an occurrence using explicit policies.
	Classification :: { rules : ZoneRules, local : LocalDateTime, resolution : Resolution, gaps : List(GapTransition) }.{

		## Return the complete gap/unique/fold result without rescanning transitions.
		resolution : Classification -> Resolution
		resolution = |value| value.resolution

		## Return the exact rules used to classify the label.
		rules : Classification -> ZoneRules
		rules = |value| value.rules

		## Return the original civil label being classified.
		local : Classification -> LocalDateTime
		local = |value| value.local

		## Forward transitions whose skipped local interval contains the label.
		## A synthetic table can contain several; never silently select one.
		gap_transitions : Classification -> List(GapTransition)
		gap_transitions = |value| value.gaps

		## Apply explicit policies to complete evidence, without rescanning rules.
		## First/last/gap choice is constant work; matching an asserted offset is
		## O(log n) in fold occurrences. Gap adjustment retains its transition.
		## MatchingOffset checks the pre-gap offset for an explicit gap adjustment.
		choose : Classification, { occurrence : OccurrencePolicy, gap : [RejectGap, UseOffsetBeforeGap] } -> Try(BoundaryChoice, [Gap, Ambiguous, AmbiguousGap, OffsetConflict, OutOfRange])
		choose = |value, policy| {
			match value.resolution {
				Gap => {
					if policy.gap == RejectGap {
						return Err(Gap)
					}
					transition = match value.gaps {
						[only] => only
						[] => crash "Complete gap classification crosses a forward transition"
						_ => return Err(AmbiguousGap)
					}
					match policy.occurrence {
						MatchingOffset(expected) => if expected != transition.before {
							return Err(OffsetConflict)
						}
						_ => {}
					}
					boundary = FixedOffset.resolve(transition.before, value.local)?
					Ok({ boundary, adjustment: BeforeGap(transition) })
				}
				Unique(boundary) => {
					match policy.occurrence {
						MatchingOffset(expected) => if FixedOffset.resolve(expected, value.local) != Ok(boundary) {
							return Err(OffsetConflict)
						}
						_ => {}
					}
					Ok({ boundary, adjustment: Exact })
				}
				Fold(boundaries) => {
					boundary = match policy.occurrence {
						RequireUnique => return Err(Ambiguous)
						First => classification_boundary_at(boundaries, 0)
						Last => classification_boundary_at(boundaries, boundaries.len() - 1)
						MatchingOffset(expected) => {
							candidate = match FixedOffset.resolve(expected, value.local) {
								Ok(found) => found
								Err(_) => return Err(OffsetConflict)
							}
							var $lower = 0.U64
							var $upper = boundaries.len()
							while $lower < $upper {
								middle = $lower + U64.div_trunc_by($upper - $lower, 2)
								if classification_boundary_at(boundaries, middle) < candidate {
									$lower = middle + 1
								} else {
									$upper = middle
								}
							}
							if $lower == boundaries.len() or classification_boundary_at(boundaries, $lower) != candidate {
								return Err(OffsetConflict)
							}
							candidate
						}
					}
					Ok({ boundary, adjustment: Exact })
				}
			}
		}

		## Summarize the label, result kind and evidence counts without listing candidates.
		to_inspect : Classification -> Str
		to_inspect = |value| {
			kind = match value.resolution {
				Gap => "Gap"
				Unique(_) => "Unique"
				Fold(matches) => "Fold(${matches.len().to_str()})"
			}
			"ZoneRules.Classification(${kind}, ${Str.inspect(value.local)}, gap_transitions=${value.gaps.len().to_str()})"
		}
	}

	## Per-call segment-work budget and total retained candidate capacity. Capacity
	## counts both matching occurrences and forward-gap evidence.
	ClassificationLimits : { max_segments : U64, max_candidates : U64 }

	## Segment work for this call, total buffered evidence, and a complete
	## classification or resumable cursor. Limited is not a gap classification.
	ClassificationBatch : {
		segments : U64,
		buffered : U64,
		status : [Complete(Classification), Limited({ cursor : ClassificationCursor, reason : [WorkLimit, BufferLimit] })],
	}

	## Immutable progress toward complete classification, retaining candidates and
	## gap evidence. Resume a Limited batch by collecting its returned cursor.
	ClassificationCursor :: {
		rules : ZoneRules,
		local : LocalDateTime,
		index : U64,
		lower : PosixBoundary,
		offset : FixedOffset,
		matches : List(PosixBoundary),
		gaps : List(GapTransition),
		done : Bool,
	}.{

		## Bind a civil label to rules after proving the full inverse range fits
		## validity. Construction does not scan transitions; collect performs bounded work.
		## Return OutsideValidity or OutOfRange instead of an incomplete classification.
		from_local : ZoneRules, LocalDateTime -> Try(ClassificationCursor, [OutsideValidity, OutOfRange])
		from_local = |rules, local| {
			earliest = FixedOffset.resolve(FixedOffset.from_seconds(rules.bounds.maximum), local)?
			latest = FixedOffset.resolve(FixedOffset.from_seconds(rules.bounds.minimum), local)?
			if earliest < PosixSpan.start(rules.validity) or latest >= PosixSpan.end(rules.validity) {
				return Err(OutsideValidity)
			}
			Ok({ rules, local, index: 0, lower: PosixSpan.start(rules.validity), offset: rules.initial, matches: [], gaps: [], done: Bool.False })
		}

		## One work unit visits one constant-offset segment and its ending
		## transition. Capacity includes matches and forward-gap evidence.
		## Shared cursor snapshots may copy retained buffers on append.
		collect : ClassificationCursor, ClassificationLimits -> Try(ClassificationBatch, [OutOfRange])
		collect = |initial, limits| {
			# Keep output buffers independently owned during the loop. Rebuilding
			# a whole cursor on each append retains an alias to its old buffer.
			rules = initial.rules
			local = initial.local
			var $index = initial.index
			var $lower = initial.lower
			var $offset = initial.offset
			var $matches = initial.matches
			var $gaps = initial.gaps
			var $done = initial.done
			var $segments = 0.U64
			while True {
				buffered = $matches.len() + $gaps.len()
				if buffered > limits.max_candidates {
					return Ok({ segments: $segments, buffered, status: Limited({ cursor: { rules, local, index: $index, lower: $lower, offset: $offset, matches: $matches, gaps: $gaps, done: $done }, reason: BufferLimit }) })
				}
				if $done {
					resolution = match $matches {
						[] => Gap
						[only] => Unique(only)
						_ => Fold($matches)
					}
					return Ok({ segments: $segments, buffered, status: Complete({ rules, local, resolution, gaps: $gaps }) })
				}
				if $segments == limits.max_segments {
					return Ok({ segments: $segments, buffered, status: Limited({ cursor: { rules, local, index: $index, lower: $lower, offset: $offset, matches: $matches, gaps: $gaps, done: $done }, reason: WorkLimit }) })
				}
				transition = rules.transitions.get($index)
				upper = match transition {
					Ok(entry) => entry.at
					Err(_) => PosixSpan.end(rules.validity)
				}
				candidate = FixedOffset.resolve($offset, local)?
				matched = candidate >= $lower and candidate < upper
				gap = match transition {
					Ok(entry) => candidate >= upper and FixedOffset.resolve(entry.offset, local)? < upper
					Err(_) => Bool.False
				}
				$segments = $segments + 1
				if (matched or gap) and buffered == limits.max_candidates {
					return Ok({ segments: $segments, buffered, status: Limited({ cursor: { rules, local, index: $index, lower: $lower, offset: $offset, matches: $matches, gaps: $gaps, done: $done }, reason: BufferLimit }) })
				}
				if matched {
					$matches = $matches.append(candidate)
				}
				match transition {
					Ok(entry) => {
						if gap {
							$gaps = $gaps.append({ at: upper, before: $offset, after: entry.offset })
						}
						$index = $index + 1
						$lower = upper
						$offset = entry.offset
					}
					Err(_) => {
						$done = True
					}
				}
			}
		}

		## Summarize retained progress and evidence counts without continuing classification.
		to_inspect : ClassificationCursor -> Str
		to_inspect = |state| "ZoneRules.ClassificationCursor(segment=${state.index.to_str()}, buffered=${(state.matches.len() + state.gaps.len()).to_str()})"
	}

	## Choose explicitly; gaps never silently move to another local label.
	resolve_occurrence : ZoneRules, { local : LocalDateTime, occurrence : OccurrencePolicy } -> Try(PosixBoundary, [Gap, Ambiguous, OffsetConflict, OutsideValidity, OutOfRange])
	resolve_occurrence = |rules, { local, occurrence: policy }| {
		value = classify_near(rules, local)?
		match Classification.choose(value, { occurrence: policy, gap: RejectGap }) {
			Ok(choice) => Ok(choice.boundary)
			Err(AmbiguousGap) => crash "RejectGap does not choose gap transitions"
			Err(Gap) => Err(Gap)
			Err(Ambiguous) => Err(Ambiguous)
			Err(OffsetConflict) => Err(OffsetConflict)
			Err(OutOfRange) => Err(OutOfRange)
		}
	}

	## Appointment between independently chosen occurrences, not a selection.
	appointment : ZoneRules, { start : { local : LocalDateTime, occurrence : OccurrencePolicy }, end : { local : LocalDateTime, occurrence : OccurrencePolicy } } -> Try(PosixSpan, [Gap, Ambiguous, OffsetConflict, OutsideValidity, OutOfRange, EmptySpan, ReversedBounds])
	appointment = |rules, { start, end }| {
		lower = resolve_occurrence(rules, start)?
		upper = resolve_occurrence(rules, end)?
		PosixSpan.new({ start: lower, end: upper })
	}

	## Preimage of the half-open local selection; never an endpoint hull.
	select : ZoneRules, { start : LocalDateTime, end : LocalDateTime } -> Try(Coverage, [EmptySelection, ReversedSelection, OutsideValidity, OutOfRange])
	select = |rules, { start, end }| {
		cursor = SelectionCursor.from_bounds(rules, { start, end })?
		batch = SelectionCursor.collect(cursor, { max_segments: U64.highest, max_members: U64.highest })?
		match batch.status {
			Complete(coverage) => Ok(coverage)
			Limited(_) => crash "Finite allocated zone table exhausted U64 limits"
		}
	}

	## Per-call segment-work budget and total capacity for canonical coverage members.
	## A resume may need a larger member cap to pass a BufferLimit.
	SelectionLimits : { max_segments : U64, max_members : U64 }

	## Per-call segment work and retained member count, with complete coverage or
	## a resumable cursor. Incomplete coverage is not exposed as a successful value.
	SelectionBatch : {
		segments : U64,
		buffered : U64,
		status : [Complete(Coverage), Limited({ cursor : SelectionCursor, reason : [WorkLimit, BufferLimit] })],
	}

	## Immutable progress through the complete preimage of a half-open civil range.
	## Fold components remain separate and gaps can contribute no coverage.
	SelectionCursor :: {
		rules : ZoneRules,
		start : LocalDateTime,
		end : LocalDateTime,
		index : U64,
		lower : PosixBoundary,
		offset : FixedOffset,
		builder : Coverage.SortedBuilder,
		done : Bool,
	}.{

		## Prove the full inverse range is covered before any segment is evaluated.
		## The opaque cursor binds the immutable rules and original local selection.
		from_bounds : ZoneRules, { start : LocalDateTime, end : LocalDateTime } -> Try(SelectionCursor, [EmptySelection, ReversedSelection, OutsideValidity, OutOfRange])
		from_bounds = |rules, { start, end }| {
			match LocalDateTime.compare_position({ left: start, right: end }) {
				Same => return Err(EmptySelection)
				After => return Err(ReversedSelection)
				Before => {}
			}
			earliest = FixedOffset.resolve(FixedOffset.from_seconds(rules.bounds.maximum), start)?
			latest_end = FixedOffset.resolve(FixedOffset.from_seconds(rules.bounds.minimum), end)?
			# End is excluded: equality with the upper validity boundary is safe.
			if earliest < PosixSpan.start(rules.validity) or latest_end > PosixSpan.end(rules.validity) {
				return Err(OutsideValidity)
			}
			Ok({ rules, start, end, index: 0, lower: PosixSpan.start(rules.validity), offset: rules.initial, builder: Coverage.SortedBuilder.empty, done: Bool.False })
		}

		## Resolve a complete calendar selection through the shared bounded cursor.
		## Construction does not scan transitions; collect applies explicit limits.
		## Fold components remain disconnected and gaps may contribute no coverage.
		from_calendar_value : ZoneRules, Calendar.Value -> Try(SelectionCursor, [OutOfRange, EmptySelection, ReversedSelection, OutsideValidity])
		from_calendar_value = |rules, value| {
			bounds = LocalDateTime.calendar_value_bounds(value)?
			SelectionCursor.from_bounds(rules, { start: bounds.start, end: bounds.end })
		}

		## Return the exact retained rules and original civil bounds without evaluating them.
		context : SelectionCursor -> { rules : ZoneRules, start : LocalDateTime, end : LocalDateTime }
		context = |cursor| { rules: cursor.rules, start: cursor.start, end: cursor.end }

		## One segment unit performs fixed offset arithmetic and one ordered
		## builder append. Rejected/empty segments still consume work. Shared
		## output appends can copy up to max_members retained spans. A zero
		## segment budget leaves a live cursor incomplete. A zero member cap
		## can complete a selection whose preimage is empty.
		collect : SelectionCursor, SelectionLimits -> Try(SelectionBatch, [OutOfRange])
		collect = |initial, limits| {
			rules = initial.rules
			start = initial.start
			end = initial.end
			var $index = initial.index
			var $lower = initial.lower
			var $offset = initial.offset
			var $builder = initial.builder
			var $done = initial.done
			var $segments = 0.U64
			while True {
				buffered = Coverage.SortedBuilder.member_count($builder)
				if buffered > limits.max_members {
					return Ok({ segments: $segments, buffered, status: Limited({ cursor: { rules, start, end, index: $index, lower: $lower, offset: $offset, builder: $builder, done: $done }, reason: BufferLimit }) })
				}
				if $done {
					return Ok({ segments: $segments, buffered, status: Complete(Coverage.SortedBuilder.to_coverage($builder)) })
				}
				if $segments == limits.max_segments {
					return Ok({ segments: $segments, buffered, status: Limited({ cursor: { rules, start, end, index: $index, lower: $lower, offset: $offset, builder: $builder, done: $done }, reason: WorkLimit }) })
				}
				transition = List.get(rules.transitions, $index)
				upper = match transition {
					Ok(entry) => entry.at
					Err(_) => PosixSpan.end(rules.validity)
				}
				span = selected_span($lower, upper, $offset, start, end)?
				$segments = $segments + 1
				match span {
					None => {}
					Some(selected) => {
						# The full result returns the unchanged builder, avoiding an
						# alias retained solely for reconstructing a limited cursor.
						appended = match Coverage.SortedBuilder.append_bounded($builder, { span: selected, max_members: limits.max_members }) {
							Ok(result) => result
							Err(_) => crash "Zone segments preserve output start order"
						}
						match appended {
							Full(original) => return Ok({ segments: $segments, buffered, status: Limited({ cursor: { rules, start, end, index: $index, lower: $lower, offset: $offset, builder: original, done: $done }, reason: BufferLimit }) })
							Added(updated) => {
								$builder = updated
							}
						}
					}
				}
				match transition {
					Ok(entry) => {
						$index = $index + 1
						$lower = upper
						$offset = entry.offset
					}
					Err(_) => {
						$done = True
					}
				}
			}
		}

		## Summarize cursor progress and buffered count without evaluating more segments.
		to_inspect : SelectionCursor -> Str
		to_inspect = |cursor| "ZoneRules.SelectionCursor(segment=${cursor.index.to_str()}, members=${Coverage.SortedBuilder.member_count(cursor.builder).to_str()})"
	}

	expect {
		# Synthetic rule fixture: timeline cells, independently enumerated.
		# Whole-second offsets need not imply whole-second transition positions.
		span = PosixSpan.new({ start: PosixBoundary.from_microseconds(-3), end: PosixBoundary.from_microseconds(4) })?
		initial = FixedOffset.from_seconds(0)
		changed = FixedOffset.from_seconds(1800)
		rules = Provider.new({
			name: "Synthetic/HalfHour",
			version: "fixture-v1",
			validity: span,
			initial,
			transitions: [
				{ at: PosixBoundary.from_microseconds(0), offset: changed },
				{ at: PosixBoundary.from_microseconds(2), offset: initial },
			],
		})?
		var $valid = Bool.True
		for (number, expected) in [(-3.I64, 0.I32), (-2, 0), (-1, 0), (0, 1800), (1, 1800), (2, 0), (3, 0)] {
			$valid = $valid and offset_at(rules, PosixBoundary.from_microseconds(number)) == Ok(FixedOffset.from_seconds(expected))
		}
		$valid and offset_at(rules, PosixBoundary.from_microseconds(-4)) == Err(OutsideValidity) and
			offset_at(rules, PosixBoundary.from_microseconds(4)) == Err(OutsideValidity)
	}

	expect {
		span = PosixSpan.new({ start: PosixBoundary.from_microseconds(0), end: PosixBoundary.from_microseconds(10) })?
		offset = FixedOffset.from_seconds(0)
		transition = { at: PosixBoundary.from_microseconds(5), offset }
		# Check errors by matching so ZoneRules need not define semantic equality.
		duplicate = match Provider.new({ name: "Synthetic", version: "v1", validity: span, initial: offset, transitions: [transition, transition] }) {
			Err(UnorderedTransitions) => Bool.True
			_ => Bool.False
		}
		outside = match Provider.new({ name: "Synthetic", version: "v1", validity: span, initial: offset, transitions: [{ at: PosixBoundary.from_microseconds(10), offset }] }) {
			Err(TransitionOutsideValidity) => Bool.True
			_ => Bool.False
		}
		duplicate and outside
	}

	## Snapshot diagnostics retain the finite domain and table size.
	expect {
		valid = PosixSpan.new({ start: PosixBoundary.from_microseconds(-1), end: PosixBoundary.from_microseconds(2) })?
		offset = FixedOffset.from_seconds(0)
		rules = Provider.new({ name: "Synthetic", version: "1", validity: valid, initial: offset, transitions: [{ at: PosixBoundary.from_microseconds(0), offset }] })?
		inspect_snapshot(rules) == "ZoneRules(validity=${Str.inspect(valid)}, transitions=1)"
	}

	## Construct and round-trip caller-supplied zone rules.
	Provider :: [].{

		## Validate named finite rules using the full I32 offset range as global bounds.
		## Reject empty names/versions or transitions outside validity or out of order.
		## Prefer new_bounded when the provider supplies tighter authoritative bounds:
		## full-range bounds require wider validity for complete inverse queries.
		new : { name : Str, version : Str, validity : PosixSpan, initial : FixedOffset, transitions : List(Transition) } -> Try(ZoneRules, [EmptyName, EmptyVersion, TransitionOutsideValidity, UnorderedTransitions, InvalidOffsetBounds, OffsetOutsideBounds])
		new = |{ name: name_value, version: version_value, validity: validity_value, initial, transitions }| Provider.new_bounded({ name: name_value, version: version_value, validity: validity_value, initial, transitions, bounds: { minimum: I32.lowest, maximum: I32.highest } })

		## Bounds are a provider guarantee, including outside this finite table.
		## Never infer global bounds merely from the offsets observed in the table.
		new_bounded : { name : Str, version : Str, validity : PosixSpan, initial : FixedOffset, transitions : List(Transition), bounds : OffsetBounds } -> Try(ZoneRules, [EmptyName, EmptyVersion, TransitionOutsideValidity, UnorderedTransitions, InvalidOffsetBounds, OffsetOutsideBounds])
		new_bounded = |{ name: name_value, version: version_value, validity: validity_value, initial, transitions, bounds }| {
			if bounds.minimum > bounds.maximum {
				return Err(InvalidOffsetBounds)
			}
			if FixedOffset.to_seconds(initial) < bounds.minimum or FixedOffset.to_seconds(initial) > bounds.maximum {
				return Err(OffsetOutsideBounds)
			}
			if name_value.is_empty() {
				return Err(EmptyName)
			}
			if version_value.is_empty() {
				return Err(EmptyVersion)
			}
			var $previous = PosixSpan.start(validity_value)
			for transition in transitions {
				if FixedOffset.to_seconds(transition.offset) < bounds.minimum or FixedOffset.to_seconds(transition.offset) > bounds.maximum {
					return Err(OffsetOutsideBounds)
				}
				if transition.at <= PosixSpan.start(validity_value) or transition.at >= PosixSpan.end(validity_value) {
					return Err(TransitionOutsideValidity)
				}
				if transition.at <= $previous {
					return Err(UnorderedTransitions)
				}
				$previous = transition.at
			}
			Ok({ name: name_value, version: version_value, validity: validity_value, initial, transitions, bounds, provenance: Supplied })
		}

		## Construct rules from a complete definition, validating names, ordering,
		## validity, offset bounds and provenance in O(n) transition work. The table
		## may remain shared. DatabaseSource requires second-aligned boundaries;
		## Supplied accepts exact microseconds. No provider lookup or authentication
		## of the declared database source or digest occurs.
		from_definition : Definition -> Try(ZoneRules, [EmptyName, EmptyVersion, TransitionOutsideValidity, UnorderedTransitions, InvalidOffsetBounds, OffsetOutsideBounds, MissingProvenance, ProvenanceNameMismatch, InvalidDatabaseAlignment])
		from_definition = |data| {
			rules = Provider.new_bounded({ name: data.name, version: data.version, validity: data.validity, initial: data.initial, transitions: data.transitions, bounds: data.bounds })?
			match data.provenance {
				Supplied => {}
				DatabaseSource(source) => {
					if source.requested_name.is_empty() or source.canonical_name.is_empty() or source.source_digest.is_empty() or source.profile.is_empty() {
						return Err(MissingProvenance)
					}
					if source.canonical_name != data.name {
						return Err(ProvenanceNameMismatch)
					}
					if I64.rem_by(PosixBoundary.to_microseconds(PosixSpan.start(data.validity)), 1000000) != 0 or
						I64.rem_by(PosixBoundary.to_microseconds(PosixSpan.end(data.validity)), 1000000) != 0 {
						return Err(InvalidDatabaseAlignment)
					}
					for transition in data.transitions {
						if I64.rem_by(PosixBoundary.to_microseconds(transition.at), 1000000) != 0 {
							return Err(InvalidDatabaseAlignment)
						}
					}
				}
			}
			Ok({ ..rules, provenance: data.provenance })
		}

		## Constant-time projection. Transition/string storage may remain shared;
		## names and version labels are not substitutes for the returned actual data.
		definition : ZoneRules -> Definition
		definition = |rules| {
			name: rules.name,
			version: rules.version,
			validity: rules.validity,
			initial: rules.initial,
			bounds: rules.bounds,
			provenance: rules.provenance,
			transitions: rules.transitions,
		}

		## Authoritative global offset bounds supplied at construction, not merely
		## the extrema observed inside this finite transition table.
		offset_bounds : ZoneRules -> OffsetBounds
		offset_bounds = |rules| rules.bounds
	}
}

selected_span = |lower, upper, offset, start, end| {
	candidate_start = FixedOffset.resolve(offset, start)?
	candidate_end = FixedOffset.resolve(offset, end)?
	clipped_start = if candidate_start > lower {
		candidate_start
	} else {
		lower
	}
	clipped_end = if candidate_end < upper {
		candidate_end
	} else {
		upper
	}
	if clipped_start < clipped_end {
		# Strict comparison establishes the constructor's nonempty invariant.
		span = match PosixSpan.new({ start: clipped_start, end: clipped_end }) {
			Ok(value) => value
			Err(_) => crash "internal clipped zone span invariant"
		}
		Ok(Some(span))
	} else {
		Ok(None)
	}
}

# Source units are seconds; do not narrow before scaling or wrap at I64 limits.
# Complete classification without a work budget. Every offset lies within the
# bounds, so every candidate lies in [earliest, latest]: a segment that ends at
# or before `earliest` or starts after `latest` yields neither a match nor gap
# evidence. Start at the segment holding `earliest` and stop after the one
# holding `latest`; the result equals collecting every segment from the start.
classify_near : ZoneRules, LocalDateTime -> Try(ZoneRules.Classification, [OutsideValidity, OutOfRange])
classify_near = |rules, local| {
	earliest = FixedOffset.resolve(FixedOffset.from_seconds(rules.bounds.maximum), local)?
	latest = FixedOffset.resolve(FixedOffset.from_seconds(rules.bounds.minimum), local)?
	if earliest < PosixSpan.start(rules.validity) or latest >= PosixSpan.end(rules.validity) {
		return Err(OutsideValidity)
	}
	var $low = 0.U64
	var $high = rules.transitions.len()
	while $low < $high {
		mid = $low + ($high - $low) // 2
		transition = rules.transitions.get(mid) ?? crash "ZoneRules.classify_near: midpoint is below transition count"
		if transition.at <= earliest {
			$low = mid + 1
		} else {
			$high = mid
		}
	}
	var $index = $low
	var $lower = PosixSpan.start(rules.validity)
	var $offset = rules.initial
	if $index > 0 {
		previous = rules.transitions.get($index - 1) ?? crash "ZoneRules.classify_near: predecessor is in the table"
		$lower = previous.at
		$offset = previous.offset
	}
	var $matches = []
	var $gaps = []
	while $lower <= latest {
		transition = rules.transitions.get($index)
		upper = match transition {
			Ok(entry) => entry.at
			Err(_) => PosixSpan.end(rules.validity)
		}
		candidate = FixedOffset.resolve($offset, local)?
		if candidate >= $lower and candidate < upper {
			$matches = $matches.append(candidate)
		}
		match transition {
			Ok(entry) => {
				if candidate >= upper and FixedOffset.resolve(entry.offset, local)? < upper {
					$gaps = $gaps.append({ at: upper, before: $offset, after: entry.offset })
				}
				$index = $index + 1
				$lower = upper
				$offset = entry.offset
			}
			Err(_) => {
				$lower = PosixSpan.end(rules.validity)
			}
		}
	}
	resolution = match $matches {
		[] => Gap
		[only] => Unique(only)
		_ => Fold($matches)
	}
	Ok({ rules, local, resolution, gaps: $gaps })
}

database_boundary : I64 -> Try(PosixBoundary, [OutOfRange])
database_boundary = |seconds| match I128.to_i64_try(seconds.to_i128() * 1000000) {
	Ok(micros) => Ok(PosixBoundary.from_microseconds(micros))
	Err(_) => Err(OutOfRange)
}

expect {
	rules = ZoneRules.from_database(test_zonedatabase_fixture({}))?
	ZoneRules.name(rules) == "Synthetic/Canonical" and
		ZoneRules.version(rules) == "source-v1" and
			ZoneRules.offset_at(rules, PosixBoundary.from_microseconds(-1)) == Ok(FixedOffset.from_seconds(0)) and
				ZoneRules.offset_at(rules, PosixBoundary.from_microseconds(0)) == Ok(FixedOffset.from_seconds(1800)) and
					ZoneRules.provenance(rules) == DatabaseSource({ requested_name: "Synthetic/Alias", canonical_name: "Synthetic/Canonical", source_digest: "test_zonedatabase_fixture-content-v1", profile: "synthetic-bounded" })
}

expect {
	good = test_zonedatabase_fixture({})
	test_zonedatabase_status({ ..good, schema: 2 }) == Err(UnsupportedSchema(2)) and
		test_zonedatabase_status({ ..good, axis: "tai-seconds" }) == Err(UnsupportedAxis("tai-seconds")) and
			test_zonedatabase_status({ ..good, future_handling: "last-offset-forever" }) == Err(UnsupportedFutureHandling("last-offset-forever")) and
				test_zonedatabase_status({ ..good, source_digest: "" }) == Err(MissingProvenance) and
					test_zonedatabase_status({ ..good, end_second: I64.highest }) == Err(OutOfRange) and
						test_zonedatabase_status({ ..good, start_second: 10, end_second: -10 }) == Err(ReversedBounds) and
							test_zonedatabase_status({ ..good, minimum_offset: 1 }) == Err(OffsetOutsideBounds) and
								test_zonedatabase_status({ ..good, transitions: [{ second: 10, offset: 0 }] }) == Err(TransitionOutsideValidity)
}

test_zonedatabase_fixture : {} -> ZoneRules.Database
test_zonedatabase_fixture = |_| {
	schema: 1,
	axis: "posix-seconds-1970",
	requested_name: "Synthetic/Alias",
	canonical_name: "Synthetic/Canonical",
	source_version: "source-v1",
	source_digest: "test_zonedatabase_fixture-content-v1",
	profile: "synthetic-bounded",
	future_handling: "expanded-through-validity",
	start_second: -10,
	end_second: 10,
	initial_offset: 0,
	minimum_offset: 0,
	maximum_offset: 1800,
	transitions: [{ second: 0, offset: 1800 }],
}

test_zonedatabase_status = |data| match ZoneRules.from_database(data) {
	Ok(_) => Ok({})
	Err(error) => Err(error)
}

# Two forward jumps can skip the same label in a synthetic rule table.
# Preserve both transition witnesses; a future adapter must not guess which
# pre-gap offset it should use. Buffer exhaustion must preserve the next jump.
expect {
	point = PosixBoundary.from_microseconds
	validity = PosixSpan.new({ start: point(-10000000), end: point(10000000) })?
	rules = ZoneRules.Provider.new_bounded({
		name: "Synthetic/RepeatedGap",
		version: "v1",
		validity,
		initial: FixedOffset.from_seconds(0),
		transitions: [
			{ at: point(0), offset: FixedOffset.from_seconds(2) },
			{ at: point(100000), offset: FixedOffset.from_seconds(-2) },
			{ at: point(200000), offset: FixedOffset.from_seconds(2) },
		],
		bounds: { minimum: -2, maximum: 2 },
	})?
	local = FixedOffset.project(FixedOffset.from_seconds(0), { boundary: point(1000000), calendar: Gregorian })?
	initial = ZoneRules.ClassificationCursor.from_local(rules, local)?
	zero = ZoneRules.ClassificationCursor.collect(initial, { max_segments: 0, max_candidates: 2 })?
	zero_valid = match zero.status {
		Limited(progress) => zero.segments == 0 and progress.reason == WorkLimit
		_ => False
	}
	limited = ZoneRules.ClassificationCursor.collect(initial, { max_segments: 4, max_candidates: 1 })?
	match limited.status {
		Complete(_) => False
		Limited(progress) => {
			finished = ZoneRules.ClassificationCursor.collect(progress.cursor, { max_segments: 2, max_candidates: 2 })?
			# Keep the input cursor shared across continuation. Its original gap
			# witness and blocked segment remain intact after the other branch.
			retained = ZoneRules.ClassificationCursor.collect(progress.cursor, { max_segments: 0, max_candidates: 2 })?
			retained_valid = match retained.status {
				Limited(stopped) => retained.buffered == 1 and retained.segments == 0 and stopped.reason == WorkLimit
				_ => False
			}
			match finished.status {
				Limited(_) => False
				Complete(value) => retained_valid and zero_valid and progress.reason == BufferLimit and limited.segments == 3 and finished.segments == 2 and
					ZoneRules.Classification.resolution(value) == Gap and ZoneRules.Classification.local(value) == local and
						ZoneRules.Classification.choose(value, { occurrence: First, gap: UseOffsetBeforeGap }) == Err(AmbiguousGap) and
							ZoneRules.Classification.gap_transitions(value) == [
								{ at: point(0), before: FixedOffset.from_seconds(0), after: FixedOffset.from_seconds(2) },
								{ at: point(200000), before: FixedOffset.from_seconds(-2), after: FixedOffset.from_seconds(2) },
							]
			}
		}
	}
}

classification_boundary_at = |boundaries, index| match List.get(boundaries, index) {
	Ok(value) => value
	Err(_) => crash "Classification match index invariant"
}

expect {
	point = PosixBoundary.from_microseconds
	validity = PosixSpan.new({ start: point(-10000000), end: point(10000000) })?
	local = FixedOffset.project(FixedOffset.from_seconds(0), { boundary: point(1000000), calendar: Gregorian })?
	var $valid = Bool.True
	for (before, after) in [(0.I32, 2.I32), (2, 0)] {
		rules = ZoneRules.Provider.new_bounded({ name: "Synthetic/Choice", version: "v1", validity, initial: FixedOffset.from_seconds(before), transitions: [{ at: point(0), offset: FixedOffset.from_seconds(after) }], bounds: { minimum: 0, maximum: 2 } })?
		cursor = ZoneRules.ClassificationCursor.from_local(rules, local)?
		batch = ZoneRules.ClassificationCursor.collect(cursor, { max_segments: 2, max_candidates: 2 })?
		value = match batch.status {
			Complete(found) => found
			Limited(_) => crash "fixture classification incomplete"
		}
		if before == 0 {
			choice = ZoneRules.Classification.choose(value, { occurrence: First, gap: UseOffsetBeforeGap })?
			$valid = $valid and choice == { boundary: point(1000000), adjustment: BeforeGap({ at: point(0), before: FixedOffset.from_seconds(0), after: FixedOffset.from_seconds(2) }) } and
				ZoneRules.Classification.choose(value, { occurrence: First, gap: RejectGap }) == Err(Gap) and
					ZoneRules.Classification.choose(value, { occurrence: MatchingOffset(FixedOffset.from_seconds(2)), gap: UseOffsetBeforeGap }) == Err(OffsetConflict)
		} else {
			$valid = $valid and ZoneRules.Classification.choose(value, { occurrence: First, gap: RejectGap }) == Ok({ boundary: point(-1000000), adjustment: Exact }) and
				ZoneRules.Classification.choose(value, { occurrence: Last, gap: RejectGap }) == Ok({ boundary: point(1000000), adjustment: Exact }) and
					ZoneRules.Classification.choose(value, { occurrence: MatchingOffset(FixedOffset.from_seconds(0)), gap: RejectGap }) == Ok({ boundary: point(1000000), adjustment: Exact }) and
						ZoneRules.Classification.choose(value, { occurrence: MatchingOffset(FixedOffset.from_seconds(1)), gap: RejectGap }) == Err(OffsetConflict)
		}
	}
	$valid
}

expect {
	# The transport must not round a synthetic subsecond transition or infer
	# authoritative bounds merely from the offsets present in this table.
	validity = PosixSpan.new({ start: PosixBoundary.from_microseconds(-2), end: PosixBoundary.from_microseconds(2) })?
	original = ZoneRules.Provider.new_bounded({ name: "Synthetic/Microseconds", version: "reused-v1", validity, initial: FixedOffset.from_seconds(-1), transitions: [{ at: PosixBoundary.from_microseconds(1), offset: FixedOffset.from_seconds(1) }], bounds: { minimum: -10, maximum: 10 } })?
	transport = ZoneRules.Provider.definition(original)
	restored = ZoneRules.Provider.from_definition(transport)?
	ZoneRules.Provider.definition(restored) == transport and
		ZoneRules.offset_at(restored, PosixBoundary.from_microseconds(0)) == Ok(FixedOffset.from_seconds(-1)) and
			ZoneRules.offset_at(restored, PosixBoundary.from_microseconds(1)) == Ok(FixedOffset.from_seconds(1))
}
expect {
	# Reused labels do not identify actual data. Both immutable tables survive.
	validity = PosixSpan.new({ start: PosixBoundary.from_microseconds(-10), end: PosixBoundary.from_microseconds(10) })?
	first = ZoneRules.Provider.new_bounded({ name: "Synthetic/Reused", version: "same-v1", validity, initial: FixedOffset.from_seconds(0), transitions: [], bounds: { minimum: 0, maximum: 3600 } })?
	first_data = ZoneRules.Provider.definition(first)
	second = ZoneRules.Provider.from_definition({ ..first_data, transitions: [{ at: PosixBoundary.from_microseconds(0), offset: FixedOffset.from_seconds(3600) }] })?
	ZoneRules.name(first) == ZoneRules.name(second) and ZoneRules.version(first) == ZoneRules.version(second) and
		ZoneRules.Provider.definition(first) != ZoneRules.Provider.definition(second) and
			ZoneRules.offset_at(first, PosixBoundary.from_microseconds(0)) == Ok(FixedOffset.from_seconds(0)) and
				ZoneRules.offset_at(second, PosixBoundary.from_microseconds(0)) == Ok(FixedOffset.from_seconds(3600))
}
expect {
	original = ZoneRules.from_database(test_zonedatabase_fixture({}))?
	definition = ZoneRules.Provider.definition(original)
	restored = ZoneRules.Provider.from_definition(definition)?
	ZoneRules.Provider.definition(restored) == definition and ZoneRules.provenance(restored) == ZoneRules.provenance(original)
}
expect {
	rules = ZoneRules.from_database(test_zonedatabase_fixture({}))?
	data = ZoneRules.Provider.definition(rules)
	provenance = { requested_name: "Synthetic/Alias", canonical_name: "Synthetic/Canonical", source_digest: "fixture-digest", profile: "fixture-profile" }
	definition_status({ ..data, provenance: DatabaseSource({ ..provenance, requested_name: "" }) }) == Err(MissingProvenance) and
		definition_status({ ..data, provenance: DatabaseSource({ ..provenance, canonical_name: "" }) }) == Err(MissingProvenance) and
			definition_status({ ..data, provenance: DatabaseSource({ ..provenance, source_digest: "" }) }) == Err(MissingProvenance) and
				definition_status({ ..data, provenance: DatabaseSource({ ..provenance, profile: "" }) }) == Err(MissingProvenance) and
					definition_status({ ..data, provenance: DatabaseSource({ ..provenance, canonical_name: "Unrelated/Name" }) }) == Err(ProvenanceNameMismatch) and
						definition_status({ ..data, transitions: [{ at: PosixBoundary.from_microseconds(1), offset: FixedOffset.from_seconds(0) }] }) == Err(InvalidDatabaseAlignment) and
							definition_status({ ..data, validity: PosixSpan.new({ start: PosixBoundary.from_microseconds(-9999999), end: PosixBoundary.from_microseconds(10000000) })? }) == Err(InvalidDatabaseAlignment)
}
expect {
	rules = ZoneRules.from_database(test_zonedatabase_fixture({}))?
	data = ZoneRules.Provider.definition(rules)
	transition = { at: PosixBoundary.from_microseconds(0), offset: FixedOffset.from_seconds(0) }
	definition_status({ ..data, name: "" }) == Err(EmptyName) and
		definition_status({ ..data, version: "" }) == Err(EmptyVersion) and
			definition_status({ ..data, bounds: { minimum: 1, maximum: 0 } }) == Err(InvalidOffsetBounds) and
				definition_status({ ..data, initial: FixedOffset.from_seconds(1801) }) == Err(OffsetOutsideBounds) and
					definition_status({ ..data, transitions: [transition, transition] }) == Err(UnorderedTransitions) and
						definition_status({ ..data, transitions: [{ ..transition, at: PosixSpan.start(data.validity) }] }) == Err(TransitionOutsideValidity)
}

definition_status = |data| match ZoneRules.Provider.from_definition(data) {
	Ok(_) => Ok({})
	Err(error) => Err(error)
}

# Independent synthetic half-hour fold at POSIX zero: -900s with +1800s
# and +900s with zero offset both label 1970-01-01 00:15. Validity is half-open.
expect {
	rules = ZoneRules.Provider.new_bounded({ name: "Synthetic/Projection", version: "fixture", validity: PosixSpan.from_seconds({ start: -3600, end: 3600, rounding: RejectSubmicrosecond })?, initial: FixedOffset.from_seconds(1800), transitions: [{ at: PosixBoundary.from_microseconds(0), offset: FixedOffset.from_seconds(0) }], bounds: { minimum: 0, maximum: 1800 } })?
	first = ZoneRules.project(rules, { boundary: PosixBoundary.from_microseconds(-900000000), calendar: Gregorian })?
	last = ZoneRules.project(rules, { boundary: PosixBoundary.from_microseconds(900000000), calendar: Gregorian })?
	julian = ZoneRules.project(rules, { boundary: PosixBoundary.from_microseconds(900000000), calendar: Julian })?
	LocalDateTime.to_gregorian_text(first.local) == Ok("1970-01-01T00:15:00") and first.local == last.local and
		FixedOffset.to_seconds(first.offset) == 1800 and FixedOffset.to_seconds(last.offset) == 0 and
			julian.local != last.local and LocalDateTime.same_position(julian.local, last.local) and
				ZoneRules.project(rules, { boundary: PosixBoundary.from_microseconds(3600000000), calendar: Gregorian }) == Err(OutsideValidity) and
					ZoneRules.project(rules, { boundary: PosixBoundary.from_microseconds(-3600000001), calendar: Gregorian }) == Err(OutsideValidity)
}

expect {
	date = Calendar.Date.from_fields(Gregorian, { year: 2024, month: 2, day: 29 })?
	minute = Calendar.Value.minute(date, { hour: 12, minute: 30 })?
	second = Calendar.Value.second(date, { hour: 12, minute: 30, second: 0 })?
	a = Calendar.Value.fractional_second(date, { clock: { hour: 12, minute: 30, second: 0 }, fraction: { value: 12, digits: 2 } })?
	b = Calendar.Value.fractional_second(date, { clock: { hour: 12, minute: 30, second: 0 }, fraction: { value: 120, digits: 3 } })?
	minute != second and a != b and LocalDateTime.from_calendar_value(minute) == LocalDateTime.from_calendar_value(second) and
		LocalDateTime.from_calendar_value(a) == LocalDateTime.from_calendar_value(b) and
			LocalDateTime.calendar_value_bounds(a)?.end != LocalDateTime.calendar_value_bounds(b)?.end
}
expect {
	# Independent calendar fact: Gregorian 1900 is common, Julian 1900 leap.
	gregorian = LocalDateTime.calendar_value_bounds(Calendar.Value.month(Gregorian, { year: 1900, month: 2 })?)?
	julian = LocalDateTime.calendar_value_bounds(Calendar.Value.month(Julian, { year: 1900, month: 2 })?)?
	calendar_value_test_days(gregorian) == 28 and calendar_value_test_days(julian) == 29
}
expect {
	last = Calendar.Date.from_fields(Gregorian, { year: 2147483647, month: 12, day: 31 })?
	tiny = Calendar.Value.fractional_second(last, { clock: { hour: 23, minute: 59, second: 59 }, fraction: { value: 999999, digits: 6 } })?
	LocalDateTime.calendar_value_bounds(tiny) == Err(OutOfRange) and
		LocalDateTime.calendar_value_bounds(Calendar.Value.year(Gregorian, 2147483647)?) == Err(OutOfRange) and
			LocalDateTime.calendar_value_bounds(Calendar.Value.month(Gregorian, { year: 2147483647, month: 12 })?) == Err(OutOfRange)
}
expect {
	date = Calendar.Date.from_fields(Gregorian, { year: 2024, month: 1, day: 1 })?
	fields = { hour: 0, minute: 0, second: 0 }
	Calendar.Value.fractional_second(date, { clock: fields, fraction: { value: 1200000, digits: 7 } }) == Err(UnsupportedPrecision) and
		Calendar.Value.fractional_second(date, { clock: fields, fraction: { value: 0, digits: 0 } }) == Err(InvalidFraction) and
			Calendar.Value.fractional_second(date, { clock: fields, fraction: { value: 100, digits: 2 } }) == Err(InvalidFraction) and
				Calendar.Value.minute(date, { hour: 24, minute: 0 }) == Err(InvalidHour) and
					Calendar.Value.second(date, { hour: 23, minute: 59, second: 60 }) == Err(UnsupportedLeapSecond) and
						Calendar.Value.month(Gregorian, { year: 2024, month: 13 }) == Err(InvalidMonth) and
							Calendar.Value.year(Gregorian, I64.highest) == Err(OutOfRange)
}
calendar_value_test_days = |bounds| CivilDay.to_day_number(Calendar.Date.to_civil_day(LocalDateTime.date(bounds.end))) - CivilDay.to_day_number(Calendar.Date.to_civil_day(LocalDateTime.date(bounds.start)))

expect {
	date = Calendar.Date.from_fields(Gregorian, { year: 1970, month: 1, day: 1 })?
	value = Calendar.Value.fractional_second(date, { clock: { hour: 0, minute: 0, second: 0 }, fraction: { value: 12, digits: 2 } })?
	rules = ZoneRules.Provider.new_bounded({ name: "Synthetic/FractionFold", version: "v1", validity: calendar_value_test_span(-4000000, 4000000)?, initial: FixedOffset.from_seconds(2), transitions: [{ at: PosixBoundary.from_microseconds(-1000000), offset: FixedOffset.from_seconds(0) }], bounds: { minimum: 0, maximum: 2 } })?
	cursor = ZoneRules.SelectionCursor.from_calendar_value(rules, value)?
	batch = ZoneRules.SelectionCursor.collect(cursor, { max_segments: 2, max_members: 2 })?
	match batch.status {
		Complete(coverage) => coverage == Coverage.from_spans([calendar_value_test_span(-1880000, -1870000)?, calendar_value_test_span(120000, 130000)?])
		Limited(_) => False
	}
}
expect {
	zero = FixedOffset.from_seconds(0)
	last = FixedOffset.project(zero, { boundary: PosixBoundary.from_microseconds(I64.highest), calendar: Gregorian })?
	fields = ClockTime.to_fields(LocalDateTime.clock(last))
	value = Calendar.Value.fractional_second(LocalDateTime.date(last), { clock: { hour: fields.hour, minute: fields.minute, second: fields.second }, fraction: { value: fields.microsecond, digits: 6 } })?
	rules = ZoneRules.Provider.new_bounded({ name: "UTC", version: "v1", validity: calendar_value_test_span(I64.lowest, I64.highest)?, initial: zero, transitions: [], bounds: { minimum: 0, maximum: 0 } })?
	# The civil successor fits, but its POSIX upper boundary does not.
	_ = LocalDateTime.calendar_value_bounds(value)?
	match ZoneRules.SelectionCursor.from_calendar_value(rules, value) {
		Err(OutOfRange) => True
		_ => False
	}
}
calendar_value_test_span = |start, end| PosixSpan.new({ start: PosixBoundary.from_microseconds(start), end: PosixBoundary.from_microseconds(end) })

expect {
	date = Calendar.Date.from_fields(Gregorian, { year: 2004, month: 6, day: 11 })?
	minute = Calendar.Value.minute(date, { hour: 12, minute: 30 })?
	second = Calendar.Value.second(date, { hour: 12, minute: 30, second: 0 })?
	short = Calendar.Value.fractional_second(date, { clock: { hour: 12, minute: 30, second: 0 }, fraction: { digits: 2, value: 12 } })?
	long = Calendar.Value.fractional_second(date, { clock: { hour: 12, minute: 30, second: 0 }, fraction: { digits: 3, value: 120 } })?
	SemanticFact.calendar_value_fact_at(minute, 0) != SemanticFact.calendar_value_fact_at(second, 0) and
		SemanticFact.calendar_value_fact_at(short, 0) != SemanticFact.calendar_value_fact_at(long, 0) and
			Str.inspect(short).contains(".12,") and Str.inspect(long).contains(".120,") and
				SemanticFact.calendar_value_fact_count(minute) == 2 and SemanticFact.calendar_value_fact_at(minute, 2) == End and SemanticFact.calendar_value_fact_at(minute, U64.highest) == End
}

# The windowed classification behind resolve and resolve_occurrence agrees
# with collecting every segment from the start of the table. Offsets step
# forward and back by unequal amounts, so labels fall in gaps, folds, a
# double fold and ordinary segments, including each transition's endpoints
# and the first and last segments.
expect {
	point = PosixBoundary.from_microseconds
	second = 1000000
	validity = PosixSpan.new({ start: point(-100 * second), end: point(200 * second) })?
	offsets = [5.I32, -3, 4, 4, -5, 2]
	# Preserve the public constructor's alias in Roc's API extraction.
	transitions : List(ZoneRules.Transition)
	transitions = offsets.map_with_index(|offset, index| { at: point((index.to_i64_wrap() * 20 + 10) * second), offset: FixedOffset.from_seconds(offset) })
	rules = ZoneRules.Provider.new_bounded({ name: "Synthetic/Steps", version: "v1", validity, initial: FixedOffset.from_seconds(0), transitions, bounds: { minimum: -5, maximum: 5 } })?
	var $agree = Bool.True
	var $kinds = { gaps: 0.U64, folds: 0.U64, unique: 0.U64 }
	var $label = -90 * second
	while $label < 190 * second {
		local = FixedOffset.project(FixedOffset.from_seconds(0), { boundary: point($label), calendar: Gregorian })?
		cursor = ZoneRules.ClassificationCursor.from_local(rules, local)?
		batch = ZoneRules.ClassificationCursor.collect(cursor, { max_segments: U64.highest, max_candidates: U64.highest })?
		full = match batch.status {
			Complete(value) => value
			Limited(_) => crash "unbounded fixture classification"
		}
		near = classify_near(rules, local)?
		resolution = ZoneRules.Classification.resolution(near)
		$agree = $agree and resolution == ZoneRules.Classification.resolution(full) and
			ZoneRules.Classification.gap_transitions(near) == ZoneRules.Classification.gap_transitions(full) and
				ZoneRules.resolve(rules, local) == Ok(resolution)
		$kinds = match resolution {
			Gap => { ..$kinds, gaps: $kinds.gaps + 1 }
			Fold(_) => { ..$kinds, folds: $kinds.folds + 1 }
			Unique(_) => { ..$kinds, unique: $kinds.unique + 1 }
		}
		$label = $label + second // 2
	}
	$agree and $kinds.gaps > 0 and $kinds.folds > 0 and $kinds.unique > 0
}
