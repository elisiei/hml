module interpreter

import constants
import token as _ { Token }
import ast as _ { VuaBool, VuaFunction, VuaNil, VuaNumber, VuaString, VuaTable, VuaTableEntry, VuaValue }

pub struct Raw {
pub:
	token Token
	value VuaValue
}

pub struct TreeWalker {
pub:
	// full input of the whole program
	// this makes it easier to re-tokenize on-demand instead of storing useless end positions in tokens
	input string
pub mut:
	// current token stack representing a full line of code
	stack []Token
	// environment for variable lookups, each variable has its own value or token stack
	env &Environment
	// current position in the stack
	frame int
	// max position reached in the stack, used for rollback
	max_pos int
mut:
	// acc for the last expression evaluated
	// this may be removed? idk
	last_expr VuaValue = VuaNil{}
	depth     int
}

pub fn (mut tw TreeWalker) update(v VuaValue) {
	tw.last_expr = v
}

pub fn (tw TreeWalker) acc() VuaValue {
	// assert tw.last_expr !is VuaNil, 'failed in ${@METHOD}'
	return tw.last_expr
}

pub fn (tw TreeWalker) end_of_input() bool {
	eof := tw.frame >= tw.stack.len
	if eof && tw.depth != 0 {
		panic('mismatched parentheses')
	}
	return eof
}

// Advances to the next token, or returns none if at end of stack
pub fn (mut tw TreeWalker) next() ?Token {
	if tw.frame < tw.stack.len {
		tk := tw.stack[tw.frame]
		tw.frame++
		if tw.frame > tw.max_pos {
			tw.max_pos = tw.frame
		}
		if tk.tag == .eof {
			return none
		}
		return tk
	}
	return none
}

// Rollback to previous token position
pub fn (mut tw TreeWalker) rollback() {
	if tw.frame > 0 {
		tw.frame--
	}
}

// Returns the keyword string if the next token is a .keyword, else none
pub fn (mut tw TreeWalker) keyword_str(token Token) !string {
	if token.tag != .keyword {
		return error('Expected identifier, but found ${token.tag}')
	}

	mut e := Evaluator{tw.input, token.start}
	id := e.recalc_id() or {
		return error('${@FN}: expected keyword but found ${rune(tw.input[token.start - 1])}')
	}
	for _, v in constants.keywords {
		if v == id {
			return id
		}
	}
	return error('${@FN}: expected keyword found identifier "${rune(e.input[e.input.len - 1])}"')
}

// Returns the identifier string if the next token is a .identifier, else none
pub fn (mut tw TreeWalker) identifier_str(token Token) !string {
	if token.tag != .identifier {
		return error('Expected identifier, but found ${token.tag}')
	}

	mut e := Evaluator{tw.input, token.start}
	id := e.recalc_id() or {
		return error('${@FN}: expected identifier but found ${rune(tw.input[token.start - 1])}')
	}
	if some := constants.keywords[id] {
		return error('${@FN} expected identifier found keyword "${some}"')
	} else {
		return id
	}
}

pub fn (mut tw TreeWalker) expr_primitive(token Token) ! {
	mut e := Evaluator{tw.input, token.start}

	match token.tag {
		.nil {
			tw.update(VuaNil{})
		}
		.true {
			vbool := tw.input[token.start..token.start + 4]
			assert vbool == 'true'
			tw.update(VuaBool{true})
		}
		.false {
			vbool := tw.input[token.start..token.start + 5]
			assert vbool == 'false'
			tw.update(VuaBool{false})
		}
		.number, .decimal {
			vnum := e.recalc_num()!
			tw.update(VuaNumber{vnum})
		}
		.string {
			vstr := e.recalc_str()!
			tw.update(VuaString{vstr[1..vstr.len - 1]})
		}
		else {
			panic('invalid code path')
		}
	}
}

pub fn (mut tw TreeWalker) expr_table_start(token Token) ! {
	if token.tag != .table_start {
		return error('Unexpected token ${token.tag}')
	}

	mut names := []string{}
	mut values := []VuaValue{}
	mut found_end := false

	for fst in tw {
		match fst.tag {
			.pipe {
				mut params := []string{len: 0, cap: 256, init: ''}

				for some in tw {
					if some.tag == .pipe {
						break
					}
					id := tw.identifier_str(some)!

					params << id
				}

				mut lambda_rhs := []Token{}

				for some in tw {
					if some.tag == .table_end {
						break
					}
					lambda_rhs << some
				}

				before := tw.env.scope
				tw.env.push_scope()
				defer { tw.env.set_scope(before) }

				fun := VuaFunction{
					name:  'lambda'
					args:  params
					body:  lambda_rhs
					scope: tw.env.scope
				}
				tw.update(fun)
				return
			}
			.table_start {
				found_end = false
				continue
			}
			.table_end {
				found_end = true
				break
			}
			else {
				if fst.tag == .table_end {
					found_end = true
					break
				}

				key := tw.identifier_str(fst)!

				eq := tw.next() or { return error('wtf?') }

				mut e := Evaluator{tw.input, eq.start}
				s, _ := e.recalc_op(eq.tag)!
				assert s == '='

				snd := tw.next() or {
					return error('cannot find matching value for ${key}, instead got: ${tw.stack[tw.stack.len - 1].tag}')
				}

				if snd.tag == .table_end {
					return error('cannot find matching value for ${key}, instead got: ${snd.tag}')
				}

				tw.expr(snd) or { return error('could not evaluate table entry eagerly ${err}') }

				val := tw.acc()
				names << key
				values << val
			}
		}
	}

	assert found_end, 'table did not end'

	mut table := VuaTable{}
	mut entries := []VuaTableEntry{}

	for i := 0; i < names.len; i++ {
		key := names[i]
		val := values[i]
		entries << VuaTableEntry{key, val}
		table.index[key] = entries.len - 1
	}
	table.entries = entries

	tw.update(table)
	eprintln('function ${@FN} succeded at ${tw.stack[tw.stack.len - 1].tag}')
	return
}

pub fn (mut tw TreeWalker) expr_prefix(token Token) ! {
	mut e := Evaluator{tw.input, token.start}
	id := e.recalc_id()!
	match id {
		'not' {
			not_b := !tw.eval_expr()!.value.as_bool()
			tw.update(VuaBool{not_b})
			return
		}
		'neg' {
			neg := -tw.eval_expr()!.value.as_number()
			tw.update(VuaNumber{neg.str()})
			return
		}
		else {
			return
		}
	}
}

pub fn (mut tw TreeWalker) expr_operator() ! {
	panic('TODO')
}

pub fn (mut tw TreeWalker) expr_identifier(token Token) ! {
	mut e := Evaluator{tw.input, token.start}
	name := e.recalc_id() or { return error('finding var in ${@FN} encountered error') }

	// function call syntax
	mut args := []VuaValue{}

	// found var
	mut var := tw.env.var_get(name) or {
		// tw.update(VuaNil{})
		panic('undefined')
		return
	}

	arguments := tw.eval_expr() or {
		unsafe {
			goto is_var
		}
		Raw{}
	}

	if arguments.value !is VuaNil {
		args << arguments.value
	}

	// found function
	if args.len > 0 && mut var is Var {
		fun := tw.env.functions[var.value]

		for fun.args.len > args.len {
			// in any case
			// try to look up for more variables
			conseq := tw.eval_expr() or {
				// otherwise
				// partially apply this shit
				before := tw.env.scope
				tw.env.push_scope()
				defer { tw.env.set_scope(before) }

				for i, arg in args {
					if some := fun.args[i] {
						tw.env.var_set(some, arg)
					}
				}
				eprintln('remaining args: ${fun.args[args.len..]}')

				tw.update(VuaFunction{
					name:  name
					args:  fun.args[args.len..]
					body:  fun.body
					scope: tw.env.scope
				})
				return
			}
			args << conseq.value
		}

		call(mut tw, fun, args)!

		return
	}

	is_var:
	match mut var {
		Var {
			val := match var.type {
				'nil' {
					VuaValue(VuaNil{})
				}
				'number' {
					tw.env.numbers[var.value]
				}
				'string' {
					tw.env.strings[var.value]
				}
				'bool' {
					tw.env.bools[var.value]
				}
				'function' {
					tw.env.functions[var.value]
				}
				'table' {
					tw.env.tables[var.value]
				}
				else {
					panic('unreachable')
				}
			}

			tw.update(val)
		}
		Binding {
			mut line_tw := TreeWalker{
				input: tw.input
				stack: var.body
				env:   tw.env
			}
			// let a = 1
			res := line_tw.eval_expr()!
			tw.update(res.value)

			match res.value {
				VuaFunction {
					assert args.len > 0
					f := VuaFunction{
						body: var.body
					}
					call(mut tw, f, args)!
				}
				else {
					tw.env.var_set(name, tw.acc())
				}
			}
		}
	}
}

pub fn (mut tw TreeWalker) eval_expr() !Raw {
	tk := tw.next() or { return error('eof') }
	tw.expr(tk)!
	acc := tw.acc()
	if acc !is VuaNil {
		return Raw{tk, acc}
	}
	return error('expr is nil')
}

pub fn (mut tw TreeWalker) expr(token Token) ! {
	match token.tag {
		.table_start {
			tw.expr_table_start(token)!
			eprintln('ok (table)')
		}
		.parentheses_left {
			tw.depth++
			tw.update(VuaNil{})
			eprintln('ok (parens start)')
		}
		.parentheses_right {
			tw.depth--
			eprintln('ok (parens end)')
		}
		.prefix {
			tw.expr_prefix(token)!
			eprintln('ok (prefix)')
		}
		.operator, .operator_len2, .operator_len3 {
			tw.rollback()
			tw.rollback()

			tw.expr_operator()!
			eprintln('ok (op)')
		}
		.identifier {
			tw.expr_identifier(token)!
			eprintln('ok (id)')
		}
		.nil, .true, .false, .number, .decimal, .string {
			tw.expr_primitive(token)!
			eprintln('ok (primitive)')
		}
		.keyword {
			tw.keyword_expr(token)!
			eprintln('ok (keyword)')
		}
		.comment {
			return
		}
		else {
			tw.rollback()
			return error('unexpected type ${token.tag} in ${@FN}')
		}
	}
}

pub fn (mut tw TreeWalker) keyword_expr(token Token) ! {
	keyword := tw.keyword_str(token)!

	match keyword {
		constants.keywords['open'] {
			tk := tw.next() or { return }
			id := tw.identifier_str(tk)!
			if mod := tw.env.var_get(id) {
				if mod is Var {
					table := tw.env.tables[mod.value]
					for entry in table.entries {
						lhs, rhs := entry.lhs, entry.rhs

						tw.env.var_set(lhs, rhs)
					}
				}
			}
		}
		// TODO?
		constants.keywords['begin'] {
			tw.env.push_scope()

			mut found_end := false
			for tk in tw {
				if tk.tag == .keyword {
					if tw.keyword_str(tk)! == 'end' {
						tw.env.pop_scope()
						found_end = true
						break
					}
				}
				tw.expr(tk) or { break }
			}
			assert found_end, 'begin must have a matching end, last token ${tw.input[tw.stack[tw.stack.len - 1].start..]}'
		}
		constants.keywords['let'], constants.keywords['let!'] {
			let_lhs := tw.identifier_str(tw.next() or { return })!

			if _var := tw.env.var_get(let_lhs) {
				if _var is Var {
					return error('variable "${let_lhs}" already defined')
				}
			}

			mut args := []string{}

			for id in tw {
				args << tw.identifier_str(id) or {
					tw.rollback()
					break
				}
			}

			eq := tw.next() or {
				// let a
				tw.update(VuaString{let_lhs})
				return
			}

			mut e := Evaluator{tw.input, eq.start}
			s, _ := e.recalc_op(eq.tag)!
			assert s == '='

			mut let_rhs := []Token{len: 0, cap: 256, init: Token{}}

			mut found_in := false
			for rhs in tw {
				match rhs.tag {
					.keyword {
						if tw.keyword_str(rhs)! == constants.keywords['in'] {
							found_in = true
							break
						}
					}
					.semicolon, .newline {
						break
					}
					else {
						let_rhs << rhs
					}
				}
			}
			assert let_rhs.len > 0

			if found_in {
				tw.env.push_scope()
				defer { tw.env.pop_scope() }

				if args.len > 0 {
					fun := VuaFunction{
						name:  let_lhs
						args:  args
						body:  let_rhs
						scope: tw.env.scope
					}

					// function
					tw.env.var_set(let_lhs, fun)
					tw.update(fun)
				} else {
					call(mut tw, VuaFunction{ body: let_rhs }, []VuaValue{})!
					tw.env.var_set(let_lhs, tw.acc())
				}

				_ := tw.eval_expr()!
				return
			}

			if let_rhs.len == 0 {
				return error('no expression found for variable ${let_lhs}')
			}

			// let sq a = a*a
			if args.len > 0 {
				before := tw.env.scope
				tw.env.push_scope()

				fun := VuaFunction{
					name:  let_lhs
					args:  args
					body:  let_rhs
					scope: tw.env.scope
				}
				// eprintln('create scope ${tw.env.scope} for ${lhs}')
				tw.env.set_scope(before)

				tw.env.var_set(let_lhs, fun)
				tw.update(fun)
			} else { // let! add = {|a b| a+b}
				if keyword == 'let!' {
					call(mut tw, VuaFunction{ body: let_rhs }, []VuaValue{})!
					tw.env.var_set(let_lhs, tw.acc())
				}
				if keyword == 'let' {
					tw.env.var_def_binding(let_lhs, let_rhs)
				}
			}

			tw.update(VuaString{let_lhs})
		}
		constants.keywords['if'] {
			tw.eval_expr()!
			mut cond := tw.acc()
			assert cond is VuaBool, 'cond must be bool'

			found_then := tw.keyword_str(tw.next() or { return })! == 'then'
			assert found_then, 'if statement must have a "then" keyword'

			if found_then {
				tw.env.push_scope()
			}

			found_else := tw.keyword_str(tw.next() or { return })! == 'else'
			assert found_else, 'if statemnt must have an "else" branch'

			if found_else {
				tw.env.pop_scope()
				tw.env.push_scope()
			}

			resolved := tw.eval_expr()!
			tw.env.pop_scope()

			assert resolved.value !is VuaNil, 'Evaluation of either branch failed, got nil instead'
		}
		else {
			kw := tw.keyword_str(token)!
			return error('unexpected keyword ${kw}')
		}
	}
}
