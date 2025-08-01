module ast

import token as _ { Token }

pub struct VuaNil {}

pub struct VuaBool {
pub:
	value bool
}

pub struct VuaNumber {
pub:
	value string // this makes sense for arbitrary length
}

pub struct VuaString {
pub:
	value string // string interning
}

pub struct VuaTable {
pub mut:
	index   map[string]int
	entries []VuaTableEntry
}

pub struct VuaTableEntry {
pub:
	lhs string
	rhs VuaValue
}

pub struct VuaFunction {
pub:
	name  string
	args  []string
	body  []Token // slice of tokens representing the function body
	scope ScopeIndex
}

pub type VuaValue = VuaNil | VuaBool | VuaNumber | VuaString | VuaTable | VuaFunction

pub fn (v VuaValue) as_number() int {
	match v {
		VuaNumber, VuaString {
			return v.value.int()
		}
		else {
			panic('Cannot convert ${v} to number')
		}
	}
}

pub fn (v VuaValue) as_float() f32 {
	match v {
		VuaNumber, VuaString {
			return v.value.f32()
		}
		else {
			panic('Cannot convert ${v} to float')
		}
	}
}

pub fn (v VuaValue) as_double() f64 {
	match v {
		VuaNumber, VuaString {
			return v.value.f64()
		}
		else {
			panic('Cannot convert ${v} to double')
		}
	}
}

pub fn (v VuaValue) as_byte() u8 {
	match v {
		VuaNumber, VuaString {
			return v.value.u8()
		}
		else {
			panic('Cannot convert ${v} to byte')
		}
	}
}

pub fn (v VuaValue) as_bool() bool {
	match v {
		VuaBool {
			return v.value
		}
		VuaNil {
			return false
		}
		else {
			panic('Cannot convert ${v} to bool')
		}
	}
}

pub fn (v VuaValue) as_string() string {
	match v {
		VuaString {
			return v.value
		}
		VuaNumber {
			return v.value
		}
		VuaBool {
			return if v.value { 'true' } else { 'false' }
		}
		VuaNil {
			return 'nil'
		}
		VuaFunction {
			return 'function'
		}
		VuaTable {
			mut str := []u8{}
			str << `{`
			for entry in v.entries {
				for c in entry.lhs {
					str << c
				}
				str << `:`
				for c in entry.rhs.as_string() {
					str << c
				}
			}
			str << `}`
			return str.bytestr()
		}
	}
}

pub fn (v VuaValue) typeof() string {
	match v {
		VuaString {
			return 'string'
		}
		VuaNumber {
			return 'number'
		}
		VuaBool {
			return 'bool'
		}
		VuaNil {
			return 'nil'
		}
		VuaFunction {
			return 'function'
		}
		VuaTable {
			return 'table'
		}
	}
}
