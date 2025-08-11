module impl

import parser { Operator, Scanner, TokenType }

pub struct Evaluator {
pub:
	input string
pub mut:
	start int
}

fn (e Evaluator) scanner() &Scanner {
	s := &Scanner{
		input:   e.input
		max_pos: e.start
		frame:   e.start
	}
	return s
}

// Extracts string from the input, starting at given position up to the current token's start
pub fn (mut e Evaluator) recalc_id() !string {
	mut scanner := e.scanner()
	scanner.advance(e.start)

	mut s := []u8{len: 0, cap: 128, init: 0}

	if scanner.range(`a`, `z`) || scanner.range(`A`, `Z`) || scanner.term(`_`) {
		s << scanner.last() or { panic('no input left') }
	} else {
		// eprintln('all input: ${scanner.input}')
		return scanner.syntax_error('invalid identifier ${rune(scanner.last()!)}')
	}

	for scanner.range(`a`, `z`) || scanner.range(`A`, `Z`) || scanner.range(`0`, `9`)
		|| scanner.one_of("_!@&$'") {
		lst := scanner.last() or { break }
		s << lst
	}

	return e.input[e.start..e.start + s.len]
}

pub fn (mut e Evaluator) recalc_comment() !string {
	mut scanner := e.scanner()
	scanner.advance(e.start)

	mut s := []u8{len: 0, cap: 0x2000, init: 0}

	if !scanner.string('(*') {
		return scanner.syntax_error('expected comment but got something else')
	}

	for !scanner.string('*)') {
		s << scanner.any() or { break }
	}

	return s.bytestr()
}

pub fn (mut e Evaluator) recalc_op(tag TokenType) !(string, Operator) {
	len := tag.operator_length()

	mut scanner := e.scanner()
	scanner.advance(e.start)

	mut s := []u8{len: 0, cap: 32, init: 0}
	for _ in 0 .. len {
		s << scanner.last()!
		scanner.advance(1)
	}

	id := e.input[e.start..e.start + len]
	if op := parser.operators[id] {
		return id, Operator{
			tag:   op.tag
			start: e.start
		}
	}
	return scanner.syntax_error('invalid operator ${id}')
}

pub fn (mut e Evaluator) recalc_num() !string {
	mut scanner := e.scanner()
	scanner.advance(e.start)

	mut s := []u8{len: 0, cap: 0x2000, init: 0}

	if scanner.one_of('0123456789') {
		s << scanner.last()!
	} else {
		return scanner.syntax_error('invalid number ${scanner.last()!}')
	}

	mut is_decimal := false

	loop: for {
		if scanner.one_of('0123456789') {
			s << scanner.last() or { break loop }
			continue
		}

		if scanner.term(`.`) {
			if is_decimal {
				return scanner.syntax_error('invalid number ${scanner.last()!}')
			}
			s << `.`

			if !scanner.one_of('0123456789') {
				return scanner.syntax_error('invalid number ${scanner.last()!}')
			}

			is_decimal = true
			s << scanner.last() or { break loop }

			continue
		}
		break
	}

	if s.len == 0 {
		return scanner.syntax_error('invalid number ${scanner.last()!}')
	}

	return s.bytestr()
}

pub fn (mut e Evaluator) recalc_str() !string {
	mut scanner := e.scanner()
	scanner.advance(e.start)

	if !scanner.term(`"`) {
		return scanner.syntax_error('invalid string')
	}

	for !scanner.end_of_input() {
		if scanner.term(`"`) {
			return scanner.save_stash(e.start)
		}
		if scanner.term(`\\`) {
			// skip escaped char kek this should be improved
			// TODO: improve this
			scanner.advance(1)
			continue
		}
		scanner.advance(1) // 1 char
	}

	return scanner.syntax_error('uncompleted string literal')
}
