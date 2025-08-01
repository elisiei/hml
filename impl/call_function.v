
module impl

import data as _ { Function, Nil, Value }

pub fn call_function(mut tw TreeWalker, fun Function, args []Value) ! {
	before := tw.env.scopes.scope
	tw.env.scopes.set(fun.scope)
	defer { tw.env.scopes.set(before) }

	mut tw_ := TreeWalker{
		input: tw.input
		stack: fun.body
		env:   tw.env
	}
	for i, arg in fun.args {
		if some := args[i] {
			tw.env.set(arg, some)
		}
	}

	tk := tw_.next() or { return error('eof') }
	tw_.expr(tk)!
	if tw_.acc() !is Nil {
		tw.update(tw_.acc())

		for _, arg in fun.args {
			tw.env.delete(arg)
		}
	} else {
		return error('expr is nil')
	}
}
