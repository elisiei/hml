module scanner

pub struct SyntaxError {
	Error
	line int
	row  int
	m    string
}

pub fn (err SyntaxError) msg() string {
	return 'SyntaxError: ${err.m} -- at line ${err.line}-${err.row} ${@FN}'
}

pub fn (mut s Scanner) syntax_error(m string) SyntaxError {
	return SyntaxError{
		line: s.lc
		row:  s.rc
		m:    m
	}
}
