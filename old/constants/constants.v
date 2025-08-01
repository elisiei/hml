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

pub const keywords = {
	'assert':   'assert'
	'begin':    'begin'
	'break':    'break'
	'continue': 'continue'
	'class':    'class'
	'do':       'do'
	'else':     'else'
	'elseif':   'elseif'
	'end':      'end'
	'foreach':  'foreach'
	'forever':  'forever'
	'function': 'function'
	'if':       'if'
	'import':   'import'
	'in':       'in'
	'let':      'let'
	'let!':     'let!'
	'let@':     'let@'
	'let$':     'let$'
	'let&':     'let&'
	'nil':      'nil'
	'not':      'not'
	'module':   'module'
	'match':    'match'
	'repeat':   'repeat'
	'return':   'return'
	'then':     'then'
	'true':     'true'
	'open':     'open'
	'pragma':   'false'
	'until':    'until'
	'while':    'while'
}
