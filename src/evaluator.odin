package clodin

Eval_Error :: enum {
	None = 0,
	Execution_Error,
	Invalid_Arguments,
	Non_Function,
	Non_Symbol,
	Non_Vector,
	Uneven_Bindings,
	Unresolved_Sym,
}

Env :: struct {
	table:  map[Symbol]Value,
	parent: ^Env,
}

eval :: proc(_val: Value, env: ^Env) -> (Value, Eval_Error) {
	#partial switch val in _val {
	case Literal:
		return val, .None
	case Symbol:
		found: Value; ok: bool
		for syms := env; syms != nil && ok == false; syms = env.parent {
			found, ok = syms.table[val]
		}
		if ok {
			return found, .None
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
	sym, ok := head.(Symbol).(Special_Form)
	if ok {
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

eval_special :: proc(
	sym: Special_Form,
	rest: List,
	env: ^Env,
) -> (
	Value,
	Eval_Error,
) {
	switch sym {
	case .Def:
		sym, err := bind_sym(rest[0], rest[1], env)
		if err != nil {
			return nil, err
		}
		return sym, nil
	case .Let:
		bindings_val := rest[0]
		bindings, vec_ok := bindings_val.(Vector)
		if !vec_ok {
			return nil, .Non_Vector
		}
		if len(bindings) % 2 != 0 {
			return nil, .Uneven_Bindings
		}
		local_env := Env{make(map[Symbol]Value), env}
		defer delete(local_env.table)
		for i := 0; i < len(bindings); i += 2 {
			_, err := bind_sym(bindings[i], bindings[i + 1], &local_env)
			if err != nil {
				return nil, err
			}
		}
		body := rest[1:]
		form: Value
		err: Eval_Error
		for i := 0; i < len(body); i += 1 {
			form, err = eval(body[i], &local_env)
			if err != nil {
				return nil, err
			}
		}
		return form, .None
	case .If:
		if len(rest) < 2 || len(rest) > 3 {
			return nil, .Invalid_Arguments
		}
		if !is_falsy(rest[0]) {
			return eval(rest[1], env)
		}
		if len(rest) == 3 {
			return eval(rest[2], env)
		}
		return nil, .None
	case:
		return nil, .None
	}
}

is_falsy :: proc(val: Value) -> bool {
	if val == nil {
		return true
	}
	bool_val, ok := val.(Literal).(bool)
	if ok && !bool_val {
		return true
	}
	return false
}

bind_sym :: proc(name: Value, val: Value, env: ^Env) -> (Value, Eval_Error) {
	name_sym, is_symbol := name.(Symbol)
	if !is_symbol {
		return nil, .Non_Symbol
	}
	evaluated, eval_err := eval(val, env)
	if eval_err != nil {
		return nil, eval_err
	}
	env.table[name_sym] = evaluated
	return name_sym, .None // should return var type
}

apply :: proc(_fn: Value, args: []Value) -> (Value, Eval_Error) {
	#partial switch fn in _fn {
	case Native:
		return fn(args)
	case:
		return nil, .Non_Function
	}
}
