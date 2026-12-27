#!/usr/bin/env roc
app [main!] { cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.29.0/9WyaGWRAjfxQYBS6Q1BkXR3F1mauDvLUzQDaQmLVAWWC.tar.zst" }

import cli.OsStr
import cli.Path
import src/Docs
import src/Script
import src/Manual

main! : List(OsStr) => Try({}, _)
main! = |_args| {
	output = Path.absolute!(Path.utf8(Script.env_str!("DOCS_OUTPUT") ?? ".roc-time-tmp/manual"))?
	version = Script.env_str!("RELEASE_VERSION") ?? "unreleased"
	Docs.build!(output, version)?
	Manual.verify!(Path.join(output, "site"), Bool.True)?
	Script.info!({
		label: "PASS",
		message: "native HTML/PDF manual: ${Path.display(output)}",
	})
}
