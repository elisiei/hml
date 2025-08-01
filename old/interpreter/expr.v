module interpreter

import token as _ { Operator }

pub type ExprIndex = int

// a
pub struct ValueExpr {
	value EnvironmentIndex
}

// a + a
pub struct BinaryExpr {
	lhs_expr ExprIndex
	rhs_expr ExprIndex
	infix_op Operator
}

// -a
pub struct UnaryExpr {
	prefix_op Operator
	conseq    ExprIndex
}

// f a
pub struct FunctionCallExpr {
	fun  EnvironmentIndex
	expr ExprIndex
}

// (a)
pub struct ParenthesesExpr {
	expr ExprIndex
}

// [a]
pub struct BracketsExpr {
	expr ExprIndex
}

// {a}
pub struct CurlyBracesExpr {
	expr ExprIndex
}

pub union ExprData {
	value        ValueExpr
	unary        UnaryExpr
	binary       BinaryExpr
	function     FunctionCallExpr
	parentheses  ParenthesesExpr
	brackets     BracketsExpr
	curly_braces CurlyBracesExpr
}

pub type Expr = ValueExpr
	| UnaryExpr
	| BinaryExpr
	| FunctionCallExpr
	| ParenthesesExpr
	| BracketsExpr
	| CurlyBracesExpr

pub enum ExprType {
	value
	unary
	binary
	function
	parentheses
	brackets
	curly_braces
}

pub struct ExprBatch {
pub mut:
	exprs []ExprData
	types []ExprType
}

@[inline]
pub fn (mut eb ExprBatch) add(type ExprType, expr ExprData) {
	eb.exprs << expr
	eb.types << type
}

@[inline]
pub fn (mut eb ExprBatch) get(frame ExprIndex) Expr {
	$if debug {
		if frame >= eb.exprs.len {
			panic('Invalid ExprIndex')
		}
	}
	return unsafe {
		match eb.types[frame] {
			.value { Expr(eb.exprs[frame].value) }
			.unary { Expr(eb.exprs[frame].unary) }
			.binary { Expr(eb.exprs[frame].binary) }
			.function { Expr(eb.exprs[frame].function) }
			.parentheses { Expr(eb.exprs[frame].parentheses) }
			.brackets { Expr(eb.exprs[frame].brackets) }
			.curly_braces { Expr(eb.exprs[frame].curly_braces) }
		}
	}
}

@[inline]
pub fn ExprBatch.new(initial_capacity int) ExprBatch {
	return ExprBatch{
		exprs: []ExprData{cap: initial_capacity}
		types: []ExprType{cap: initial_capacity}
	}
}
