app [target] {
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
	time: "../../package/main.roc",
	zones: "../../tzdb/package/main.roc",
}

# roc-star workloads for the package's common operations.
#
#     roc build --debug benchmarks/star/main.roc --output=.roc-time-tmp/star-bench
#     .roc-time-tmp/star-bench bench --output=.roc-time-tmp/star-bench-report
#
# Sized workloads repeat one operation over n prepared inputs, so the cost
# per item is the linear coefficient of the fit and the fixed part is the
# list walk's setup. Zone-table workloads vary the number of transitions in
# a synthetic table instead.

import star.Bench
import star.Star
import Fixtures

target = Star.suite([
	Bench.workload({
		name: "parse n timestamps",
		cases: [64, 128, 256, 512, 1024],
		setup: |n| Fixtures.texts(n),
		run: |texts| Fixtures.parse_sum(texts),
	}),
	Bench.workload({
		name: "format n timestamps",
		cases: [64, 128, 256, 512, 1024],
		setup: |n| Fixtures.timestamps(n),
		run: |values| Fixtures.format_sum(values),
	}),
	Bench.workload({
		name: "add 17 days to n dates",
		cases: [64, 128, 256, 512, 1024],
		setup: |n| Fixtures.dates(n),
		run: |dates| Fixtures.add_days_sum(dates),
	}),
	Bench.workload({
		name: "sort n instants",
		cases: [256, 512, 1024, 2048, 4096],
		setup: |n| Fixtures.instants(n),
		run: |points| Fixtures.sort_instants(points),
	}),
	Bench.workload({
		name: "offset_at in a zone of n transitions",
		cases: [64, 128, 256, 512, 1024, 2048, 4096],
		setup: |n| Fixtures.zone_queries(n),
		run: |input| Fixtures.offset_sum(input),
	}),
	Bench.workload({
		name: "resolve in a zone of n transitions",
		cases: [64, 128, 256, 512, 1024, 2048, 4096],
		setup: |n| Fixtures.zone_queries(n),
		run: |input| Fixtures.resolve_sum(input),
	}),
	Bench.workload({
		name: "coverage from n unsorted spans",
		cases: [256, 512, 1024, 2048, 4096],
		setup: |n| Fixtures.spans(n),
		run: |spans| Fixtures.coverage_width(spans),
	}),
	Bench.scenario({
		name: "parse one timestamp",
		setup: || ["2024-02-29T23:59:58.123456+05:30"],
		run: |texts| Fixtures.parse_sum(texts),
	}),
	Bench.scenario({
		name: "format one timestamp",
		setup: || Fixtures.timestamps(1),
		run: |values| Fixtures.format_sum(values),
	}),
	Bench.scenario({
		name: "New York offset_at",
		setup: || Fixtures.new_york_query,
		run: |input| Fixtures.offset_sum(input),
	}),
	Bench.scenario({
		name: "New York resolve",
		setup: || Fixtures.new_york_query,
		run: |input| Fixtures.resolve_sum(input),
	}),
])
