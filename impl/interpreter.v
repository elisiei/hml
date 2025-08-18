module impl

import data as _ { BinaryExpr, Environment, Expr, ExprBatch, ExprIndex, Function, FunctionCallExpr, IdentifierExpr, IfExpr, LetExpr, LetLambdaExpr, LetRecExpr, LetRecLambdaExpr, MatchExpr, PairExpr, ParenthesesExpr, Thunk, TypeableExpr, UnaryExpr, ValueExpr, WildCardExpr, WildCardExpr }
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

pub fn (mut i Interpreter) expect_literal() bool {
	if token := i.next() {
		if token.is_literal() {
			return true
		}
		i.frame--
	}
	return false
}

pub fn (mut i Interpreter) expect_identifier() ?string {
	if token := i.next() {
		if token.is_identifier() {
			mut e := Evaluator{i.input, token.start}
			return e.recalc_id() or { return none }
		}
		i.frame--
	}
	return none
}

pub fn (mut i Interpreter) expect_comment() ?string {
	if token := i.next() {
		if token.tag == .comment {
			mut e := Evaluator{i.input, token.start}
			return e.recalc_comment() or { return none }
		}
		i.frame--
	}
	return none
}

pub fn (i &Interpreter) peek() Token {
	return if i.frame < i.stack.len { i.stack[i.frame] } else { Token{0, .eof} }
}

pub fn (mut i Interpreter) expr() !Expr {
	e := i.expr_comment()!
	i.exprs.add(e)
	return e
}

pub fn (mut i Interpreter) expr_comment() !Expr {
	if com := i.expect_comment() {
		$if debug {
			println('com: (* ${com} *)')
		}
	}

	return i.expr_type()
}

pub fn (mut i Interpreter) expr_type() !Expr {
	for i.expect(.datatype) {
		if name := i.expect_identifier() {
			eprintln('typename: ${name}')
		}
	}

	return i.expr_let()
}

pub fn (mut i Interpreter) expr_let() !Expr {
	if !i.expect(.let) {
		return i.expr_ifthenelse()!
	}

	is_recursive := i.expect(.rec)

	if name := i.expect_identifier() {
		mut params := []string{}

		for {
			if i.expect(.equal) {
				break
			}

			param := i.expect_identifier() or {
				return error('expected pattern or equal sign, but got ${err}')
			}

			params << param
		}

		// this should go in behaviour.v but it is here just so performance is better
		before := i.env.scopes.scope
		defer { i.env.scopes.set(before) }

		mut expr := Expr(ValueExpr{-1})

		if params.len > 0 {
			// read expr_lambda for more info ig
			i.env.scopes.push()
			fun := i.splat(params, i.expr_let()!)
			expr = ValueExpr{i.env.values.add(fun)}
			i.env.scopes.set(before)
		} else {
			expr = i.expr_let()!
		}

		i.env.define(name, Thunk{i.exprs.add(expr), i.env.scopes.scope})

		if i.expect(.doublesemicolon) {
			return match true {
				params.len > 0 && is_recursive {
					LetRecLambdaExpr{name, -1, i.env.scopes.scope}
				}
				params.len > 0 {
					LetLambdaExpr{name, -1, i.env.scopes.scope}
				}
				is_recursive {
					LetRecExpr{name, -1, i.env.scopes.scope}
				}
				else {
					LetExpr{name, -1, i.env.scopes.scope}
				}
			}
		}

		if i.expect(.in) {
			in_expr := i.expr_let()!

			return match true {
				params.len > 0 && is_recursive {
					LetRecLambdaExpr{name, i.exprs.add(in_expr), i.env.scopes.scope}
				}
				params.len > 0 {
					LetLambdaExpr{name, i.exprs.add(in_expr), i.env.scopes.scope}
				}
				is_recursive {
					LetRecExpr{name, i.exprs.add(in_expr), i.env.scopes.scope}
				}
				else {
					LetExpr{name, i.exprs.add(in_expr), i.env.scopes.scope}
				}
			}
		}

		return error("expected 'in' or ';;' after 'let ${name} ='")
	}

	return error("expected identifier after 'let'")
}

pub fn (mut i Interpreter) expr_ifthenelse() !Expr {
	for i.expect(.if) {
		cond := i.exprs.add(i.expr_let()!)

		if !i.expect(.then) {
			return error('expected then after if condition')
		}

		// highest precedence is lambda
		then_branch := i.exprs.add(i.expr_let()!)

		if !i.expect(.else) {
			return error('expected else after then branch')
		}

		else_branch := i.exprs.add(i.expr_let()!)

		return IfExpr{cond, then_branch, else_branch}
	}

	return i.expr_match()
}

pub fn (mut i Interpreter) expr_match() !Expr {
	for i.expect(.match) {
		target := i.exprs.add(i.expr_let()!)

		if !i.expect(.with) {
			return error("expected 'with' after 'match ...'")
		}

		mut cases, mut blocks := []ExprIndex{}, []ExprIndex{}

		i.expect(.pipe) // totally optional btw

		for {
			case := i.expr_let() or { break }

			match case {
				ValueExpr, PairExpr {
					cases << i.exprs.add(case)
				}
				WildCardExpr {
					cases << i.exprs.add(case)
				}
				else {
					return error('match may only contain known values, wildcards or patterns')
				}
			}

			if !i.expect(.arrow) {
				return error('missing arrow in case statement #${cases.len}')
			}

			blocks << i.exprs.add(i.expr_let()!)

			if !i.expect(.pipe) {
				break
			}
		}

		if cases.len < 1 {
			return error('match may contain one or more cases')
		}

		return MatchExpr{target, cases, blocks}
	}

	return i.expr_lambda()
}

// transforms fun x y z -> ... into fun x -> fun y -> fun z -> ...
fn (mut i Interpreter) splat(params []string, body Expr) Function {
	if params.len == 1 {
		return Function{params[0], i.exprs.add(body), i.env.scopes.scope}
	}

	fun := i.splat(params[1..], body) as Function
	return Function{
		param: params[0]
		body:  i.exprs.add(ValueExpr{i.env.values.add(fun)})
		scope: i.env.scopes.scope
	}
}

pub fn (mut i Interpreter) expr_lambda() !Expr {
	for i.expect(.fun) {
		mut params := []string{}

		params << i.expect_identifier() or {
			return error("expected identifier after 'fun' keyword")
		}

		for {
			if i.expect(.arrow) {
				break
			}

			param := i.expect_identifier() or {
				return error("expected identifier after 'fun' keyword")
			}

			params << param
		}

		// this should go in behaviour.v but it is here just so performance is better
		before := i.env.scopes.scope
		i.env.scopes.push()
		defer { i.env.scopes.set(before) }

		body := i.expr_let() or {
			return error('expected function body after arrow, instead errore\'d: ${err}')
		}

		// fun x -> fun y -> fun z -> ...
		fun := i.splat(params, body)
		return ValueExpr{i.env.values.add(fun)}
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
	mut lhs := i.expr_pipe()!
	for i.expect(.and) {
		lhs_index := i.exprs.add(lhs)
		rhs := i.expr_pipe()!
		rhs_index := i.exprs.add(rhs)
		lhs = BinaryExpr{lhs_index, .and, rhs_index}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_pipe() !Expr {
	mut lhs := i.expr_eq()!
	for i.expect(.pipegt) {
		lhs_index := i.exprs.add(lhs)
		rhs := i.expr_eq()!
		rhs_index := i.exprs.add(rhs)
		lhs = FunctionCallExpr{
			fun:   rhs_index
			value: lhs_index
		}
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
	mut lhs := i.expr_pow()!
	for {
		if i.expect(.astherisk) {
			lhs_index := i.exprs.add(lhs)
			rhs := i.expr_pow()!
			rhs_index := i.exprs.add(rhs)
			lhs = BinaryExpr{lhs_index, .astherisk, rhs_index}
		} else if i.expect(.slash) {
			lhs_index := i.exprs.add(lhs)
			rhs := i.expr_pow()!
			rhs_index := i.exprs.add(rhs)
			lhs = BinaryExpr{lhs_index, .slash, rhs_index}
		} else if i.expect(.mod) {
			lhs_index := i.exprs.add(lhs)
			rhs := i.expr_pow()!
			rhs_index := i.exprs.add(rhs)
			lhs = BinaryExpr{lhs_index, .mod, rhs_index}
		} else {
			break
		}
	}
	return lhs
}

pub fn (mut i Interpreter) expr_pow() !Expr {
	mut lhs := i.expr_unary()!
	for i.expect(.caret) {
		lhs_index := i.exprs.add(lhs)
		rhs := i.expr_unary()!
		rhs_index := i.exprs.add(rhs)
		lhs = BinaryExpr{lhs_index, .caret, rhs_index}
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
	} else if i.expect(.echo) {
		// unary tilde
		single := i.expr_unary()!
		index := i.exprs.add(single)
		return UnaryExpr{.echo, index}
	}
	return i.expr_typeable()!
}

pub fn (mut i Interpreter) expr_typeable() !Expr {
	mut lhs := i.expr_call()!

	for i.expect(.colon) {
		rhs := i.expr_call()!
		return TypeableExpr{i.exprs.add(lhs), i.exprs.add(rhs)}
	}

	return lhs
}

pub fn (mut i Interpreter) expr_call() !Expr {
	mut lhs := i.expr_atom()!

	for {
		rhs := i.expr_atom() or { break }
		// precedence, if it fails it means we break from the loop
		unsafe {
			lhs = FunctionCallExpr{
				fun:   i.exprs.add(lhs)
				value: i.exprs.add(rhs)
			}
		}
	}

	return lhs
}

pub fn (mut i Interpreter) expr_atom() !Expr {
	if i.expect(.leftparen) {
		fst := i.expr_let() or {
			if i.expect(.rightparen) {
				return ParenthesesExpr{-1}
			}
			return error('expected expression after left parenthesis at ${i.stack[i.frame - 1].start}')
		}

		if i.expect(.comma) {
			snd := i.expr_let()!
			if i.expect(.rightparen) {
				return PairExpr{i.exprs.add(fst), i.exprs.add(snd)}
			}
		}

		if i.expect(.rightparen) {
			return ParenthesesExpr{i.exprs.add(fst)}
		}

		return error('unclosed parenthesis at ${i.stack[i.frame - 1].start}')
	}

	if i.expect(.begin) {
		expr := i.expr_let() or {
			if i.expect(.end) {
				return ParenthesesExpr{-1}
			}
			return error('expected expression after begin at ${i.stack[i.frame - 1].start}')
		}
		if i.expect(.end) {
			return ParenthesesExpr{i.exprs.add(expr)}
		}
		return error('unclosed begin at ${i.stack[i.frame - 1].start}')
	}

	if name := i.expect_identifier() {
		if name == '_' {
			return WildCardExpr{}
		}
		return IdentifierExpr{name, i.env.scopes.scope}
	}

	if i.peek().is_literal() {
		return i.expr_primitive()!
	}

	return error('end of input while parsing expression, expected identifier or primitive, got ${i.peek()}')
}

pub fn (mut i Interpreter) expr_primitive() !Expr {
	primitive := i.primitive()!
	index := i.env.values.add(primitive)

	return ValueExpr{index}
}
