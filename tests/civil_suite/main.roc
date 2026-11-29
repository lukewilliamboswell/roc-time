app [target] {
	arithmetic: "../arithmetic/package.roc",
	calendars: "../calendars/package.roc",
	clock: "../clock/package.roc",
	gregorian: "../gregorian/package.roc",
	nano_clock: "../nano_clock/package.roc",
	nano_local: "../nano_local/package.roc",
	offsets: "../offsets/package.roc",
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
	time: "../../package/main.roc",
}

import star.Star
import gregorian.GregorianTarget
import arithmetic.ArithmeticTarget
import calendars.CalendarsTarget
import clock.ClockTarget
import nano_clock.NanoClockTarget
import offsets.OffsetsTarget

import nano_local.NanoLocalTarget

target = Star.suite([
	GregorianTarget.target,
	ArithmeticTarget.target,
	CalendarsTarget.target,
	ClockTarget.target,
	NanoClockTarget.target,
	OffsetsTarget.target,
	NanoLocalTarget.target,
])
