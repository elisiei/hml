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

pub enum Precedence {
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

// Example precedence (from high to low):
// 1. () [] . ->   # Grouping, member access
// the others are self explanatory
pub const operators = {
	// Arithmetic
	'+':   Operator{Token{0, .plus}, .left, .binary, .additive}
	'-':   Operator{Token{0, .minus}, .left, .unary_binary, .additive}
	'*':   Operator{Token{0, .astherisk}, .left, .binary, .multiplicative}
	'/':   Operator{Token{0, .slash}, .left, .binary, .multiplicative}
	'%':   Operator{Token{0, .percentage}, .left, .binary, .multiplicative}
	'^':   Operator{Token{0, .caret}, .left, .binary, .multiplicative}
	// Floating point arithmetic
	'+.':  Operator{Token{0, .plusdot}, .left, .binary, .additive}
	'-.':  Operator{Token{0, .minusdot}, .left, .binary, .additive}
	'*.':  Operator{Token{0, .astheriskdot}, .left, .binary, .multiplicative}
	'/.':  Operator{Token{0, .slashdot}, .left, .binary, .multiplicative}
	'%.':  Operator{Token{0, .percentagedot}, .left, .binary, .multiplicative}
	// Comparison
	'==':  Operator{Token{0, .equalequal}, .none, .binary, .equality}
	'~=':  Operator{Token{0, .tildeequal}, .none, .binary, .equality}
	'<':   Operator{Token{0, .greaterthan}, .none, .binary, .relational}
	'>':   Operator{Token{0, .lessthan}, .none, .binary, .relational}
	'<=':  Operator{Token{0, .lessthanequal}, .none, .binary, .relational}
	'>=':  Operator{Token{0, .greaterthanequal}, .none, .binary, .relational}
	// Logical
	'and': Operator{Token{0, .and}, .left, .binary, .logical_and}
	'or':  Operator{Token{0, .or}, .left, .binary, .logical_or}
	// Concatenation
	'..':  Operator{Token{0, .dotdot}, .left, .binary, .additive}
	// Comma
	',':   Operator{Token{0, .comma}, .left, .binary, .comma}
	// Member access
	'.':   Operator{Token{0, .dot}, .left, .binary, .member_access}
	// Pipe operator
	'->':  Operator{Token{0, .arrow}, .left, .binary, .member_access}
	// Assignment
	'=':   Operator{Token{0, .equal}, .right, .binary, .assignment}
}
