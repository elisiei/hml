module main

import repl
import data
import impl
import parser
import os

pub const args = arguments()

pub struct Process {
pub mut:
	env   &data.Environment = &data.Environment{}
	exprs &data.ExprBatch   = &data.ExprBatch{}
}

pub fn (p Process) run(input string) {
	mut tokens := []parser.Token{
		len: 0,
		cap: 0x19000, // many tokens
		init: parser.Token{0, .eof},
	}

	mut tokenizer := parser.Tokenizer{
		input: input
		tip:   0
	}

	for !tokenizer.end_of_input() {
		token := tokenizer.parse_all() or { panic(err) }
		if token.tag in [.comment, .eof] {
			continue
		}
		tokens << token
	}

	if tokens.len == 0 {
		panic('No input whatsoever')
	}

	mut interpreter := impl.Interpreter{
		input: input
		env:   p.env
		stack: tokens
		exprs: p.exprs
	}

	unsafe { interpreter.interpret() or { panic(err) } }
}

fn main() {
	if arg := args[1] {
		if arg.ends_with('.ml') {
			prog := os.read_file(args[1]) or { panic(err) }
			proc := Process{}
			proc.run(prog)
		}
	} else {
		unsafe { repl.exe() }
	}
}
