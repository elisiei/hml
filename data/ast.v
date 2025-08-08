module data

import parser as _ { TokenType }

pub type ExprIndex = int

// a
pub struct ValueExpr {
pub:
	value EnvironmentIndex
}

// if a then b else c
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

// fun a -> b
pub struct LambdaExpr {
pub:
	param string
	body  ExprIndex
}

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

pub struct LetExpr {
pub:
	name  string
	in  ExprIndex
	scope ScopeIndex
}

pub struct LetRecExpr {
pub:
	name string
	in ExprIndex
	scope ScopeIndex
}

pub union ExprData {
	value        ValueExpr
	if           IfExpr
	unary        UnaryExpr
	binary       BinaryExpr
	function     FunctionCallExpr
	lambda       LambdaExpr
	identifier   IdentifierExpr
	parentheses  ParenthesesExpr
	brackets     BracketsExpr
	curly_braces CurlyBracesExpr
	let          LetExpr
	letrec       LetRecExpr
}

pub type Expr = ValueExpr
	| IfExpr
	| UnaryExpr
	| BinaryExpr
	| FunctionCallExpr
	| LambdaExpr
	| IdentifierExpr
	| ParenthesesExpr
	| BracketsExpr
	| CurlyBracesExpr
	| LetExpr
	| LetRecExpr

pub enum Side {
	left
	right
}

pub enum ExprType {
	value
	if
	unary
	binary
	function
	lambda
	identifier
	parentheses
	brackets
	curly_braces
	let
	letrec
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
			eb.types << .if
			eb.exprs << ExprData{
				if: expr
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
		LambdaExpr {
			eb.types << .lambda
			eb.exprs << ExprData{
				lambda: expr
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
		.if { Expr(eb.exprs[frame].if) }
		.unary { Expr(eb.exprs[frame].unary) }
		.binary { Expr(eb.exprs[frame].binary) }
		.function { Expr(eb.exprs[frame].function) }
		.lambda { Expr(eb.exprs[frame].lambda) }
		.identifier { Expr(eb.exprs[frame].identifier) }
		.parentheses { Expr(eb.exprs[frame].parentheses) }
		.brackets { Expr(eb.exprs[frame].brackets) }
		.curly_braces { Expr(eb.exprs[frame].curly_braces) }
		.let { Expr(eb.exprs[frame].let) }
		.letrec { Expr(eb.exprs[frame].letrec) }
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

pub fn (eb ExprBatch) iter() Iterator {
	return Iterator{
		batch: eb
		index: 0
	}
}

pub struct Iterator {
	batch ExprBatch
pub mut:
	index int
}

pub fn (mut it Iterator) next() ?Expr {
	if it.index >= it.batch.exprs.len {
		return none
	}
	e := unsafe {it.batch.get(it.index)}
	it.index++
	return e
}

@[inline]
pub fn ExprBatch.new(initial_capacity int) ExprBatch {
	return ExprBatch{
		exprs: []ExprData{cap: initial_capacity}
		types: []ExprType{cap: initial_capacity}
	}
}
