package clodin_spec

import sut "../src/"
import "core:testing"

new_env_map :: proc() -> map[sut.Symbol]sut.Value {
	return make(map[sut.Symbol]sut.Value, context.temp_allocator)
}

@(test)
literal_returns_self :: proc(t: ^testing.T) {
	val := sut.as_val(33)
	result, err := sut.eval(val, &sut.Env{new_env_map()})
	testing.expect_value(t, err, .None)
	testing.expect_value(t, sut.as_number(result), 33)
}

@(test)
symbol_returns_bound :: proc(t: ^testing.T) {
	env_map := new_env_map()
	env_map[sut.Symbol{"x"}] = sut.as_val(10)
	env := sut.Env{env_map}
	val := sut.Value(sut.Symbol{"x"})
	result, _ := sut.eval(val, &env)
	testing.expect_value(t, sut.as_number(result), 10)
}

@(test)
symbol_not_found_returns_error :: proc(t: ^testing.T) {
	env := sut.Env{new_env_map()}
	val := sut.Value(sut.Symbol{"x"})
	_, err := sut.eval(val, &env)
	//testing.expect_value(t, result, nil)
	testing.expect_value(t, err, .Unresolved_Sym)
}

@(test)
non_function_returns_error :: proc(t: ^testing.T) {
	env := sut.Env{new_env_map()}
	list := sut.List([]sut.Value{sut.Symbol{"foo"}})
	val := sut.Value(list)
	_, err := sut.eval(val, &env)
	testing.expect_value(t, err, .Non_Function)
}

@(test)
empty_list_returns :: proc(t: ^testing.T) {
	val := sut.Value(sut.List([]sut.Value{}))
	result, _ := sut.eval(val, &sut.Env{new_env_map()})
	testing.expect_value(t, len(result.(sut.List)), 0)
}

@(test)
native_function_evaluates :: proc(t: ^testing.T) {
	foo := proc(args: []sut.Value) -> (sut.Value, sut.Eval_Error) {
		result := sut.as_number(args[0]).(i64) + sut.as_number(args[1]).(i64)
		return sut.as_val(result), .None
	}
	foo_sym := sut.Symbol{"foo"}
	env_map := new_env_map()
	env_map[foo_sym] = sut.Value(sut.Native(foo))
	env := sut.Env{env_map}
	list := sut.List([]sut.Value{sut.Value(foo_sym), sut.as_val(5), sut.as_val(5)})
	result, _ := sut.eval(sut.Value(list), &env)
	testing.expect_value(t, sut.as_number(result), 10)
}

@(test)
def_binds_sym :: proc(t: ^testing.T) {
	foo := proc(args: []sut.Value) -> (sut.Value, sut.Eval_Error) {
		result := sut.as_number(args[0]).(i64) + sut.as_number(args[1]).(i64)
		return sut.as_val(result), .None
	}
	def := sut.Value(sut.List([]sut.Value{sut.as_val("def"), sut.as_val("x"), sut.as_val(10)}))
	env_map := new_env_map()
	env_map[sut.Symbol{"foo"}] = sut.Value(sut.Native(foo))
	env := sut.Env{env_map}
	sym, _ := sut.eval(def, &env)
	testing.expect_value(t, sut.as_string(sym), "x")
	result, _ := sut.eval(
		sut.List([]sut.Value{sut.as_val("foo"), sut.as_val("x"), sut.as_val(10)}),
		&env,
	)
	testing.expect_value(t, sut.as_number(result), 20)
}
