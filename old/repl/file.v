module repl

import ast as _ { VuaValue }
import interpreter as _ { Environment, TreeWalker }
import token as _ { Token, Tokenizer }
import os

pub struct VuaFile {
pub mut:
	program string
	env     &Environment = &Environment{}
}

pub fn VuaFile.from_path(path string) !VuaFile {
	contents := os.read_file(path)!
	return VuaFile{
		program: contents
	}
}

pub fn (mut vf VuaFile) read(contents string) ![]Token {
	mut tokens := []Token{len: 0, cap: 4096, init: Token{0, .eof}}

	mut tokenizer := Tokenizer{
		input: contents
		tip:   0
	}

	for !tokenizer.end_of_input() {
		token := tokenizer.parse_all()!
		tokens << token
	}

	// eprintln('${tokens.len} new tokens')
	return tokens
}

pub fn (mut vf VuaFile) eval(ast []Token) !VuaValue {
	mut tw := TreeWalker{
		input: vf.program
		env:   vf.env
		stack: ast
	}

	for !tw.end_of_input() {
		token := tw.next() or { break }
		tw.expr(token) or { panic('Error evaluating expression: ${err}') }
	}
	return tw.acc()
}

pub fn (vf VuaFile) print(mut expr VuaValue) {
	println(expr.as_string())
}

pub fn (mut vf VuaFile) exe() ! {
	mut tokens := vf.read(vf.program)!
	mut result := vf.eval(tokens)!
	vf.print(mut result)
}
