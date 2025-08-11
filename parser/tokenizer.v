module parser

// a tokenizer is just a glorified scanner
pub struct Tokenizer {
	Scanner
pub:
	tip int // the tip of the tokenizer is an offset from the code's length
}

fn (mut t Tokenizer) next() ?u8 {
	pos := t.stack_frame()
	if t.end_of_input() || pos > t.input.len {
		return none
	}
	c := t.input[pos]
	t.advance(1) // 1 char
	return c
}

pub fn (mut t Tokenizer) parse_comment() !Token {
	t.skip_ws()

	start_index := t.push_frame()!

	if !t.term(`(`) || !t.term(`*`) {
		return t.syntax_error('invalid comment')
	}

	for t.term(`*`) || !t.end_of_input() {
		if t.term(`)`) {
			t.commit_frame()
			return Token{t.tip + start_index, .comment}
		}
		t.advance(1)
	}

	return t.syntax_error('uncompleted comment')
}

pub fn (mut t Tokenizer) parse_all() !Token {
	t.skip_ws()

	start_index := t.push_frame()!

	c := t.any() or { return Token{t.tip + start_index, .eof} }

	match true {
		c == `"` {
			t.rollback()
			t.commit_frame()
			return t.parse_str()
		}
		c in '0123456789'.bytes() {
			t.rollback()
			t.commit_frame()
			return t.parse_num()
		}
		c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_!@&$'".bytes() {
			t.rollback()
			t.commit_frame()
			return t.parse_id()
		}
		c == `;` {
			if t.term(`;`) {
				// this is ;; to end 'let' stetements
				return Token{t.tip + start_index, .doublesemicolon}
			}
			return Token{t.tip + start_index, .semicolon}
		}
		c == `:` {
			return Token{t.tip + start_index, .colon}
		}
		c == `,` {
			return Token{t.tip + start_index, .comma}
		}
		c == `{` {
			return Token{t.tip + start_index, .table_start}
		}
		c == `}` {
			return Token{t.tip + start_index, .table_end}
		}
		c == `[` {
			return Token{t.tip + start_index, .angle_bracket_left}
		}
		c == `]` {
			return Token{t.tip + start_index, .angle_bracket_right}
		}
		c == `(` {
			if t.term(`*`) {
				// this is a comment
				t.rollback()
				t.commit_frame()
				return t.parse_comment()
			}
			return Token{t.tip + start_index, .leftparen}
		}
		c == `)` {
			return Token{t.tip + start_index, .rightparen}
		}
		c == 10 { // LF
			return Token{t.tip + start_index, .newline}
		}
		else {
			$if windows {
				if c == 13 && t.term(10) { // CRLF
					return Token{t.tip + start_index, .newline}
				}
			}

			t.rollback()
			t.commit_frame()
			return t.parse_op()
		}
	}
}

fn (mut t Tokenizer) parse_op() !Token {
	t.skip_ws()
	start := t.stack_frame()

	// Try longest possible operator first (max 3 chars)
	if t.input.len >= start + 3 {
		three_char := t.input[start..start + 3]
		if op := operators[three_char] {
			t.advance(3)
			return Token{t.tip + start, op.tag}
		}
	}

	// Then try 2-char operators
	if t.input.len >= start + 2 {
		two_char := t.input[start..start + 2]
		if op := operators[two_char] {
			t.advance(2)
			return Token{t.tip + start, op.tag}
		}
	}

	// Finally single-char operators
	if t.input.len >= start + 1 {
		one_char := t.input[start..start + 1]
		if op := operators[one_char] {
			t.advance(1)
			return Token{t.tip + start, op.tag}
		}
	}

	return t.syntax_error('invalid operator')
}

fn (mut t Tokenizer) parse_id() !Token {
	start_index := t.push_frame()!

	mut s := []u8{len: 0, cap: 32, init: 0}

	if t.range(`a`, `z`) || t.range(`A`, `Z`) || t.term(`_`) {
		s << t.last() or { panic('invalid identifier ${@FN}') }
	} else {
		return t.syntax_error('identifier may only start with a letter or a _')
	}

	for t.range(`a`, `z`) || t.range(`A`, `Z`) || t.range(`0`, `9`) || t.one_of("_!@&$'") {
		s << t.last() or { break }
	}

	return match s.bytestr() {
		'not' {
			Token{t.tip + start_index, .not}
		}
		'nil' {
			Token{t.tip + start_index, .nil}
		}
		'true' {
			Token{t.tip + start_index, .true}
		}
		'false' {
			Token{t.tip + start_index, .false}
		}
		'or' {
			Token{t.tip + start_index, .or}
		}
		'and' {
			Token{t.tip + start_index, .and}
		}
		'begin' {
			Token{t.tip + start_index, .begin}
		}
		'end' {
			Token{t.tip + start_index, .end}
		}
		'let' {
			Token{t.tip + start_index, .let}
		}
		'rec' {
			Token{t.tip + start_index, .rec}
		}
		'mod' {
			Token{t.tip + start_index, .mod}
		}
		'in' {
			Token{t.tip + start_index, .in}
		}
		'fun' {
			Token{t.tip + start_index, .fun}
		}
		'if' {
			Token{t.tip + start_index, .if}
		}
		'then' {
			Token{t.tip + start_index, .then}
		}
		'else' {
			Token{t.tip + start_index, .else}
		}
		'match' {
			Token{t.tip + start_index, .match}
		}
		'with' {
			Token{t.tip + start_index, .with}
		}
		'echo' {
			Token{t.tip + start_index, .echo}
		}
		else {
			return Token{t.tip + start_index, .identifier}
		}
	}
}

fn (mut t Tokenizer) parse_num() !Token {
	start_index := t.push_frame()!

	mut s := []u8{len: 0, cap: 32, init: 0}

	if t.one_of('0123456789') {
		s << t.last()!
	} else {
		return t.syntax_error('invalid number')
	}

	mut is_decimal := false

	loop: for {
		if t.one_of('0123456789') {
			s << t.last() or { break loop }
			continue
		}

		if t.term(`.`) {
			if is_decimal {
				return t.syntax_error('invalid number')
			}
			s << `.`

			if !t.one_of('0123456789') {
				return t.syntax_error('invalid number')
			}

			is_decimal = true
			s << t.last() or { break loop }

			continue
		}
		break
	}

	if s.len == 0 {
		return t.syntax_error('invalid number')
	}

	return Token{
		start: t.tip + start_index
		tag:   if is_decimal { .decimal } else { .number }
	}
}

fn (mut t Tokenizer) parse_str() !Token {
	start_index := t.push_frame()!

	if !t.term(`"`) {
		return t.syntax_error('invalid string')
	}

	for !t.end_of_input() {
		if t.term(`"`) {
			return Token{t.tip + start_index, .string}
		}
		if t.term(`\\`) {
			// skip escaped char kek this should be improved
			// TODO: improve this
			t.advance(1)
			continue
		}
		t.advance(1) // 1 char
	}

	return t.syntax_error('uncompleted string literal')
}
