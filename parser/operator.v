module parser

pub struct Operator {
	Token
}

// Example precedence (from high to low):
// 1. () [] . ->   # Grouping, member access
// the others are self explanatory
pub const operators = {
	// Arithmetic
	'+':   Operator{Token{0, .plus}}
	'-':   Operator{Token{0, .minus}}
	'*':   Operator{Token{0, .astherisk}}
	'/':   Operator{Token{0, .slash}}
	'%':   Operator{Token{0, .percentage}}
	'^':   Operator{Token{0, .caret}}
	// Floating point arithmetic
	'+.':  Operator{Token{0, .plusdot}}
	'-.':  Operator{Token{0, .minusdot}}
	'*.':  Operator{Token{0, .astheriskdot}}
	'/.':  Operator{Token{0, .slashdot}}
	'%.':  Operator{Token{0, .percentagedot}}
	// Comparison
	'==':  Operator{Token{0, .equalequal}}
	'~=':  Operator{Token{0, .tildeequal}}
	'<':   Operator{Token{0, .lessthan}}
	'>':   Operator{Token{0, .greaterthan}}
	'<=':  Operator{Token{0, .lessthanequal}}
	'>=':  Operator{Token{0, .greaterthanequal}}
	// Logical
	'and': Operator{Token{0, .and}}
	'or':  Operator{Token{0, .or}}
	// Concatenation
	'..':  Operator{Token{0, .dotdot}}
	// Comma
	',':   Operator{Token{0, .comma}}
	// Member access
	'.':   Operator{Token{0, .dot}}
	// Assignment
	'=':   Operator{Token{0, .equal}}
	// pipe operator
	'|>':  Operator{Token{0, .pipegt}}
	// types
	'->':  Operator{Token{0, .arrow}}
	'|':   Operator{Token{0, .pipe}}
	':':   Operator{Token{0, .colon}}
}
