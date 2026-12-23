package clodin_spec

import sut "../src"
import "core:testing"

@(test)
eof_returns_error :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.EOF, ""}}, 0}
	// assert that result is none variant
	_, err := sut.read_next(&r, context.temp_allocator)
	testing.expect_value(t, err, .Unexpected_EOF)
}

@(test)
stops_reading :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.ATOM, "foo"}}, 0}
	sut.read_next(&r, context.temp_allocator)
	_, err := sut.read_next(&r, context.temp_allocator)
	testing.expect_value(t, err, .End_Of_Stream)
}

// atoms
@(test)
symbol_returns_name :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.ATOM, "foo"}}, 0}
	sym, _ := sut.read_next(&r, context.temp_allocator)
	testing.expect_value(t, sym.(sut.Symbol).name, "foo")
}

@(test)
int64_returns_val :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.ATOM, "3"}}, 0}
	sym, _ := sut.read_next(&r, context.temp_allocator)
	n := sym.(sut.Literal).(sut.Number).(i64)
	testing.expect_value(t, n, 3)
}

@(test)
f64_returns_val :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.ATOM, "3.3"}}, 0}
	sym, _ := sut.read_next(&r, context.temp_allocator)
	n := sym.(sut.Literal).(sut.Number).(f64)
	testing.expect_value(t, n, 3.3)
}

// true, false, nil, keywords, strings sometime

// parens
@(test)
rparen_returns_error :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.R_PAREN, ")"}}, 0}
	_, err := sut.read_next(&r, context.temp_allocator)
	testing.expect_value(t, err, .Unexpected_R_Paren)
}

@(test)
parens_return_empty_list :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.L_PAREN, "("}, {.R_PAREN, ")"}}, 0}
	list, err := sut.read_next(&r, context.temp_allocator)
	testing.expect_value(t, len(list.(sut.List)), 0)
	testing.expect_value(t, err, .None)
}

@(test)
function_returns_list :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.L_PAREN, "("}, {.ATOM, "foo"}, {.ATOM, "1"}, {.R_PAREN, ")"}}, 0}
	val, err := sut.read_next(&r, context.temp_allocator)
	list := val.(sut.List)
	testing.expect_value(t, len(list), 2)
	testing.expect_value(t, list[0].(sut.Symbol).name, "foo")
	testing.expect_value(t, list[1].(sut.Literal).(sut.Number).(i64), 1)
	testing.expect_value(t, err, .None)
}

@(test)
nested_function_returns_list :: proc(t: ^testing.T) {
	r := sut.Reader {
		[]sut.Token {
			{.L_PAREN, "("},
			{.L_PAREN, "("},
			{.ATOM, "foo"},
			{.R_PAREN, ")"},
			{.ATOM, "1"},
			{.R_PAREN, ")"},
		},
		0,
	}
	val, err := sut.read_next(&r, context.temp_allocator)
	outer_list := val.(sut.List)
	inner_list := outer_list[0].(sut.List)
	testing.expect_value(t, len(outer_list), 2)
	testing.expect_value(t, len(inner_list), 1)
	testing.expect_value(t, inner_list[0].(sut.Symbol).name, "foo")
	testing.expect_value(t, outer_list[1].(sut.Literal).(sut.Number).(i64), 1)
	testing.expect_value(t, err, .None)
}

@(test)
returns_multiple_forms :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.ATOM, ":foo"}, {.ATOM, ":bar"}}, 0}
	sut.read_next(&r, context.temp_allocator)
	val, _ := sut.read_next(&r, context.temp_allocator)
	testing.expect_value(t, val.(sut.Symbol).name, ":bar")
}
