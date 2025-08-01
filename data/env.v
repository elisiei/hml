module data

import parser as _ { Token }

pub type EnvironmentIndex = int

pub struct Environment {
pub mut:
	scopes ScopeBatch
	values ValueBatch
	vars   VarBatch
}

pub fn (mut env Environment) define(name string, body []Token) {
	index := env.vars.add(Lazy{name, body, env.scopes.scope})
	mut scope := env.scopes.current()
	scope.binding_table[name] = index
}

pub fn (mut env Environment) delete(name string) bool {
	mut scope := env.scopes.current()
	if _ := scope.var_table[name] {
		scope.var_table.delete(name)
		return true
	}
	if _ := scope.binding_table[name] {
		scope.binding_table.delete(name)
		return true
	}
	return false
}

pub fn (mut env Environment) get(name string) !(int, Var) {
	previous_scope := env.scopes.scope

	defer {
		env.scopes.set(previous_scope)
	}

	for {
		mut scope := env.scopes.current()

		if index := scope.var_table[name] {
			return index, env.vars.get(index) or { continue }
		}
		if index := scope.binding_table[name] {
			return index, env.vars.get(index) or { continue }
		}
		if scope.parent == -1 {
			break
		}
		env.scopes.set(scope.parent)
	}

	return error('undefined variable "${name}"')
}

pub fn (mut env Environment) set(name string, value Value) {
	index, _ := env.get(name) or { panic('undefined variable "${name}"') }
	eager := match value {
		Nil {
			Eager{name, .nil, Data{
				nil: value
			}, env.scopes.scope}
		}
		Bool {
			Eager{name, .bool, Data{
				bool: value
			}, env.scopes.scope}
		}
		Number {
			Eager{name, .number, Data{
				number: value
			}, env.scopes.scope}
		}
		String {
			Eager{name, .string, Data{
				string: value
			}, env.scopes.scope}
		}
		Function {
			Eager{name, .function, Data{
				function: value
			}, env.scopes.scope}
		}
		Table {
			Eager{name, .table, Data{
				table: value
			}, env.scopes.scope}
		}
	}
	env.vars.data[index] = VarData{
		eager: eager
	}
	env.vars.types[index] = .eager
}
