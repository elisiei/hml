module data

import parser as _

pub type EnvironmentIndex = int

pub struct Environment {
pub mut:
	scopes ScopeBatch
	values ValueBatch
	vars   []Var
}

pub fn (mut env Environment) define(name string, thunk Thunk) {
	var_data := ValueData{
		thunk: thunk
	}

	env.vars << Var{name, .thunk, var_data, env.scopes.scope}

	mut scope := env.scopes.current()
	scope.thunks[name] = env.vars.len - 1
}

pub fn (mut env Environment) define_eagerly(name string, value Value) {
	assert value !is Thunk, 'Use define() to define a thunk'
	var_data := value.into_data()

	env.vars << Var{name, value.typeof(), var_data, env.scopes.scope}

	mut scope := env.scopes.current()
	scope.vars[name] = env.vars.len - 1
}

pub fn (mut env Environment) delete(name string) bool {
	mut scope := env.scopes.current()
	if _ := scope.vars[name] {
		scope.vars.delete(name)
		return true
	}
	if _ := scope.thunks[name] {
		scope.thunks.delete(name)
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

		if index := scope.vars[name] {
			return index, env.vars[index] or { continue }
		}

		if index := scope.thunks[name] {
			return index, env.vars[index] or { continue }
		}

		if scope.parent == -1 {
			break
		}

		env.scopes.set(scope.parent)
	}

	return error('undefined variable "${name}"')
}

pub fn (mut env Environment) set(name string, value Value) {
	index, _ := env.get(name) or { panic("undefined thunk '${name}'") }
	env.vars[index] = Var{name, value.typeof(), value.into_data(), env.scopes.scope}
}
