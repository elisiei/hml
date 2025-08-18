module data

import parser as _

pub type ValueIndex = int

@[packed]
pub struct Nil {}

@[packed]
pub struct Bool {
pub:
	value bool
}

@[packed]
pub struct Number {
pub:
	value string // this makes sense for arbitrary length
}

@[packed]
pub struct String {
pub:
	value string // string interning
}

@[packed]
pub struct Pair {
pub mut:
	fst Value
	snd Value
}

@[packed]
pub struct Function {
pub:
	param string
	body  ExprIndex
	scope ScopeIndex
}

@[packed]
pub struct Thunk {
pub:
	expr  ExprIndex
	scope ScopeIndex
}

pub type Value = Nil | Bool | Number | String | Pair | Function | Thunk

pub fn (l Nil) == (r Nil) bool {
	return true
}

pub fn (l Bool) == (r Bool) bool {
	return l.value == r.value
}

pub fn (l Number) == (r Number) bool {
	return l.value == r.value
}

pub fn (l String) == (r String) bool {
	return l.value == r.value
}

pub fn (l Pair) == (r Pair) bool {
	return l.fst == r.fst && l.snd == r.snd
}

pub fn (v Value) as_number() int {
	match v {
		Number, String {
			return v.value.int()
		}
		else {
			panic('Cannot convert ${v} to number')
		}
	}
}

pub fn (v Value) as_float() f32 {
	match v {
		Number, String {
			return v.value.f32()
		}
		else {
			panic('Cannot convert ${v} to float')
		}
	}
}

pub fn (v Value) as_double() f64 {
	match v {
		Number, String {
			return v.value.f64()
		}
		else {
			panic('Cannot convert ${v} to double')
		}
	}
}

pub fn (v Value) as_byte() u8 {
	match v {
		Number, String {
			return v.value.u8()
		}
		else {
			panic('Cannot convert ${v} to byte')
		}
	}
}

pub fn (v Value) as_bool() bool {
	match v {
		Bool {
			return v.value
		}
		Nil {
			return false
		}
		Number {
			return Value(v).as_number() > 0
		}
		else {
			panic('Cannot convert ${v} to bool')
		}
	}
}

pub fn (v Value) as_string() string {
	match v {
		Thunk {
			panic('Cannot convert thunk to string directly')
		}
		String {
			return v.value
		}
		Number {
			return v.value
		}
		Bool {
			return if v.value { 'true' } else { 'false' }
		}
		Nil {
			return 'nil'
		}
		Function {
			return 'function'
		}
		Pair {
			mut str := []u8{}
			str << `(`

			for c in v.fst.as_string() {
				str << c
			}

			str << `,`

			for c in v.snd.as_string() {
				str << c
			}

			str << `)`
			return str.bytestr()
		}
	}
}

@[inline]
pub fn (v Value) typeof() ValueType {
	match v {
		Thunk {
			panic('Cannot get type of thunk directly')
		}
		String {
			return .string
		}
		Number {
			return .number
		}
		Bool {
			return .bool
		}
		Nil {
			return .nil
		}
		Function {
			return .function
		}
		Pair {
			return .pair
		}
	}
}

pub fn (v Value) into_data() ValueData {
	match v {
		Thunk {
			return ValueData{
				thunk: v
			}
		}
		Nil {
			return ValueData{
				nil: v
			}
		}
		Number {
			return ValueData{
				number: v
			}
		}
		Bool {
			return ValueData{
				bool: v
			}
		}
		String {
			return ValueData{
				string: v
			}
		}
		Function {
			return ValueData{
				function: v
			}
		}
		Pair {
			return ValueData{
				pair: v
			}
		}
	}
}

pub enum ValueType as u8 {
	thunk
	string
	number
	bool
	nil
	function
	pair
}

pub union ValueData {
pub:
	thunk    Thunk
	string   String
	number   Number
	bool     Bool
	nil      Nil
	function Function
	pair     Pair
}

pub struct ValueBatch {
pub mut:
	values []ValueData
	types  []ValueType
}

pub fn (mut vb ValueBatch) clear() {
	vb.values.clear()
	vb.types.clear()
}

@[inline]
pub fn (mut vb ValueBatch) add(v Value) ValueIndex {
	match v {
		Thunk {
			vb.types << .thunk
			vb.values << ValueData{
				thunk: v
			}
		}
		Nil {
			vb.types << .nil
			vb.values << ValueData{
				nil: v
			}
		}
		Number {
			vb.types << .number
			vb.values << ValueData{
				number: v
			}
		}
		Bool {
			vb.types << .bool
			vb.values << ValueData{
				bool: v
			}
		}
		String {
			vb.types << .bool
			vb.values << ValueData{
				string: v
			}
		}
		Function {
			vb.types << .function
			vb.values << ValueData{
				function: v
			}
		}
		Pair {
			vb.types << .pair
			vb.values << ValueData{
				pair: v
			}
		}
	}

	return vb.types.len - 1
}

@[inline; unsafe]
pub fn (vb ValueBatch) get(index ValueIndex) Value {
	return match vb.types[index] {
		.thunk { Value(vb.values[index].thunk) }
		.nil { Value(vb.values[index].nil) }
		.number { Value(vb.values[index].number) }
		.bool { Value(vb.values[index].bool) }
		.string { Value(vb.values[index].string) }
		.function { Value(vb.values[index].function) }
		.pair { Value(vb.values[index].pair) }
	}
}

@[inline]
pub fn (vb ValueBatch) safe_get(index ValueIndex) !Value {
	$if debug {
		if index < 0 || index >= vb.types.len {
			panic('Index out of bounds: ${index} for ValueBatch of size ${vb.types.len}')
		}
	}

	if _ := vb.types[index] {
		return unsafe { vb.get(index) }
	}

	return error('No value at index ${index} in ${@METHOD}')
}

@[inline; unsafe]
pub fn (d ValueData) into_value(t ValueType) Value {
	return match t {
		.thunk { d.thunk }
		.nil { d.nil }
		.number { d.number }
		.bool { d.bool }
		.string { d.string }
		.function { d.function }
		.pair { d.pair }
	}
}
