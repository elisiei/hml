module token

@[packed]
pub struct Token {
pub:
	// the start position of the token in the input string
	start int
	// this is the kind of token received, it's used to determine the length for the end position
	// in such sitation where one cannot determine the length ahead of time, we re-tokenize
	tag TokenType
}

pub fn (t Token) is_operator() bool {
	return t.tag in [.operator, .operator_len2, .operator_len3]
}

pub fn (t Token) is_prefix() bool {
	return t.tag == .prefix
}

pub fn (t Token) is_parentheses() bool {
	return t.tag in [.parentheses_left, .parentheses_right]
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

pub enum TokenType as u8 {
	eof
	nil
	string
	number
	decimal
	true
	false
	table_start
	table_end
	identifier
	comma
	comment
	colon
	newline
	equal
	dot
	angle_bracket_left
	angle_bracket_right
	keyword
	operator
	operator_len2
	operator_len3
	prefix
	parentheses_left
	parentheses_right
	sigil
	semicolon
	pipe
}
