module impl

import math
import data as _ { BinaryExpr, Bool, Expr, Function, FunctionCallExpr, IdentifierExpr, IfExpr, LetExpr, LetLambdaExpr, LetRecExpr, LetRecLambdaExpr, MatchExpr, Nil, Number, ParenthesesExpr, String, Thunk, TypeExpr, UnaryExpr, Value, ValueExpr, WildCardExpr }

pub fn (mut i Interpreter) primitive() !Value {
	token := i.next() or { return error('end of input in ${@METHOD}') }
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
				}
				.minus {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() - right.value.int()
						return Number{res.str()}
					}
				}
				.astherisk {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() * right.value.int()
						return Number{res.str()}
					}
				}
				.slash {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() / right.value.int()
						return Number{res.str()}
					}
				}
				.mod {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						res := left.value.int() % right.value.int()
						return Number{res.str()}
					}
				}
				.caret {
					left := i.interpret_one(i.exprs.get(expr.lhs))!
					right := i.interpret_one(i.exprs.get(expr.rhs))!
					if left is Number && right is Number {
						a, b := Value(left).as_double(), Value(right).as_double()
						return Number{math.pow(a, b).str()}
					}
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
				}
				.not {
					val := i.interpret_one(i.exprs.get(expr.conseq))!
					if val is Bool {
						return Bool{!val.value}
					}
				}
				.echo {
					val := i.interpret_one(i.exprs.get(expr.conseq))!
					println(val.as_string())
					return Nil{}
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
			if expr.expr < 0 {
				return Nil{}
			}

			return i.interpret_one(i.exprs.get(expr.expr))!
		}
		LetExpr, LetRecExpr, LetLambdaExpr, LetRecLambdaExpr {
			if expr.in_ != -1 {
				i.env.scopes.push()
				v := i.interpret_one(i.exprs.get(expr.in_))!
				// i.env.scopes.pop()
				return v
			}

			before := i.env.scopes.scope
			i.env.scopes.set(expr.scope)
			defer { i.env.scopes.set(before) }

			_, raw := i.env.get(expr.name)!
			match raw.extract_value() {
				Thunk, Function {
					val := i.thunk_force(mut raw)!

					if expr is LetRecExpr || expr is LetRecLambdaExpr {
						if val !is Function {
							return error('letrec can only be used with functions')
						}
					}
					if expr is LetExpr || expr is LetLambdaExpr {
						if val is Function {
							i.env.scopes.set(val.scope)
							i.env.define_eagerly(expr.name, Nil{})
						}
					}

					return val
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

			val := raw.extract_value()
			return val
		}
		FunctionCallExpr {
			mut fun := i.interpret_one(i.exprs.get(expr.fun))!
			mut app := i.interpret_one(i.exprs.get(expr.value))!

			before := i.env.scopes.scope
			defer { i.env.scopes.set(before) }

			mut times := 0
			for mut fun is Function {
				i.env.scopes.push()
				i.env.define_eagerly(fun.param, app)

				fun = i.interpret_one(fun.body)!
				app = i.interpret_one(i.expr() or { break })!
				times++
			}

			for _ in 0 .. times {
				i.env.scopes.pop()
			}

			return fun
		}
		IfExpr {
			cond := i.interpret_one(i.exprs.get(expr.cond))! as Bool

			return if cond.value {
				i.interpret_one(i.exprs.get(expr.then))
			} else {
				i.interpret_one(i.exprs.get(expr.else))
			}
		}
		MatchExpr {
			target := i.interpret_one(i.exprs.get(expr.target))!

			for index, cidx in expr.cases {
				e := i.exprs.get(cidx)

				match e {
					ValueExpr {
						if target == i.interpret_one(e)! {
							return i.interpret_one(i.exprs.get(expr.blocks[index]))
						}
						continue
					}
					WildCardExpr {
						last_case := index == expr.cases.len - 1
						if last_case {
							return i.interpret_one(i.exprs.get(expr.blocks[index]))
						}
						continue
					}
					else {
						panic('unreachable in ${@METHOD}, got ${typeof(e).name}, perhaps non exhaustive pattern?')
					}
				}
			}
		}
		else {
			return error('unsupported expression')
		}
	}

	panic('unreachable in ${@METHOD} Expr was ${expr.type_name()}')
}

@[inline; unsafe]
pub fn (mut i Interpreter) interpret() !Value {
	mut v := Value(Nil{})
	for !i.end_of_input() {
		expr := i.expr()!
		match expr {
			TypeExpr {
				i.interpret_one(expr)!
				continue
			}
			else {
				v = i.interpret_one(expr)!
			}
		}
	}

	return v
}
