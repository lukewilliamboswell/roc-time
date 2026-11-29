app [target] {
	coverage: "../coverage/package.roc",
	events: "../events/package.roc",
	nano_posix: "../nano_posix/package.roc",
	precision: "../precision/package.roc",
	retention: "../retention/package.roc",
	spans: "../spans/package.roc",
	star: platform "../../../roc-fuzz/platform/main.roc",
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
