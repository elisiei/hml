module util

pub struct SyntaxError {
	Error
pub:
	line int = 1
	row  int
	m    string
}

pub fn (err SyntaxError) msg() string {
	return 'SyntaxError: ${err.m} -- at line ${err.line}-${err.row} ${@FN}'
}

pub fn SyntaxError.new(m string, lc int, rc int) SyntaxError {
	return SyntaxError{
		line: lc
		row:  rc
		m:    m
	}
}
