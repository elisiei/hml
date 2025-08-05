module parser

import util

pub struct Scanner {
pub:
	input string // the scanner is a state machine that scans a string, this string is a line of code
pub mut:
	max_pos int // the scanner's maximum position reached in the input string
	stack   []int = []int{len: 256, cap: 256, init: 0} // the scanner's input position stack
	frame   int // the scanner's input position stack is a stack of frames
mut:
	lc int = 1 // the scanner's line count for debugging purposes
	rc int // the scanner's row count for debugging purposes
}

@[inline]
pub fn (mut s Scanner) stack_frame() int {
	return s.stack[s.frame]
}

pub fn (mut s Scanner) advance(delta int) {
	s.rc += delta
	s.stack[s.frame] += delta
	if s.max_pos < s.stack[s.frame] {
		s.max_pos = s.stack[s.frame]
	}
}

@[manualfree]
pub fn (mut s Scanner) push_frame() !int {
	s.frame += 1
	if s.frame == s.stack.len {
		new_size := s.stack.len + (s.stack.len >> 1)
		new_stack := []int{len: new_size, cap: new_size, init: 0}

		unsafe { vmemcpy(new_stack[0..s.max_pos], s.stack[0..s.max_pos], new_stack.len) }
		unsafe { s.stack.free() }

		s.stack = new_stack
	}

	if s.frame > s.input.len {
		return error('Buffer too small to push ${s.frame}/${s.input.len}')
	}

	s.stack[s.frame] = s.stack[s.frame - 1]
	return s.stack_frame()
}

pub fn (mut s Scanner) pop_frame() {
	if s.frame >= 1 {
		s.frame -= 1
	}
}

pub fn (mut s Scanner) commit_frame() {
	s.frame -= 1
	s.stack[s.frame] = s.stack[s.frame + 1]
}

@[unsafe]
pub fn (mut s Scanner) free() {
	s.stack.free()
}

@[manualfree]
pub fn (mut s Scanner) reset() {
	unsafe { s.stack.free() }
	s.lc = 1
	s.rc = 0
	s.frame = 0
	s.max_pos = 0
	s.stack = []int{len: 256, cap: 256, init: 0}
}

pub fn (mut s Scanner) rollback() {
	// do not touch
	s.stack[s.frame] = if s.frame > 0 { s.stack[s.frame - 1] } else { 0 }
}

// ===== Char matching =====

@[inline]
pub fn (mut s Scanner) end_of_input() bool {
	return s.stack_frame() >= s.input.len
}

pub fn (mut s Scanner) term(c u8) bool {
	if s.end_of_input() || s.input[s.stack_frame()] != c {
		return false
	}

	s.advance(1) // 1 char
	return true
}

pub fn (mut s Scanner) one_of(str string) bool {
	if s.end_of_input() || s.input[s.stack_frame()] !in str.bytes() {
		return false
	}
	s.advance(1) // 1 char
	return true
}

pub fn (mut s Scanner) none_of(str string) bool {
	if s.end_of_input() || s.input[s.stack_frame()] in str.bytes() {
		return false
	}
	s.advance(1) // 1 char
	return true
}

pub fn (mut s Scanner) range(low u8, high u8) bool {
	if s.end_of_input() {
		return false
	}
	c := s.input[s.stack_frame()]

	if !(low <= c && c <= high) {
		return false
	}

	s.advance(1) // 1 char
	return true
}

// ===== Token extraction =====

pub fn (mut s Scanner) save_stash(from int) string {
	return s.input[from..s.stack_frame()]
}

pub fn (mut s Scanner) skip_ws() {
	for !s.end_of_input() {
		$if windows {
			if s.input[s.stack_frame()] == u8(13) { // eg: WINDOWS ONLY
				s.lc += 1
				s.rc = 0 // reset rows
				s.advance(1) // skip CR
				if s.end_of_input() || s.input[s.stack_frame()] != u8(10) { // skip LF if present
					continue
				}
			}
		}

		if s.input[s.stack_frame()] == u8(10) { // eg: LINUX ONLY
			s.lc += 1
			s.rc = 0 // reset rows
		}

		if s.input[s.stack_frame()] in ' \r\n\t'.bytes() {
			s.advance(1)
			continue
		}

		break
	}
}

pub fn (mut s Scanner) last() !u8 {
	if s.stack[s.frame] > s.input.len {
		return error('Buffer too small ${s.stack[s.frame]}/${s.input.len}')
	}
	return s.input[s.stack_frame() - 1]
}

pub fn (mut s Scanner) pred(func fn (u8) bool) bool {
	if s.end_of_input() || !func(s.input[s.stack_frame()]) {
		return false
	}

	s.advance(1) // 1 char
	return true
}

pub fn (mut s Scanner) many(str string) bool {
	if s.input.len < s.stack_frame() + str.len {
		return false
	}

	if s != s.input[s.stack_frame()..s.stack_frame() + str.len] {
		return false
	}

	s.advance(str.len)
	return true
}

pub fn (mut s Scanner) any() ?u8 {
	if s.end_of_input() {
		return none
	}
	c := s.input[s.stack_frame()]
	s.advance(1) // 1 char
	return c
}

pub fn (s Scanner) syntax_error(m string) util.SyntaxError {
	return util.SyntaxError{
		line: s.lc
		row:  s.rc
		m:    m
	}
}
