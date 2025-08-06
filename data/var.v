module data

import parser as _

pub struct Var {
pub:
	name       string
	value_type Type
	value_data Data
pub mut:
	scope ScopeIndex
}

@[inline; unsafe]
pub fn (mut v Var) extract_value() Value {
	return v.value_data.into_value(v.value_type)
}
