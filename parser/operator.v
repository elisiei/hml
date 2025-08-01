module parser

pub enum Associativity {
	left
	right
	none
}

pub enum Arity {
	unary
	binary
	unary_binary
}

pub enum Precedence as u8 {
	member_access  = 1
	unary          = 2
	function_call  = 3
	multiplicative = 4
	additive       = 5
	bit_shifting   = 6
	relational     = 7
	equality       = 8
	bitwise_and    = 9
	bitwise_xor    = 10
	bitwise_or     = 11
	logical_and    = 12
	logical_or     = 13
	assignment     = 14
	comma          = 15
}

pub struct Operator {
	Token
pub:
	assoc Associativity // the associativity of the operator, used to determine the order of operations
	arity Arity         // the arity of the operator, used to determine whether '-' is a unary or binary operator
	prec  Precedence    // the precedence of the operator, used to determine the order of operations
}

pub fn (o Operator) length() int {
	return match o.tag {
		.operator { 1 }
		.operator_len2 { 2 }
		.operator_len3 { 3 }
		else { panic('invalid operator tag ${o.tag}') }
	}
}

// Example precedence (from high to low):
// 1. () [] . ->   # Grouping, member access
// the others are self explanatory
pub const operators = {
	// Arithmetic
	'+':   Operator{Token{0, .operator}, .left, .binary, .additive}
	'-':   Operator{Token{0, .operator}, .left, .unary_binary, .additive}
	'*':   Operator{Token{0, .operator}, .left, .binary, .multiplicative}
	'/':   Operator{Token{0, .operator}, .left, .binary, .multiplicative}
	'%':   Operator{Token{0, .operator}, .left, .binary, .multiplicative}
	// Floating point arithmetic
	'+.':  Operator{Token{0, .operator_len2}, .left, .binary, .additive}
	'-.':  Operator{Token{0, .operator_len2}, .left, .binary, .additive}
	'*.':  Operator{Token{0, .operator_len2}, .left, .binary, .multiplicative}
	'/.':  Operator{Token{0, .operator_len2}, .left, .binary, .multiplicative}
	'%.':  Operator{Token{0, .operator_len2}, .left, .binary, .multiplicative}
	// Comparison
	'==':  Operator{Token{0, .operator_len2}, .none, .binary, .equality}
	'~=':  Operator{Token{0, .operator_len2}, .none, .binary, .equality}
	'<':   Operator{Token{0, .operator}, .none, .binary, .relational}
	'>':   Operator{Token{0, .operator}, .none, .binary, .relational}
	'<=':  Operator{Token{0, .operator_len2}, .none, .binary, .relational}
	'>=':  Operator{Token{0, .operator_len2}, .none, .binary, .relational}
	// Logical
	'and': Operator{Token{0, .operator_len3}, .left, .binary, .logical_and}
	'or':  Operator{Token{0, .operator_len2}, .left, .binary, .logical_or}
	// Concatenation
	'..':  Operator{Token{0, .operator_len2}, .left, .binary, .additive}
	// Comma
	',':   Operator{Token{0, .operator}, .left, .binary, .comma}
	// Member access
	'.':   Operator{Token{0, .operator}, .left, .binary, .member_access}
	// Pipe operator
	'->':  Operator{Token{0, .operator_len2}, .left, .binary, .member_access}
	// Assignment
	'=':   Operator{Token{0, .operator}, .right, .binary, .assignment}
}
