module ast

/// xd
pub type ScopeIndex = int

pub struct Scope {
pub:
	parent ScopeIndex = -1
pub mut:
	type_table    map[string]int
	var_table     map[string]int
	binding_table map[string]int
}
