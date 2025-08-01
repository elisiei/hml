module main

import repl { VuaFile }

@[markused]
pub const args = arguments()

fn main() {
	if any := args[1] {
		mut vf := VuaFile.from_path(any)!
		vf.env.push_scope()
		vf.exe()!
	} else {
		unsafe { repl.exe() }
	}
}
