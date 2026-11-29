app [target] {
	star: platform "https://github.com/lukewilliamboswell/roc-star/releases/download/0.9.0-rc1/47WEERg4Tv2vSQ2YZhenqkxy2TEE38sJpfUkX1UgsRR8.tar.zst",
}

import star.Fuzz
import "../fuzz/corpus/lifecycle_fixed/byte-42" as retained_0 : List(U8)
import LifecycleCheck

target = Fuzz.target_with({ examples: [Fuzz.saved({ name: "byte-42", revision: "1", bytes: retained_0 })], name: "lifecycle-fixed-v1", generator: Fuzz.raw_bytes, test: LifecycleCheck.check, show: |bytes| Str.inspect(bytes) })
