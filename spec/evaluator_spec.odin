package clodin_spec

import sut "../src/"
import "core:slice"
import "core:testing"

new_env_map :: proc() -> map[sut.Symbol]sut.Value {
	return make(map[sut.Symbol]sut.Value, context.temp_allocator)
}
env :: proc() -> ^sut.Env {
	env := new(sut.Env, context.temp_allocator)
	env.table = new_env_map()
	return env
}

list :: proc(vals: ..sut.Value) -> sut.Value {
	return sut.List(slice.clone(vals, context.temp_allocator))
}

vec :: proc(vals: ..sut.Value) -> sut.Value {
	return sut.Vector(slice.clone(vals, context.temp_allocator))
}

foo := proc(args: []sut.Value) -> (sut.Value, sut.Eval_Error) {
	result := sut.as_number(args[0]).(i64) + sut.as_number(args[1]).(i64)
	return sut.as_val(result), .None
}

@(test)
literal_returns_self :: proc(t: ^testing.T) {
	val := sut.as_val(33)
	result, err := sut.eval(val, env())
	testing.expect_value(t, err, .None)
	testing.expect_value(t, sut.as_number(result), 33)
}

@(test)
symbol_returns_bound :: proc(t: ^testing.T) {
	env_map := new_env_map()
	env_map[sut.Symbol("x")] = sut.as_val(10)
	env := sut.Env{env_map, nil}
	val := sut.Value(sut.Symbol("x"))
	result, _ := sut.eval(val, &env)
	testing.expect_value(t, sut.as_number(result), 10)
}

@(test)
symbol_not_found_returns_error :: proc(t: ^testing.T) {
	val := sut.Value(sut.Symbol("x"))
	_, err := sut.eval(val, env())
	//testing.expect_value(t, result, nil)
	testing.expect_value(t, err, .Unresolved_Sym)
}

@(test)
non_function_returns_error :: proc(t: ^testing.T) {
	_, err := sut.eval(list(sut.Symbol("foo")), env())
	testing.expect_value(t, err, .Non_Function)
}

@(test)
empty_list_returns :: proc(t: ^testing.T) {
	result, _ := sut.eval(list(), env())
	testing.expect_value(t, len(result.(sut.List)), 0)
}

@(test)
native_function_evaluates :: proc(t: ^testing.T) {
	foo_sym := sut.Symbol("foo")
	env_map := new_env_map()
	env_map[foo_sym] = sut.Value(sut.Native(foo))
	env := sut.Env{env_map, nil}
	result, _ := sut.eval(
		list(sut.Value(foo_sym), sut.as_val(5), sut.as_val(5)),
		&env,
	)
	testing.expect_value(t, sut.as_number(result), 10)
}

@(test)
def_binds_sym :: proc(t: ^testing.T) {
	env_map := new_env_map()
	env_map[sut.Symbol("foo")] = sut.Value(sut.Native(foo))
	env := sut.Env{env_map, nil}
	sym, _ := sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.Def))),
			sut.as_val("x"),
			sut.as_val(10),
		),
		&env,
	)
	testing.expect_value(t, sut.as_string(sym), "x")
	result, _ := sut.eval(
		list(sut.as_val("foo"), sut.as_val("x"), sut.as_val(10)),
		&env,
	)
	testing.expect_value(t, sut.as_number(result), 20)
}

@(test)
let_binds_sym :: proc(t: ^testing.T) {
	lit, _ := sut.eval(
		list(
			sut.Symbol(sut.Special_Form(.Let)),
			vec(sut.as_val("x"), sut.as_val(10)),
			sut.as_val(100),
			sut.as_val("x"),
		),
		env(),
	)
	testing.expect_value(t, sut.as_number(lit), 10)
}

@(test)
let_requires_even_bindings :: proc(t: ^testing.T) {
	_, err := sut.eval(
		list(
			sut.Symbol(sut.Special_Form(.Let)),
			vec(sut.as_val("x")),
			sut.as_val(100),
			sut.as_val("x"),
		),
		env(),
	)
	testing.expect_value(t, err, .Uneven_Bindings)
}

@(test)
let_requires_brackets :: proc(t: ^testing.T) {
	_, err := sut.eval(
		list(
			sut.Symbol(sut.Special_Form(.Let)),
			list(sut.as_val("x"), sut.as_val(10)),
		),
		env(),
	)
	testing.expect_value(t, err, .Non_Vector)
}

@(test)
let_binds_multiple :: proc(t: ^testing.T) {
	lit, _ := sut.eval(
		list(
			sut.Symbol(sut.Special_Form(.Let)),
			vec(
				sut.as_val("x"),
				sut.as_val(10),
				sut.as_val("y"),
				sut.as_val(100),
			),
			sut.as_val("y"),
		),
		env(),
	)
	testing.expect_value(t, sut.as_number(lit).(i64), 100)
}

@(test)
let_shadows_def :: proc(t: ^testing.T) {
	env_map := new_env_map()
	env_map[sut.Symbol("foo")] = sut.Value(sut.Native(foo))
	env := sut.Env{env_map, nil}
	sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.Def))),
			sut.as_val("x"),
			sut.as_val(10),
		),
		&env,
	)
	sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.Def))),
			sut.as_val("y"),
			sut.as_val(50),
		),
		&env,
	)
	let_result, _ := sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.Let))),
			vec(sut.as_val("x"), sut.as_val(100)),
			list(sut.as_val("foo"), sut.as_val("x"), sut.as_val("y")),
		),
		&env,
	)
	sym_result, _ := sut.eval(sut.as_val("x"), &env)
	testing.expect_value(t, sut.as_number(let_result), 150)
	testing.expect_value(t, sut.as_number(sym_result), 10)
}

@(test)
if_evaluates_true :: proc(t: ^testing.T) {
	env := sut.Env{new_env_map(), nil}
	result, _ := sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.If))),
			sut.Value(sut.Literal(true)),
			sut.as_val(10),
			sut.as_val(5),
		),
		&env,
	)
	testing.expect_value(t, sut.as_number(result), 10)
}

@(test)
if_evaluates_false :: proc(t: ^testing.T) {
	result, _ := sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.If))),
			sut.Value(sut.Literal(false)),
			sut.as_val(10),
			sut.as_val(5),
		),
		env(),
	)
	testing.expect_value(t, sut.as_number(result), 5)
}

@(test)
if_evaluates_falsy :: proc(t: ^testing.T) {
	result, _ := sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.If))),
			nil,
			sut.as_val(10),
			sut.as_val(5),
		),
		env(),
	)
	testing.expect_value(t, sut.as_number(result), 5)
}

@(test)
if_evaluates_truthy :: proc(t: ^testing.T) {
	result, _ := sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.If))),
			sut.as_val(1),
			sut.as_val(10),
			sut.as_val(5),
		),
		env(),
	)
	testing.expect_value(t, sut.as_number(result), 10)
}

@(test)
if_with_wrong_args_returns_error :: proc(t: ^testing.T) {
	_, err := sut.eval(
		list(sut.Value(sut.Symbol(sut.Special_Form(.If)))),
		env(),
	)
	testing.expect_value(t, err, .Invalid_Arguments)

	_, err = sut.eval(
		list(sut.Value(sut.Symbol(sut.Special_Form(.If))), sut.as_val(1)),
		env(),
	)
	testing.expect_value(t, err, .Invalid_Arguments)

	_, err = sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.If))),
			sut.as_val(1),
			sut.as_val(1),
			sut.as_val(1),
			sut.as_val(1),
		),
		env(),
	)
	testing.expect_value(t, err, .Invalid_Arguments)
}

@(test)
if_without_alternative_returns_nil :: proc(t: ^testing.T) {
	result, _ := sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.If))),
			sut.Value(sut.Literal(false)),
			sut.as_val(5),
		),
		env(),
	)
	testing.expect(t, result == nil)
}

@(test)
if_without_alternative_returns_clause :: proc(t: ^testing.T) {
	result, _ := sut.eval(
		list(
			sut.Value(sut.Symbol(sut.Special_Form(.If))),
			sut.Value(sut.Literal(true)),
			sut.as_val(5),
		),
		env(),
	)
	testing.expect_value(t, sut.as_number(result), 5)
}
