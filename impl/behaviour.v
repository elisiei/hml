module impl

import math
import data as _ { BinaryExpr, IfExpr, Bool, Expr, Function, FunctionCallExpr, IdentifierExpr, LetExpr, Nil, Number, ParenthesesExpr, String, Thunk, UnaryExpr, Value, ValueExpr }

pub fn (mut i Interpreter) primitive() !Value {
	token := i.next() or { panic(err) }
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
			return error('invalid tag, got ${token.tag}')
		}
	}
}

@[unsafe]
pub fn (mut i Interpreter) interpret_one(expr Expr) !Value {
	$if debug {
		for index, e in i.exprs.iter() {
			eprintln('expr(${index}): ${e}')
		}
	}

	match expr {
		BinaryExpr {
			match expr.infix_op {
				// working interpreter finally 8:27 of august 5th 2025!
				.plus {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() + right.value.int()
						return Number{res.str()}
					}
					assert false
				}
				.minus {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() - right.value.int()
						return Number{res.str()}
					}
					assert false
				}
				.astherisk {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() * right.value.int()
						return Number{res.str()}
					}
					assert false
				}
				.slash {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() / right.value.int()
						return Number{res.str()}
					}
					assert false
				}
				.mod {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() % right.value.int()
						return Number{res.str()}
					}
					assert false
				}
				.caret {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						a, b := Value(left).as_double(), Value(right).as_double()
						res := math.pow(a, b)
						return Number{res.str()}
					}
					assert false
				}
				.equalequal {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Bool && right is Bool {
						return Bool{left.value == right.value}
					} else if left is Number && right is Number {
						return Bool{left.value.int() == right.value.int()}
					} else if left is String && right is String {
						return Bool{left.value == right.value}
					} else if left is Nil && right is Nil {
						return Bool{true}
					} else {
						return error('unsupported operation')
					}
				}
				.tildeequal {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Bool && right is Bool {
						return Bool{left.value != right.value}
					} else if left is Number && right is Number {
						return Bool{left.value.int() != right.value.int()}
					} else if left is String && right is String {
						return Bool{left.value != right.value}
					} else if left is Nil && right is Nil {
						return Bool{false}
					} else {
						return error('unsupported operation')
					}
				}
				.greaterthan {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						return Bool{left.value.int() > right.value.int()}
					} else {
						return error('unsupported operation')
					}
				}
				.lessthan {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						return Bool{left.value.int() < right.value.int()}
					} else {
						return error('unsupported operation')
					}
				}
				.greaterthanequal {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						return Bool{left.value.int() >= right.value.int()}
					} else {
						return error('unsupported operation')
					}
				}
				.lessthanequal {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						return Bool{left.value.int() <= right.value.int()}
					} else {
						return error('unsupported operation')
					}
				}
				.and {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Bool && right is Bool {
						return Bool{left.value && right.value}
					} else {
						return error('unsupported operation')
					}
				}
				.or {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Bool && right is Bool {
						return Bool{left.value || right.value}
					} else {
						return error('unsupported operation')
					}
				}
				else {
					return error('unsupported operation')
				}
			}
		}
		UnaryExpr {
			match expr.prefix {
				.minus {
					val := i.interpret_one(i.exprs.get(expr.conseq))!
					if val is Number {
						res := -val.value.int()
						return Number{res.str()}
					}
					assert false
				}
				.not {
					val := i.interpret_one(i.exprs.get(expr.conseq))!
					if val is Bool {
						return Bool{!val.value}
					}
					assert false
				}
				else {
					return error('unsupported operation')
				}
			}
		}
		ValueExpr {
			v := i.env.values.safe_get(expr.value)!
			return v
		}
		ParenthesesExpr {
			start, end := int(expr.start), int(expr.end)

			if start == end {
				return Nil{}
			}

			mut v := Value(Nil{})
			for index in start .. end {
				v = i.interpret_one(i.exprs.get(index))!
			}

			return v
		}
		LetExpr {
			before := i.env.scopes.scope
			i.env.scopes.set(expr.scope)
			defer { i.env.scopes.set(before) }

			if expr.in != -1 {
				return i.interpret_one(i.exprs.get(expr.in))!
			}

			_, raw := i.env.get(expr.name)!
			match raw.extract_value() {
				Thunk {
					return i.thunk_force(mut raw)!
				}
				else {
					return error('expected thunk, got ${typeof(expr).name}')
				}
			}
		}
		IdentifierExpr {
			// eprintln('looking up identifier: ${expr.name} in scope ${i.env.scopes.scope}')
			_, raw := i.env.get(expr.name) or { return error('undefined variable "${expr.name}"') }

			if raw.value_type == .thunk {
				val := i.thunk_force(mut raw)!
				return val
			}

			return unsafe { raw.extract_value() }
		}
		FunctionCallExpr {
			fun := i.env.values.get(expr.fun) as Function

			before := i.env.scopes.scope
			i.env.scopes.set(fun.scope)
			defer { i.env.scopes.set(before) }

			// eprintln('calling function: ${fun} with param: ${fun.param} in scope ${fun.scope}')

			i.env.define_eagerly(fun.param, i.env.values.get(expr.value))
			result := i.interpret_one(fun.body)!
			// scope := i.env.scopes.current()

			// eprintln('result of function call: ${result} by means of ${fun.body} by means of ${scope.vars} * ${scope.thunks}')
			// eprintln('${i.env.values.types}')

			return result
		}
		IfExpr {
			cond := i.interpret_one(i.exprs.get(expr.cond))! as Bool

			if cond.value {
				return i.interpret_one(i.exprs.get(expr.then))
			} else {
				return i.interpret_one(i.exprs.get(expr.else))
			}
		}
		else {
			return error('unsupported expression')
		}
	}

	panic('unreachable in ${@METHOD}')
}

@[inline; unsafe]
pub fn (mut i Interpreter) interpret() !Value {
	// eprintln('got ${i.stack.map(it.tag)}')

	mut v := Value(Nil{})
	for !i.end_of_input() {
		v = i.interpret_one(i.expr()!)!
	}

	return v
}
