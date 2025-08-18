module data

import parser as _ { TokenType }

pub type ExprIndex = int

// a
pub struct ValueExpr {
pub:
	value EnvironmentIndex
}

// if_ a then b else c
pub struct IfExpr {
pub:
	cond ExprIndex
	then ExprIndex
	else ExprIndex
}

// a + a
pub struct BinaryExpr {
pub:
	lhs      ExprIndex
	infix_op TokenType
	rhs      ExprIndex
}

// -a
pub struct UnaryExpr {
pub:
	prefix TokenType
	conseq ExprIndex
}

// f a
pub struct FunctionCallExpr {
pub:
	name  string
	fun   ExprIndex
	value ExprIndex
}

// a
pub struct IdentifierExpr {
pub:
	name  string
	scope ScopeIndex
}

// (a)
pub struct ParenthesesExpr {
pub:
	expr ExprIndex
}

// [a]
pub struct BracketsExpr {
pub:
	expr ExprIndex
}

// {a}
pub struct CurlyBracesExpr {
pub:
	expr ExprIndex
}

// let a = b in c
// let a = b;;
pub struct LetExpr {
pub:
	name  string
	in_ ExprIndex
	scope ScopeIndex
}

// let rec a = fun x -> x in c
pub struct LetRecExpr {
pub:
	name string
	in_ ExprIndex
	scope ScopeIndex
}

// let a b c = ...
pub struct LetLambdaExpr {
pub:
	name string
	in_ ExprIndex
	scope ScopeIndex
}

// let rec a b c = ...
pub struct LetRecLambdaExpr {
pub:
	name string
	in_ ExprIndex
	scope ScopeIndex
}

// type f 'x = a
pub struct TypeExpr {
pub:
	name string
	generics []string
	expr ExprIndex
}

// match a with b -> c | d -> e
pub struct MatchExpr {
pub:
	target ExprIndex
	cases  []ExprIndex
	blocks []ExprIndex
}

pub struct WildCardExpr {}

// (a, b)
pub struct PairExpr {
pub:
	fst ExprIndex
	snd ExprIndex
}

// a -> b
pub struct ArrowExpr {
pub:
	lhs ExprIndex
	rhs ExprIndex
}

// (a : b)
pub struct TypeableExpr {
pub:
	lhs ExprIndex
	rhs ExprIndex
}

// Represents the data for an expression, allowing for different types of expressions to be stored in_ a single union.
pub union ExprData {
	value        ValueExpr
	if_          IfExpr
	unary        UnaryExpr
	binary       BinaryExpr
	function     FunctionCallExpr
	identifier   IdentifierExpr
	parentheses  ParenthesesExpr
	brackets     BracketsExpr
	curly_braces CurlyBracesExpr
	let          LetExpr
	letrec       LetRecExpr
	letlambda    LetLambdaExpr
	letreclambda LetRecLambdaExpr
	type_ 			 TypeExpr
	match_ 			 MatchExpr
	wildcard     WildCardExpr
	pair         PairExpr
	arrow        ArrowExpr
	typeable     TypeableExpr
}

pub type Expr = ValueExpr
	| IfExpr
	| UnaryExpr
	| BinaryExpr
	| FunctionCallExpr
	| IdentifierExpr
	| ParenthesesExpr
	| BracketsExpr
	| CurlyBracesExpr
	| LetExpr
	| LetRecExpr
	| LetLambdaExpr
	| LetRecLambdaExpr
	| TypeExpr
	| MatchExpr
	| WildCardExpr
	| PairExpr
	| ArrowExpr
	| TypeableExpr

pub enum ExprType {
	value
	if_
	unary
	binary
	function
	identifier
	parentheses
	brackets
	curly_braces
	let
	letrec
	letlambda
	letreclambda
	type_
	match_
	wildcard
	pair
	arrow
	typeable
}

pub struct ExprBatch {
pub mut:
	exprs []ExprData
	types []ExprType
}

@[inline]
pub fn (mut eb ExprBatch) add(expr Expr) int {
	match expr {
		ValueExpr {
			eb.types << .value
			eb.exprs << ExprData{
				value: expr
			}
		}
		IfExpr {
			eb.types << .if_
			eb.exprs << ExprData{
				if_: expr
			}
		}
		UnaryExpr {
			eb.types << .unary
			eb.exprs << ExprData{
				unary: expr
			}
		}
		BinaryExpr {
			eb.types << .binary
			eb.exprs << ExprData{
				binary: expr
			}
		}
		FunctionCallExpr {
			eb.types << .function
			eb.exprs << ExprData{
				function: expr
			}
		}
		IdentifierExpr {
			eb.types << .identifier
			eb.exprs << ExprData{
				identifier: expr
			}
		}
		ParenthesesExpr {
			eb.types << .parentheses
			eb.exprs << ExprData{
				parentheses: expr
			}
		}
		BracketsExpr {
			eb.types << .brackets
			eb.exprs << ExprData{
				brackets: expr
			}
		}
		CurlyBracesExpr {
			eb.types << .curly_braces
			eb.exprs << ExprData{
				curly_braces: expr
			}
		}
		LetExpr {
			eb.types << .let
			eb.exprs << ExprData{
				let: expr
			}
		}
		LetRecExpr {
			eb.types << .letrec
			eb.exprs << ExprData{
				letrec: expr
			}
		}
		LetLambdaExpr {
			eb.types << .letlambda
			eb.exprs << ExprData{
				letlambda: expr
			}
		}
		LetRecLambdaExpr {
			eb.types << .letreclambda
			eb.exprs << ExprData{
				letreclambda: expr
			}
		}
		TypeExpr {
			eb.types << .type_
			eb.exprs << ExprData{
				type_: expr
			}
		}
		MatchExpr {
			eb.types << .match_
			eb.exprs << ExprData{
				match_: expr
			}
		}
		WildCardExpr {
			eb.types << .wildcard
			eb.exprs << ExprData{
				wildcard: expr
			}
		}
		PairExpr {
			eb.types << .pair
			eb.exprs << ExprData{
				pair: expr
			}
		}
		ArrowExpr {
			eb.types << .arrow
			eb.exprs << ExprData{
				arrow: expr
			}
		}
		TypeableExpr {
			eb.types << .typeable
			eb.exprs << ExprData{
				typeable: expr
			}
		}
	}

	return eb.types.len - 1
}

pub fn (mut eb ExprBatch) clear() {
	eb.exprs.clear()
	eb.types.clear()
}

@[inline; unsafe]
pub fn (eb ExprBatch) get(frame ExprIndex) Expr {
	$if debug {
		if frame >= eb.exprs.len {
			panic('Invalid ExprIndex')
		}
	}
	return match eb.types[frame] {
		.value { Expr(eb.exprs[frame].value) }
		.if_ { Expr(eb.exprs[frame].if_) }
		.unary { Expr(eb.exprs[frame].unary) }
		.binary { Expr(eb.exprs[frame].binary) }
		.function { Expr(eb.exprs[frame].function) }
		.identifier { Expr(eb.exprs[frame].identifier) }
		.parentheses { Expr(eb.exprs[frame].parentheses) }
		.brackets { Expr(eb.exprs[frame].brackets) }
		.curly_braces { Expr(eb.exprs[frame].curly_braces) }
		.let { Expr(eb.exprs[frame].let) }
		.letrec { Expr(eb.exprs[frame].letrec) }
		.letlambda { Expr(eb.exprs[frame].letlambda) }
		.letreclambda { Expr(eb.exprs[frame].letreclambda) }
		.type_ { Expr(eb.exprs[frame].type_) }
		.match_ { Expr(eb.exprs[frame].match_) }
		.wildcard { Expr(eb.exprs[frame].wildcard) }
		.pair { Expr(eb.exprs[frame].pair) }
		.arrow { Expr(eb.exprs[frame].arrow) }
		.typeable { Expr(eb.exprs[frame].typeable) }
	}
}

@[inline]
pub fn (eb ExprBatch) safe_get(frame ExprIndex) !Expr {
	$if debug {
		if frame < 0 || frame >= eb.exprs.len {
			return none
		}
	}

	if _ := eb.types[frame] {
		return unsafe{eb.get(frame)}
	}

	return error('No expression at index ${frame} in ${@METHOD}')
}

@[inline]
pub fn (eb ExprBatch) last() ?Expr {
	last_index := eb.exprs.len - 1
	return eb.safe_get(last_index) or { return none }
}

pub fn (eb ExprBatch) iter() Iterator {
	return Iterator{
		exprs: eb
		index: 0
	}
}

pub struct Iterator {
	exprs ExprBatch
pub mut:
	index int
}

pub fn (mut it Iterator) next() ?Expr {
	if it.index >= it.exprs.exprs.len {
		return none
	}
	e := unsafe {it.exprs.get(it.index)}
	it.index++
	return e
}

@[unsafe]
pub fn (expr Expr) as_string(env Environment, exprs ExprBatch) string {
	return match expr {
		ValueExpr {
			'ValueExpr(value=${exprs.get(expr.value).as_string(env, exprs)})'
		}
		IfExpr {
			'IfExpr(cond=${exprs.get(expr.cond).as_string(env, exprs)}, then=${exprs.get(expr.then).as_string(env, exprs)}, else=${exprs.get(expr.else).as_string(env, exprs)})'
		}
		UnaryExpr {
			'UnaryExpr(prefix=${expr.prefix}, conseq=${exprs.get(expr.conseq).as_string(env, exprs)})'
		}
		BinaryExpr {
			'BinaryExpr(lhs=${exprs.get(expr.lhs).as_string(env, exprs)}, infix_op=${expr.infix_op}, rhs=${exprs.get(expr.rhs).as_string(env, exprs)})'
		}
		FunctionCallExpr {
			'FunctionCallExpr(name=${expr.name}, fun=${exprs.get(expr.fun).as_string(env, exprs)}, value=${exprs.get(expr.value).as_string(env, exprs)})'
		}
		IdentifierExpr {
			'IdentifierExpr(name=${expr.name}, scope=${expr.scope})'
		}
		ParenthesesExpr {
			'ParenthesesExpr(expr=${exprs.get(expr.expr).as_string(env, exprs)})'
		}
		BracketsExpr {
			'BracketsExpr(expr=${exprs.get(expr.expr).as_string(env, exprs)})'
		}
		CurlyBracesExpr {
			'CurlyBracesExpr(expr=${exprs.get(expr.expr).as_string(env, exprs)})'
		}
		LetExpr, LetRecExpr, LetLambdaExpr, LetRecLambdaExpr {
			'${typeof(expr).name}(name=${expr.name}, in=${exprs.get(expr.in_).as_string(env, exprs)}, scope=${expr.scope})'
		}
		TypeExpr {
			'TypeExpr(name=${expr.name}, generics=${expr.generics}, expr=${exprs.get(expr.expr).as_string(env, exprs)})'
		}
		MatchExpr {
			mut cases_str := []string{}
			for case in expr.cases {
				cases_str << exprs.get(case).as_string(env, exprs)
			}
			'MatchExpr(target=${exprs.get(expr.target).as_string(env, exprs)}, cases=[${cases_str.join(', ')}])'
		}
		WildCardExpr {
			'wildcard'
		}
		PairExpr {
			'(${exprs.get(expr.fst)}, ${exprs.get(expr.snd)})'
		}
		ArrowExpr {
			'ArrowExpr(lhs=${exprs.get(expr.lhs).as_string(env, exprs)}, rhs=${exprs.get(expr.rhs).as_string(env, exprs)})'
		}
		TypeableExpr {
			'Typeable(lhs=${exprs.get(expr.lhs).as_string(env, exprs)}, rhs=${exprs.get(expr.rhs).as_string(env, exprs)})'
		}
	}
}
