module impl

import math
import data as _ { BinaryExpr, Bool, Expr, Function, FunctionCallExpr, IdentifierExpr, IfExpr, LetExpr, LetLambdaExpr, LetRecExpr, LetRecLambdaExpr, MatchExpr, Nil, Number, Pair, PairExpr, ParenthesesExpr, String, Thunk, TypeExpr, UnaryExpr, Value, ValueExpr, WildCardExpr }

@[manualfree]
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
			unsafe { free(vbool) }
			return Bool{true}
		}
		.false {
			vbool := i.input[token.start..token.start + 5]
			assert vbool == 'false'
			unsafe { free(vbool) }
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

@[unsafe]
pub fn (mut i Interpreter) interpret_one(expr Expr) !Value {
	match expr {
		BinaryExpr {
			return i.interpret_binary(expr)
		}
		UnaryExpr {
			return i.interpret_unary(expr)
		}
		ValueExpr {
			return i.env.values.safe_get(expr.value)!
		}
		ParenthesesExpr {
			if expr.expr < 0 {
				return Nil{}
			}
			return i.interpret_one(i.exprs.get(expr.expr))!
		}
		LetExpr, LetRecExpr, LetLambdaExpr, LetRecLambdaExpr {
			return i.interpret_let(expr)
		}
		IdentifierExpr {
			return i.interpret_identifier(expr)
		}
		FunctionCallExpr {
			return i.interpret_function_call(expr)
		}
		IfExpr {
			return i.interpret_if(expr)
		}
		MatchExpr {
			return i.interpret_match(expr)
		}
		PairExpr {
			return i.interpret_pair(expr)
		}
		else {
			return error('unsupported expression')
		}
	}
}

@[unsafe]
fn (mut i Interpreter) interpret_binary(expr BinaryExpr) !Value {
	left := i.interpret_one(i.exprs.get(expr.lhs))!
	right := i.interpret_one(i.exprs.get(expr.rhs))!

	return match expr.infix_op {
		.plus {
			if left is Number && right is Number {
				Number{(left.value.int() + right.value.int()).str()}
			} else {
				error('unsupported operation')
			}
		}
		.minus {
			if left is Number && right is Number {
				Number{(left.value.int() - right.value.int()).str()}
			} else {
				error('unsupported operation')
			}
		}
		.astherisk {
			if left is Number && right is Number {
				Number{(left.value.int() * right.value.int()).str()}
			} else {
				error('unsupported operation')
			}
		}
		.slash {
			if left is Number && right is Number {
				Number{(left.value.int() / right.value.int()).str()}
			} else {
				error('unsupported operation')
			}
		}
		.mod {
			if left is Number && right is Number {
				Number{(left.value.int() % right.value.int()).str()}
			} else {
				error('unsupported operation')
			}
		}
		.caret {
			if left is Number && right is Number {
				a, b := Value(left).as_double(), Value(right).as_double()
				Number{math.pow(a, b).str()}
			} else {
				error('unsupported operation')
			}
		}
		.equalequal {
			if left is Bool && right is Bool {
				Bool{left.value == right.value}
			} else if left is Number && right is Number {
				Bool{left.value.int() == right.value.int()}
			} else if left is String && right is String {
				Bool{left.value == right.value}
			} else if left is Nil && right is Nil {
				Bool{true}
			} else if left is Pair && right is Pair {
				Bool{left == right}
			} else {
				error('unsupported operation')
			}
		}
		.tildeequal {
			if left is Bool && right is Bool {
				Bool{left.value != right.value}
			} else if left is Number && right is Number {
				Bool{left != right}
			} else if left is String && right is String {
				Bool{left != right}
			} else if left is Nil && right is Nil {
				Bool{false}
			} else if left is Pair && right is Pair {
				Bool{left != right}
			} else {
				error('unsupported operation')
			}
		}
		.greaterthan {
			if left is Number && right is Number {
				Bool{left.value.int() > right.value.int()}
			} else {
				error('unsupported operation')
			}
		}
		.lessthan {
			if left is Number && right is Number {
				Bool{left.value.int() < right.value.int()}
			} else {
				error('unsupported operation')
			}
		}
		.greaterthanequal {
			if left is Number && right is Number {
				Bool{left.value.int() >= right.value.int()}
			} else {
				error('unsupported operation')
			}
		}
		.lessthanequal {
			if left is Number && right is Number {
				Bool{left.value.int() <= right.value.int()}
			} else {
				error('unsupported operation')
			}
		}
		.and {
			if left is Bool && right is Bool {
				Bool{left.value && right.value}
			} else {
				error('unsupported operation')
			}
		}
		.or {
			if left is Bool && right is Bool {
				Bool{left.value || right.value}
			} else {
				error('unsupported operation')
			}
		}
		else {
			error('unsupported operation')
		}
	}
}

@[unsafe]
fn (mut i Interpreter) interpret_unary(expr UnaryExpr) !Value {
	val := i.interpret_one(i.exprs.get(expr.conseq))!

	return match expr.prefix {
		.minus {
			if val is Number {
				Number{(-val.value.int()).str()}
			} else {
				error('unsupported operation')
			}
		}
		.not {
			if val is Bool {
				Bool{!val.value}
			} else {
				error('unsupported operation')
			}
		}
		.echo {
			println(val.as_string())
			Nil{}
		}
		else {
			error('unsupported operation')
		}
	}
}

type LetExprAny = LetExpr | LetRecExpr | LetLambdaExpr | LetRecLambdaExpr

@[unsafe]
fn (mut i Interpreter) interpret_let(expr LetExprAny) !Value {
	if expr.in_ != -1 {
		i.env.scopes.push()
		v := i.interpret_one(i.exprs.get(expr.in_))!
		return v
	}

	before := i.env.scopes.scope
	i.env.scopes.set(expr.scope)
	defer { i.env.scopes.set(before) }

	_, raw := i.env.get(expr.name)!
	thunk := raw.extract_value()

	match thunk {
		Function, Thunk {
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

@[unsafe]
fn (mut i Interpreter) interpret_identifier(expr IdentifierExpr) !Value {
	_, raw := i.env.get(expr.name) or { return error('undefined variable "${expr.name}"') }

	if raw.value_type == .thunk {
		return i.thunk_force(mut raw)!
	}

	return raw.extract_value()
}

@[unsafe]
fn (mut i Interpreter) interpret_function_call(expr FunctionCallExpr) !Value {
	mut fun := i.interpret_one(i.exprs.get(expr.fun))!
	mut app := i.interpret_one(i.exprs.get(expr.value))!

	before := i.env.scopes.scope
	defer { i.env.scopes.set(before) }

	mut times := 0

	for mut fun is Function {
		i.env.scopes.push()
		i.env.define_eagerly(fun.param, app)

		fun = i.interpret_one(i.exprs.get(fun.body))!
		app = i.interpret_one(i.expr() or { break })!
		times++
	}

	for _ in 0 .. times {
		i.env.scopes.pop()
	}

	return fun
}

@[unsafe]
fn (mut i Interpreter) interpret_if(expr IfExpr) !Value {
	cond := i.interpret_one(i.exprs.get(expr.cond))! as Bool

	return if cond.value {
		i.interpret_one(i.exprs.get(expr.then))
	} else {
		i.interpret_one(i.exprs.get(expr.else))
	}
}

@[unsafe]
fn (mut i Interpreter) interpret_match(expr MatchExpr) !Value {
	target := i.interpret_one(i.exprs.get(expr.target))!

	for index, cidx in expr.cases {
		e := i.exprs.get(cidx)

		match e {
			ValueExpr, PairExpr {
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

	return error('no matching case found')
}

@[unsafe]
fn (mut i Interpreter) interpret_pair(expr PairExpr) !Value {
	fst, snd := i.interpret_one(i.exprs.get(expr.fst))!, i.interpret_one(i.exprs.get(expr.snd))!

	return Pair{fst, snd}
}
