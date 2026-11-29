app [target] {
	star: platform "../../../roc-fuzz/platform/main.roc",
}

import star.Fuzz

import LifecycleCheck

target = Fuzz.target_with({ examples: [], name: "lifecycle-intentional-failure-v1", generator: Fuzz.raw_bytes, test: LifecycleCheck.check, show: |bytes| Str.inspect(bytes) })
