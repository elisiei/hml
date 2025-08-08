module data

import parser as _

pub struct Var {
pub:
	name       string
	value_type ValueType
	value_data ValueData
pub mut:
	scope ScopeIndex
}

@[inline; unsafe]
pub fn (mut v Var) extract_value() Value {
	return v.value_data.into_value(v.value_type)
}

pub fn Var.new(name string, value Value, scope ScopeIndex) Var {
	return Var{
		name:       name
		value_type: value.typeof()
		value_data: value.into_data()
		scope:      scope
	}
}
