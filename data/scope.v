
module data

pub type ScopeIndex = int

pub struct Scope {
pub:
	parent ScopeIndex = -1
pub mut:
	type_table    map[string]int
	var_table     map[string]int
	binding_table map[string]int
}

pub struct ScopeBatch {
pub mut:
	scopes []Scope
	scope  ScopeIndex
}

@[inline]
pub fn (mut scps ScopeBatch) current() &Scope {
	return &scps.scopes[scps.scope]
}

pub fn (mut scps ScopeBatch) set(scope ScopeIndex) ScopeIndex {
	if scope < 0 {
		panic('Invalid scope index: ${scope}')
	}
	previous_scope := scps.scope
	scps.scope = scope
	return previous_scope
}

pub fn (mut scps ScopeBatch) push() {
	scps.scopes << Scope{scps.scopes.len - 1, {}, {}, {}}
	scps.scope = scps.scopes.len - 1
}

pub fn (mut scps ScopeBatch) pop() ScopeIndex {
	if scps.scope == 0 {
		panic('Cannot pop the global scope')
	}
	scps.scopes.delete(scps.scope)
	scps.scope = scps.scopes.len - 1
	return scps.scope
}
