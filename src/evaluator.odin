package clodin

Eval_Error :: enum {
	None = 0,
	Unresolved_Sym,
	Non_Function,
	Non_Symbol,
	Execution_Error,
}

Env :: struct {
	table: map[Symbol]Value,
}

eval :: proc(_val: Value, env: ^Env) -> (Value, Eval_Error) {
	#partial switch val in _val {
	case Literal:
		return val, .None
	case Symbol:
		sym, ok := env.table[val]
		if ok {
			return sym, .None
		}
		return nil, .Unresolved_Sym
	case List:
		return eval_list(val, env)
	}
	return _val, .None
}

eval_list :: proc(val: List, env: ^Env) -> (Value, Eval_Error) {
	if len(val) == 0 {
		return val, .None
	}
	head := val[0]
	sym, ok := head.(Symbol)
	if ok && sym.name == "def" { 	// Symbol needs special type union
		return eval_special(sym, val[1:], env)
	}

	fn, _ := eval(head, env)
	args := make([]Value, len(val) - 1)
	defer delete(args)
	for i := 0; i < len(args); i += 1 {
		arg, arg_err := eval(val[i + 1], env)
		if arg_err != .None {
			return nil, arg_err
		}
		args[i] = arg
	}
	return apply(fn, args[:])
}

eval_special :: proc(sym: Symbol, rest: List, env: ^Env) -> (Value, Eval_Error) {
	switch sym.name {
	case "def":
		val, eval_err := eval(rest[1], env)
		if eval_err != nil {
			return nil, eval_err
		}
		if name_sym, ok := rest[0].(Symbol); ok {
			env.table[name_sym] = val
			return name_sym, .None // should return var type
		}
		return nil, .Non_Symbol
	case:
		return nil, .None
	}
}

apply :: proc(_fn: Value, args: []Value) -> (Value, Eval_Error) {
	#partial switch fn in _fn {
	case Native:
		return fn(args)
	case:
		return nil, .Non_Function
	}
}
