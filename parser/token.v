module parser

pub struct Token {
pub:
	// the start position of the token in the input string
	start int
	// this is the kind of token received, it's used to determine the length for the end position
	// in such sitation where one cannot determine the length ahead of time, we re-tokenize
	tag TokenType
}

pub fn (t Token) is_parentheses() bool {
	return t.tag in [.leftparen, .rightparen]
}

pub fn (t Token) is_literal() bool {
	return t.tag in [.nil, .string, .number, .decimal, .true, .false]
}

pub fn (t Token) is_identifier() bool {
	return t.tag == .identifier
}

pub fn (t Token) is_sigil() bool {
	return t.tag == .sigil
}

pub fn (t Token) is_keyword() bool {
	return t.tag == .keyword
}

pub enum TokenType {
	// zero value
	eof
	// primitives
	nil
	string
	number
	decimal
	true
	false
	table_start
	table_end
	// names
	identifier
	keyword
	// punctuation
	comma
	comment
	newline
	angle_bracket_left
	angle_bracket_right
	leftparen
	rightparen
	sigil
	semicolon
	doublesemicolon
	// keywords
	not
	let
	rec
	in
	fun
	if
	then
	else
	end
	begin
	match
	with
	echo
	type
	datatype
	// operators
	dot
	dotdot
	colon
	plus
	minus
	astherisk
	slash
	percentage
	plusdot
	minusdot
	astheriskdot
	slashdot
	percentagedot
	mod
	and
	or
	ampersand
	pipe
	hash
	exclamation
	caret
	equal
	equalequal
	tildeequal
	lessthan
	greaterthan
	lessthanequal
	greaterthanequal
	arrow
	tilde
	pipegt
}

pub fn (o TokenType) operator_length() int {
	return match o {
		.plus, .minus, .astherisk, .slash, .percentage, .dot, .comma, .equal, .tilde, .colon {
			1
		}
		.plusdot, .minusdot, .astheriskdot, .slashdot, .percentagedot, .dotdot, .equalequal,
		.pipegt, .tildeequal, .greaterthan, .lessthan, .or, .arrow, .lessthanequal,
		.greaterthanequal {
			2
		}
		.and {
			3
		}
		else {
			panic('invalid operator tag ${o}')
		}
	}
}
