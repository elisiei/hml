module interpreter

import constants as _
import intern { InternPool }
import token as _ { Token }
import scanner as _
import ast as _ { Scope, ScopeIndex, VuaBool, VuaFunction, VuaNil, VuaNumber, VuaString, VuaTable, VuaValue }

/// index for bools, ints, decimals, strings, etc
pub type EnvironmentIndex = int

@[heap]
pub struct Environment {
pub mut:
	str_pool  &InternPool = &InternPool{}
	bools     []VuaBool
	numbers   []VuaNumber
	strings   []VuaString
	tables    []VuaTable
	functions []VuaFunction
	bindings  []Binding
	vars      []Var
	types     []Type
	scopes    []Scope
	scope     ScopeIndex
}

@[inline]
pub fn (mut env Environment) current_scope() &Scope {
	return &env.scopes[env.scope]
}

pub fn (mut env Environment) set_scope(scope ScopeIndex) int {
	if scope < 0 {
		panic('Invalid scope index: ${scope}')
	}
	previous_scope := env.scope
	env.scope = scope
	return previous_scope
}

pub fn (mut env Environment) push_scope() {
	env.scopes << Scope{env.scopes.len - 1, {}, {}, {}}
	env.scope = env.scopes.len - 1
}

pub fn (mut env Environment) pop_scope() ScopeIndex {
	if env.scope == 0 {
		panic('Cannot pop the global scope')
	}
	env.scopes.delete(env.scope)
	env.scope = env.scopes.len - 1
	return env.scope
}

pub fn (mut env Environment) var_def_binding(name string, body []Token) {
	env.bindings << Binding{env.str_pool.intern(name), body, env.scope}
	mut scope := env.current_scope()
	scope.binding_table[name] = env.bindings.len - 1
}

pub fn (mut env Environment) var_delete(name string) {
	mut scope := env.current_scope()

	if _ := scope.var_table[name] {
		scope.var_table.delete(name)
		return
	}
	if _ := scope.binding_table[name] {
		scope.binding_table.delete(name)
		return
	}
}

pub type Definition = Binding | Var

pub fn (mut env Environment) var_get(name string) ?Definition {
	previous_scope := env.scope

	defer {
		env.set_scope(previous_scope)
	}

	for {
		mut scope := env.current_scope()

		if index := scope.var_table[name] {
			return Definition(env.vars[index])
		}
		if index := scope.binding_table[name] {
			return Definition(env.bindings[index])
		}
		if scope.parent == -1 {
			break
		}
		env.set_scope(scope.parent)
	}
	return none
}

pub fn (mut env Environment) var_set(name string, value VuaValue) {
	match value {
		VuaNil {
			env.vars << Var{env.str_pool.intern(name), 'nil', 0, env.scope}
		}
		VuaBool {
			env.bools << value
			index := env.bools.len - 1
			env.vars << Var{env.str_pool.intern(name), 'bool', index, env.scope}
		}
		VuaNumber {
			env.numbers << value
			index := env.numbers.len - 1
			env.vars << Var{env.str_pool.intern(name), 'number', index, env.scope}
		}
		VuaString {
			env.strings << value
			index := env.strings.len - 1
			env.vars << Var{env.str_pool.intern(name), 'string', index, env.scope}
		}
		VuaFunction {
			env.functions << value
			index := env.functions.len - 1
			env.vars << Var{env.str_pool.intern(name), 'function', index, env.scope}
		}
		VuaTable {
			env.tables << value
			index := env.tables.len - 1
			env.vars << Var{env.str_pool.intern(name), 'table', index, env.scope}
		}
	}
	mut scope := env.current_scope()
	scope.var_table[name] = env.vars.len - 1
}

pub struct Var {
pub:
	name  string
	type  string
	value EnvironmentIndex
pub mut:
	scope ScopeIndex
}

pub struct Binding {
	name string
	body []Token
pub mut:
	scope ScopeIndex
}

pub struct TypeAlias {
	name  string
	alias string
}

pub fn (t TypeAlias) str() string {
	return t.name
}

pub struct StructDefinition {
	name   string
	fields map[string]EnvironmentIndex
}

pub struct UnionDefinition {
	name   string
	fields map[string]EnvironmentIndex
}

pub type Type = TypeAlias | StructDefinition | UnionDefinition
