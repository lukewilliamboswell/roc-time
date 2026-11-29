app [target] {
	descriptions: "../descriptions/package.roc",
	interchange: "../interchange/package.roc",
	patterns: "../patterns/package.roc",
	recurrence: "../recurrence/package.roc",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
	time: "../../package/main.roc",
	zones: "../zones/package.roc",
}

import star.Star
import zones.ZonesTarget
import patterns.PatternsTarget
import recurrence.RecurrenceTarget
import descriptions.DescriptionsTarget
import interchange.InterchangeTarget

target = Star.suite([
	ZonesTarget.target,
	PatternsTarget.target,
	RecurrenceTarget.target,
	DescriptionsTarget.target,
	InterchangeTarget.target,
])
