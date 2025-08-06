module impl

import data

pub fn (mut i Interpreter) thunk_force(mut var data.Var) !data.Value {
	thunk := unsafe { var.extract_value() }

	before := i.env.scopes.scope

	if thunk is data.Thunk {
		i.env.scopes.set(thunk.scope)
		value := unsafe { i.interpret_one(i.exprs.safe_get(thunk.expr)!)! }

		// get a memoized thunk
		i.env.scopes.set(before)
		i.env.scopes.set(var.scope)
		i.env.set(var.name, value)
		i.env.scopes.set(before)

		return value
	}

	return unsafe { var.extract_value() }
}
