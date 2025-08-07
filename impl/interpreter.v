module impl

import data as _ { IfExpr, BinaryExpr, Environment, Expr, ExprBatch, Function, FunctionCallExpr, IdentifierExpr, LetExpr, ParenthesesExpr, Thunk, UnaryExpr, ValueExpr }
import parser as _ { Token, TokenType }

pub struct Interpreter {
pub:
	input string
pub mut:
	stack   []Token
	env     &Environment
	frame   int
	max_pos int
	exprs   &ExprBatch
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

pub fn (mut i Interpreter) expr() !Expr {
	e := i.expr_lambda()!
	i.exprs.add(e)
	return e
}

pub fn (mut i Interpreter) expr_lambda() !Expr {
	for i.expect(.fun) {
		// eprintln('got fun')
		mut args := []string{}
		if token := i.next() {
			if !token.is_identifier() {
				i.frame--
				return i.expr_let()!
			}

			mut e := Evaluator{i.input, token.start}
			args << e.recalc_id()!
		}

		if i.expect(.arrow) {
			// this should go in behaviour.v but it is here just so performance is better
			before := i.env.scopes.scope
			i.env.scopes.push()
			defer { i.env.scopes.set(before) }

			// lambda body
			expr := i.expr_lambda()!

			fun := Function{
				param: args[0]
				body:  expr
				scope: i.env.scopes.scope
			}

			// eprintln('function: ${fun}')

			return ValueExpr{i.env.values.add(fun)}
		}

		return error('expected arrow after function arguments')
	}

	return i.expr_let()
}

pub fn (mut i Interpreter) expr_let() !Expr {
	if i.expect(.let) {
		if token := i.next() {
			if !token.is_identifier() {
				i.frame--
				return i.expr_ifthenelse()
			}

			// this should go in behaviour.v but it is here just so performance is better
			before := i.env.scopes.scope
			defer { i.env.scopes.set(before) }

			mut e := Evaluator{i.input, token.start}
			name := e.recalc_id()!

			if !i.expect(.equal) {
				return error('expected = after identifier in let statement')
			}

			expr := i.expr_lambda()!

			// define: upper scope
			i.env.define(name, Thunk{i.exprs.add(expr), i.env.scopes.scope})

			for i.expect(.doublesemicolon) {
				return LetExpr{name, -1, i.env.scopes.scope}
			}

			if !i.expect(.in) {
				return error("expected 'in 'after 'let' statement")
			}

			// push a new scope for the thunk
			i.env.scopes.push()
			defer { i.env.scopes.pop() }

			// evaluate even another let_in
			// lambda has lowest precedence
			in_expr := i.expr_lambda()!

			if !i.expect(.end) {
				return error("expected 'end' after 'let ... in ...' statement")
			}

			return LetExpr{name, i.exprs.add(in_expr), i.env.scopes.scope}
		}
		return error('expected identifier after let')
	}
	return i.expr_ifthenelse()
}

pub fn (mut i Interpreter) expr_ifthenelse() !Expr {
	for i.expect(.if) {
		cond := i.exprs.add(i.expr_or()!)

		if !i.expect(.then) {
			return error('expected then after if condition')
		}

		// highest precedence is lambda
		then_branch := i.exprs.add(i.expr_lambda()!)

		if !i.expect(.else) {
			return error('expected else after then branch')
		}

		else_branch := i.exprs.add(i.expr_lambda()!)

		return IfExpr{cond, then_branch, else_branch}
	}

	return i.expr_or()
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
	mut lhs := i.expr_gt()!
	for i.expect(.tildeequal) {
		lhs_index := i.exprs.add(lhs)
		rhs := i.expr_gt()!
		rhs_index := i.exprs.add(rhs)
		lhs = BinaryExpr{lhs_index, .tildeequal, rhs_index}
	}

	return lhs
}

pub fn (mut i Interpreter) expr_gt() !Expr {
	mut lhs := i.expr_lt()!
	for i.expect(.greaterthan) {
		lhs_index := i.exprs.add(lhs)

		rhs := i.expr_lt()!
		rhs_index := i.exprs.add(rhs)
		lhs = BinaryExpr{lhs_index, .greaterthan, rhs_index}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_lt() !Expr {
	mut lhs := i.expr_ge()!
	for i.expect(.lessthan) {
		lhs_index := i.exprs.add(lhs)
		rhs := i.expr_ge()!
		rhs_index := i.exprs.add(rhs)
		lhs = BinaryExpr{lhs_index, .lessthan, rhs_index}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_ge() !Expr {
	mut lhs := i.expr_le()!
	for i.expect(.greaterthanequal) {
		lhs_index := i.exprs.add(lhs)
		rhs := i.expr_le()!
		rhs_index := i.exprs.add(rhs)
		lhs = BinaryExpr{lhs_index, .greaterthanequal, rhs_index}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_le() !Expr {
	mut lhs := i.expr_sum()!
	for i.expect(.lessthanequal) {
		lhs_index := i.exprs.add(lhs)
		rhs := i.expr_sum()!
		rhs_index := i.exprs.add(rhs)
		lhs = BinaryExpr{lhs_index, .lessthanequal, rhs_index}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_sum() !Expr {
	mut lhs := i.expr_term()!
	for {
		if i.expect(.plus) {
			lhs_index := i.exprs.add(lhs)
			rhs := i.expr_term()!
			rhs_index := i.exprs.add(rhs)
			lhs = BinaryExpr{lhs_index, .plus, rhs_index}
		} else if i.expect(.minus) {
			lhs_index := i.exprs.add(lhs)
			rhs := i.expr_term()!
			rhs_index := i.exprs.add(rhs)
			lhs = BinaryExpr{lhs_index, .minus, rhs_index}
		} else {
			break
		}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_term() !Expr {
	mut lhs := i.expr_unary()!
	for {
		if i.expect(.astherisk) {
			lhs_index := i.exprs.add(lhs)
			rhs := i.expr_unary()!
			rhs_index := i.exprs.add(rhs)
			lhs = BinaryExpr{lhs_index, .astherisk, rhs_index}
		} else if i.expect(.slash) {
			lhs_index := i.exprs.add(lhs)
			rhs := i.expr_unary()!
			rhs_index := i.exprs.add(rhs)
			lhs = BinaryExpr{lhs_index, .slash, rhs_index}
		} else if i.expect(.mod) {
			lhs_index := i.exprs.add(lhs)
			rhs := i.expr_unary()!
			rhs_index := i.exprs.add(rhs)
			lhs = BinaryExpr{lhs_index, .mod, rhs_index}
		} else {
			break
		}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_unary() !Expr {
	if i.expect(.plus) {
		// unary plus
		return i.expr_unary()!
	} else if i.expect(.minus) {
		// unary minus
		single := i.expr_unary()!
		index := i.exprs.add(single)
		return UnaryExpr{.minus, index}
	} else if i.expect(.not) {
		// unary not
		single := i.expr_unary()!
		index := i.exprs.add(single)
		return UnaryExpr{.not, index}
	} else if i.expect(.tilde) {
		// unary tilde
		single := i.expr_unary()!
		index := i.exprs.add(single)
		return UnaryExpr{.tilde, index}
	}
	return i.expr_pow()!
}

pub fn (mut i Interpreter) expr_pow() !Expr {
	mut lhs := i.expr_parentheses()!
	for i.expect(.caret) {
		lhs_index := i.exprs.add(lhs)
		rhs := i.expr_parentheses()!
		rhs_index := i.exprs.add(rhs)
		lhs = BinaryExpr{lhs_index, .caret, rhs_index}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_parentheses() !Expr {
	for i.expect(.leftparen) {
		start := i.exprs.types.len

		for !i.expect(.rightparen) {
			i.expr()!
		}

		end := i.exprs.types.len

		return ParenthesesExpr{start, end}
	}

	return i.expr_var()!
}

pub fn (mut i Interpreter) expr_var() !Expr {
	if token := i.next() {
		if !token.is_identifier() {
			i.frame--
			// call primitive immediately
			return i.expr_primitive()
		}

		mut e := Evaluator{i.input, token.start}
		name := e.recalc_id()!

		// this should go in behaviour.v but it is here just so performance is better
		if _, raw := i.env.get(name) {
			var := unsafe { raw.extract_value() }
			match var {
				Function {
					val := unsafe { i.interpret_one(i.expr()!)! }
					return FunctionCallExpr{
						fun:   i.env.values.add(var)
						value: i.env.values.add(val)
					}
				}
				else {
					return IdentifierExpr{name, i.env.scopes.scope}
				}
			}
		}

		return IdentifierExpr{name, i.env.scopes.scope}
	}

	panic('unreachable in ${@METHOD}')
}

pub fn (mut i Interpreter) expr_primitive() !Expr {
	primitive := i.primitive()!
	index := i.env.values.add(primitive)

	return ValueExpr{index}
}
