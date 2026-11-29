import time.Coverage
import time.FixedOffset
import time.GregorianDate
import time.LocalDateTime
import time.OffsetTimestamp
import time.PosixBoundary
import time.PosixSpan
import time.ZoneRules
import zones.Database

## Inputs and measured operations for the roc-star workloads. Every measured
## operation folds its results into a checksum so the work is observed, and
## crashes on an error, which these inputs never produce.
Fixtures := [].{

	## `n` valid RFC 3339 timestamps with six fractional digits and varied
	## dates, clocks and offsets.
	texts : U64 -> List(Str)
	texts = |n| timestamps(n).map(OffsetTimestamp.to_text)

	## `n` timestamps spread across 1900-2099 with four offsets.
	timestamps : U64 -> List(OffsetTimestamp)
	timestamps = |n| {
		var $out = List.with_capacity(n)
		var $i = 0.U64
		while $i < n {
			micros = i64(mix($i) % 6311390400000000) - 2208988800000000
			offset = FixedOffset.from_seconds(
				match $i % 4 {
					0 => 19800
					1 => -12600
					2 => 3600
					_ => -43200
				},
			)
			value = OffsetTimestamp.from_boundary(PosixBoundary.from_microseconds(micros), { offset: Asserted(offset), fraction_digits: 6 }) ?? crash "fixture timestamp"
			$out = $out.append(value)
			$i = $i + 1
		}
		$out
	}

	## Parse and resolve each text to POSIX microseconds.
	parse_sum : List(Str) -> U64
	parse_sum = |list| list.fold(
		0,
		|sum, text| {
			value = OffsetTimestamp.parse(text) ?? crash "valid fixture text"
			point = OffsetTimestamp.boundary(value) ?? crash "bounded fixture timestamp"
			U64.plus_wrap(sum, I64.to_u64_wrap(PosixBoundary.to_microseconds(point)))
		},
	)

	## Format each timestamp and sum its length.
	format_sum : List(OffsetTimestamp) -> U64
	format_sum = |list| list.fold(0, |sum, value| sum + OffsetTimestamp.to_text(value).count_utf8_bytes())

	## `n` Gregorian dates across 1900-2099.
	dates : U64 -> List(GregorianDate)
	dates = |n| timestamps(n).map(|value| OffsetTimestamp.parts(value).date)

	## Add 17 days to each date and sum the resulting day of month.
	add_days_sum : List(GregorianDate) -> U64
	add_days_sum = |list| list.fold(
		0,
		|sum, date| {
			later = GregorianDate.add_days(date, 17) ?? crash "bounded fixture date"
			sum + GregorianDate.to_fields(later).day.to_u64()
		},
	)

	## `n` instants in a scrambled order.
	instants : U64 -> List(PosixBoundary)
	instants = |n| indices(0, n).map(|i| PosixBoundary.from_microseconds(i64(mix(i) % 1000000000000)))

	## Sort instants in POSIX order and return the first and last.
	sort_instants : List(PosixBoundary) -> U64
	sort_instants = |points| {
		sorted = points.sort_with(PosixBoundary.order_relative_to)
		first = sorted.first() ?? crash "nonempty fixture"
		last = sorted.last() ?? crash "nonempty fixture"
		I64.to_u64_wrap(PosixBoundary.to_microseconds(first) + PosixBoundary.to_microseconds(last))
	}

	## A synthetic zone of `n` transitions alternating between UTC and
	## UTC+01:00 every 30 days from 1970, with 64 instants and 64 local
	## labels spread over the table.
	zone_queries : U64 -> { rules : ZoneRules, points : List(PosixBoundary), labels : List(LocalDateTime) }
	zone_queries = |n| {
		step = 30 * 86400 * 1000000
		transitions = indices(1, n).map(
			|i| { at: PosixBoundary.from_microseconds(i64(i) * step), offset: FixedOffset.from_seconds(if (i % 2 == 1) 3600 else 0) },
		)
		validity = PosixSpan.new({ start: PosixBoundary.from_microseconds(0), end: PosixBoundary.from_microseconds(i64(n + 2) * step) }) ?? crash "fixture validity"
		rules = ZoneRules.Provider.new_bounded({ name: "Synthetic/Alternating", version: "v1", validity, initial: FixedOffset.from_seconds(0), transitions, bounds: { minimum: 0, maximum: 3600 } }) ?? crash "fixture rules"
		points = indices(0, 64).map(|k| PosixBoundary.from_microseconds(i64(((k * n) // 64) + 1) * step - 7 * 3600 * 1000000))
		labels = points.map(|point| (ZoneRules.project(rules, { boundary: point, calendar: Gregorian }) ?? crash "fixture label").local)
		{ rules, points, labels }
	}

	## The America/New_York table from the pinned database, with one instant
	## and one local label in January 2024.
	new_york_query : { rules : ZoneRules, points : List(PosixBoundary), labels : List(LocalDateTime) }
	new_york_query = {
		data = Database.get("America/New_York") ?? crash "pinned zone"
		rules = ZoneRules.from_database(data) ?? crash "pinned zone record"
		point = PosixBoundary.from_microseconds(1705338000000000)
		label = (ZoneRules.project(rules, { boundary: point, calendar: Gregorian }) ?? crash "fixture label").local
		{ rules, points: [point], labels: [label] }
	}

	## Look up the offset at each instant.
	offset_sum : { rules : ZoneRules, points : List(PosixBoundary), labels : List(LocalDateTime) } -> U64
	offset_sum = |input| input.points.fold(
		0,
		|sum, point| {
			offset = ZoneRules.offset_at(input.rules, point) ?? crash "fixture instant within validity"
			U64.plus_wrap(sum, I64.to_u64_wrap(FixedOffset.to_seconds(offset).to_i64()))
		},
	)

	## Classify each local label against the rules.
	resolve_sum : { rules : ZoneRules, points : List(PosixBoundary), labels : List(LocalDateTime) } -> U64
	resolve_sum = |input| input.labels.fold(
		0,
		|sum, label| {
			resolution = ZoneRules.resolve(input.rules, label) ?? crash "fixture label within validity"
			U64.plus_wrap(
				sum,
				match resolution {
					Gap => 1
					Unique(point) => I64.to_u64_wrap(PosixBoundary.to_microseconds(point))
					Fold(points) => points.len()
				},
			)
		},
	)

	## `n` four-microsecond spans 16 apart in reverse order, so construction
	## sorts them before merging.
	spans : U64 -> List(PosixSpan)
	spans = |n| indices(0, n).map(
		|i| {
			start = i64((n - i) * 16)
			PosixSpan.new({ start: PosixBoundary.from_microseconds(start), end: PosixBoundary.from_microseconds(start + 4) }) ?? crash "fixture span"
		},
	)

	## Build coverage and return its total width.
	coverage_width : List(PosixSpan) -> U64
	coverage_width = |list| {
		coverage = Coverage.from_spans(list)
		coverage.member_count()
	}
}

# A fixed bijective scramble of the index, so inputs vary without a random
# source.
mix : U64 -> U64
mix = |i| U64.times_wrap(i + 1, 11400714819323198485) // 4096

i64 : U64 -> I64
i64 = |value| value.to_i64_wrap()

# `count` consecutive indices from `start`.
indices : U64, U64 -> List(U64)
indices = |start, count| {
	var $out = List.with_capacity(count)
	var $i = 0.U64
	while $i < count {
		$out = $out.append(start + $i)
		$i = $i + 1
	}
	$out
}
