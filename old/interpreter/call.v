module interpreter

import ast as _ { VuaFunction, VuaNil, VuaValue }

pub fn call(mut tw TreeWalker, fun VuaFunction, args []VuaValue) ! {
	before := tw.env.scope
	tw.env.set_scope(fun.scope)
	defer { tw.env.set_scope(before) }

	mut tw_ := TreeWalker{
		input: tw.input
		stack: fun.body
		env:   tw.env
	}
	for i, arg in fun.args {
		if some := args[i] {
			tw.env.var_set(arg, some)
		}
	}

	tk := tw_.next() or { return error('eof') }
	tw_.expr(tk)!
	if tw_.acc() !is VuaNil {
		tw.update(tw_.acc())

		for _, arg in fun.args {
			tw.env.var_delete(arg)
		}
	} else {
		return error('expr is nil')
	}
}
