module repl

import token as _ { Token, Tokenizer }
import ast as _ { VuaValue }
import interpreter as _ { Environment, TreeWalker }
import readline { read_line }

pub struct Repl {
pub:
	welcome_msg string = 'Welcome to the REPL!'
pub mut:
	env     &Environment = &Environment{}
	program []u8         = []u8{len: 0, cap: 128, init: 0}
}

/**
 * Caller owns returned memory.
 */
pub fn (r Repl) read(input string, tip int) ![]Token {
	mut tokens := []Token{len: 0, cap: 128, init: Token{0, .eof}}

	mut tokenizer := Tokenizer{
		input: input
		tip:   tip
	}

	for !tokenizer.end_of_input() {
		token := tokenizer.parse_all()!
		tokens << token
	}

	if tokens.len == 0 {
		return error('No input whatsoever')
	}

	// eprintln('${tokens.len} new tokens')
	return tokens
}

pub fn (r Repl) eval(ast []Token) !VuaValue {
	mut tw := TreeWalker{
		input: r.program.bytestr()
		env:   r.env
		stack: ast
	}

	res := tw.eval_expr() or { panic('Error evaluating expression: ${err}') }

	return res.value
}

// fn (r Repl) print(t VuaType) {
pub fn (r Repl) print(mut expr VuaValue) {
	println(expr.as_string())
}

pub fn (mut r Repl) loop() ! {
	for {
		// add a new line for every iteration
		if r.program.len > 0 {
			r.program << u8(`\n`)
		}
		tip := r.program.len

		input := read_line('vua>> ') or {
			println('\nGoodbye')
			break
		}

		// TODO: memcpy this shit for performance
		for c in input {
			r.program << c
		}

		if input.trim_space() == 'exit' {
			println('\nGoodbye')
			break
		}

		mut tokens := r.read(input, tip)!
		mut expr := r.eval(tokens)!
		r.print(mut expr)
	}
}

@[unsafe]
pub fn exe() {
	mut repl_instance := Repl{}
	repl_instance.env.push_scope()

	println(repl_instance.welcome_msg)
	println('--------------')

	g:
	repl_instance.loop() or {
		eprintln('Error in REPL loop: ${err}')
		goto g
	}
}
