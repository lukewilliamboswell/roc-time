app [target] {
	coverage: "../coverage/package.roc",
	events: "../events/package.roc",
	nano_posix: "../nano_posix/package.roc",
	precision: "../precision/package.roc",
	retention: "../retention/package.roc",
	spans: "../spans/package.roc",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
	time: "../../package/main.roc",
}

import star.Star
import precision.PrecisionTarget
import spans.SpansTarget
import coverage.CoverageTarget
import events.EventsTarget
import retention.RetentionTarget

import nano_posix.NanoPosixTarget

target = Star.suite([
	PrecisionTarget.target,
	SpansTarget.target,
	CoverageTarget.target,
	RetentionTarget.target,
	EventsTarget.target,
	NanoPosixTarget.target,
])
