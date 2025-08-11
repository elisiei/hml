module constants

pub enum Primitives as u8 {
	nil
	bool
	number
	decimal
	string
	table
	function
}

pub const primitives = [
	'nil',
	'bool',
	'number',
	'decimal',
	'string',
	'table',
	'function',
]
