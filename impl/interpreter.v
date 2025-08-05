module impl

import data as _ { BinaryExpr, Bool, Environment, Expr, ExprBatch, Nil, Number, String, Value, ValueExpr }
import parser as _ { Token, TokenType }

pub struct Interpreter {
pub:
	input string
pub mut:
	stack     []Token
	env       &Environment
	frame     int
	max_pos   int
	exprs     ExprBatch
	last_expr Expr
}

pub fn (i Interpreter) end_of_input() bool {
	return i.frame >= i.stack.len
}

// Advances to the next token, or returns none if at end of stack
fn (mut i Interpreter) next() ?Token {
	if i.frame > i.stack.len {
		return none
	}

	tk := i.stack[i.frame] or { return none }

	if i.frame < i.stack.len {
		i.frame++
		if i.frame > i.max_pos {
			i.max_pos = i.frame
		}
	}

	return tk
}

pub fn (mut i Interpreter) expect(tag TokenType) bool {
	if token := i.next() {
		if token.tag == tag {
			return true
		}
		i.frame--
	}

	return false
}

pub fn (mut i Interpreter) primitive() !Value {
	token := i.next() or { return error('eof in ${@FN} ${i.stack[i.frame - 1]}') }
	mut e := Evaluator{i.input, token.start}

	match token.tag {
		.nil {
			return Nil{}
		}
		.true {
			vbool := i.input[token.start..token.start + 4]
			assert vbool == 'true'
			return Bool{true}
		}
		.false {
			vbool := i.input[token.start..token.start + 5]
			assert vbool == 'false'
			return Bool{false}
		}
		.number, .decimal {
			vnum := e.recalc_num()!
			return Number{vnum}
		}
		.string {
			vstr := e.recalc_str()!
			return String{vstr[1..vstr.len - 1]}
		}
		else {
			panic('invalid code path')
		}
	}
}

pub fn (mut i Interpreter) expr() !Expr {
	e := i.expr_or()!
	assert i.frame == i.stack.len

	i.exprs.add(e)
	return e
}

pub fn (mut i Interpreter) expr_or() !Expr {
	mut lhs := i.expr_and()!

	for i.expect(.or) {
		lhs_index := i.exprs.add(lhs)

		rhs := i.expr_and()!
		rhs_index := i.exprs.add(rhs)

		lhs = BinaryExpr{lhs_index, .or, rhs_index}
	}

	return lhs
}

pub fn (mut i Interpreter) expr_and() !Expr {
	mut lhs := i.expr_eq()!

	for i.expect(.and) {
		lhs_index := i.exprs.add(lhs)

		rhs := i.expr_eq()!
		rhs_index := i.exprs.add(rhs)

		lhs = BinaryExpr{lhs_index, .and, rhs_index}
	}

	return lhs
}

pub fn (mut i Interpreter) expr_eq() !Expr {
	mut lhs := i.expr_noteq()!

	for i.expect(.equalequal) {
		lhs_index := i.exprs.add(lhs)

		rhs := i.expr_noteq()!
		rhs_index := i.exprs.add(rhs)

		lhs = BinaryExpr{lhs_index, .equalequal, rhs_index}
	}

	return lhs
}

pub fn (mut i Interpreter) expr_noteq() !Expr {
	mut lhs := i.single()!

	for i.expect(.tildeequal) {
		lhs_index := i.exprs.add(lhs)

		rhs := i.single()!
		rhs_index := i.exprs.add(rhs)

		lhs = BinaryExpr{lhs_index, .tildeequal, rhs_index}
	}

	return lhs
}

pub fn (mut i Interpreter) single() !Expr {
	primitive := i.primitive()!
	index := i.env.values.add(primitive)

	return ValueExpr{index}
}

@[unsafe]
pub fn (mut i Interpreter) interpret_one() !Value {
	expr := i.expr() or { return error('no value') }
	// eprintln('expressions ${i.exprs.types}')

	match expr {
		BinaryExpr {
			match expr.infix_op {
				.and {
					left, right := i.env.values.get(expr.lhs), i.env.values.get(expr.rhs)
					if left is Bool && right is Bool {
						res := left.value && right.value
						return Bool{res}
					}
					assert false
				}
				.or {
					left, right := i.env.values.get(expr.lhs), i.env.values.get(expr.rhs)
					if left is Bool && right is Bool {
						res := left.value || right.value
						return Bool{res}
					}
					assert false
				}
				.plus {
					left, right := i.env.values.get(expr.lhs), i.env.values.get(expr.rhs)
					if left is Number && right is Number {
						res := left.value.int() + right.value.int()
						return Number{res.str()}
					}
					assert false
				}
				.minus {
					left, right := i.env.values.get(expr.lhs), i.env.values.get(expr.rhs)
					if left is Number && right is Number {
						res := left.value.int() - right.value.int()
						return Number{res.str()}
					}
					assert false
				}
				.equalequal {
					left, right := i.env.values.get(expr.lhs), i.env.values.get(expr.rhs)
					if left is Number && right is Number {
						res := left.value.int() == right.value.int()
						return Bool{res}
					}
					if left is Bool && right is Bool {
						res := left.value == right.value
						return Bool{res}
					}
					assert false
				}
				.tildeequal {
					left, right := i.env.values.get(expr.lhs), i.env.values.get(expr.rhs)
					if left is Number && right is Number {
						res := left.value.int() != right.value.int()
						return Bool{res}
					}
					if left is Bool && right is Bool {
						res := left.value != right.value
						return Bool{res}
					}
					assert false
				}
				else {
					return error('unsupported operation')
				}
			}
		}
		ValueExpr {
			v := i.env.values.get(expr.value)
			return v
		}
		else {
			return error('unsupported expression')
		}
	}

	panic('unreachable')
}

@[inline; unsafe]
pub fn (mut i Interpreter) interpret() !Value {
	// eprintln('got ${i.stack.map(it.tag)}')

	mut v := Value(Nil{})

	for !i.end_of_input() {
		v = i.interpret_one()!
		i.exprs.clear()
		i.env.values.clear()
	}

	return v
}
