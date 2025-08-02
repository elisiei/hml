module data

import parser as _ { Token }

pub struct Eager {
pub:
	name       string
	value_type Type
	value_data Data
pub mut:
	scope ScopeIndex
}

pub struct Lazy {
pub:
	name string
	body []Token
pub mut:
	scope ScopeIndex
}

pub enum VarType {
	lazy
	eager
}

pub union VarData {
	lazy  Lazy
	eager Eager
}

pub struct VarBatch {
pub mut:
	data  []VarData
	types []VarType
}

pub type Var = Lazy | Eager

@[inline]
pub fn (mut vb VarBatch) add(var Var) int {
	match var {
		Eager {
			vb.data << VarData{
				eager: var
			}
			vb.types << .eager
			return vb.data.len - 1
		}
		Lazy {
			vb.data << VarData{
				lazy: var
			}
			vb.types << .lazy
			return vb.data.len - 1
		}
	}
}

@[inline]
pub fn (mut vb VarBatch) get(index int) ?Var {
	type := vb.types[index] or { return none }
	match type {
		.eager {
			v := vb.data[index] or { return none }
			return unsafe { Var(v.eager) }
		}
		.lazy {
			v := vb.data[index] or { return none }
			return unsafe { Var(v.lazy) }
		}
	}
}

pub fn (mut vb VarBatch) find(name string) ?Var {
	for i, type in vb.types {
		match type {
			.eager {
				if data := vb.data[i] {
					return unsafe { data.eager }
				}
			}
			.lazy {
				if data := vb.data[i] {
					return unsafe { data.lazy }
				}
			}
		}
	}
	return none
}
