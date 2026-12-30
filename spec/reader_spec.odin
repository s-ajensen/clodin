package clodin_spec

import sut "../src"
import "core:slice"
import "core:testing"

eof := sut.Token{.EOF, ""}
l_paren := sut.Token{.L_PAREN, "("}
r_paren := sut.Token{.R_PAREN, ")"}
l_bracket := sut.Token{.L_BRACKET, "["}
r_bracket := sut.Token{.R_BRACKET, "]"}
atom :: proc(s: string) -> sut.Token {
	return sut.Token{.ATOM, s}
}
reader :: proc(tokens: ..sut.Token) -> ^sut.Reader {
	r := new(sut.Reader, context.temp_allocator)
	r.tokens = slice.clone(tokens, context.temp_allocator)
	return r
}

@(test)
eof_returns_error :: proc(t: ^testing.T) {
	// assert that result is none variant
	_, err := sut.read_next(reader(eof), context.temp_allocator)
	testing.expect_value(t, err, .Unexpected_EOF)
}

@(test)
stops_reading :: proc(t: ^testing.T) {
	r := reader(atom("foo"))
	sut.read_next(r, context.temp_allocator)
	_, err := sut.read_next(r, context.temp_allocator)
	testing.expect_value(t, err, .End_Of_Stream)
}

// atoms
@(test)
symbol_returns_name :: proc(t: ^testing.T) {
	sym, _ := sut.read_next(reader(atom("foo")), context.temp_allocator)
	testing.expect_value(t, sym.(sut.Symbol).(string), "foo")
}

@(test)
int64_returns_val :: proc(t: ^testing.T) {
	lit, _ := sut.read_next(reader(atom("3")), context.temp_allocator)
	n := lit.(sut.Literal).(sut.Number).(i64)
	testing.expect_value(t, n, 3)
}

@(test)
f64_returns_val :: proc(t: ^testing.T) {
	lit, _ := sut.read_next(reader(atom("3.3")), context.temp_allocator)
	n := lit.(sut.Literal).(sut.Number).(f64)
	testing.expect_value(t, n, 3.3)
}

@(test)
true_returns_val :: proc(t: ^testing.T) {
	lit, _ := sut.read_next(reader(atom("true")), context.temp_allocator)
	b := lit.(sut.Literal).(bool)
	testing.expect_value(t, b, true)
}

@(test)
false_returns_val :: proc(t: ^testing.T) {
	lit, _ := sut.read_next(reader(atom("false")), context.temp_allocator)
	b := lit.(sut.Literal).(bool)
	testing.expect_value(t, b, false)
}

@(test)
nil_returns_val :: proc(t: ^testing.T) {
	val, _ := sut.read_next(reader(atom("nil")), context.temp_allocator)
	testing.expect(t, val == nil)
}
// keywords, strings sometime

// brackets
@(test)
rbracket_returns_error :: proc(t: ^testing.T) {
	r := sut.Reader{[]sut.Token{{.R_BRACKET, ")"}}, 0}
	_, err := sut.read_next(&r, context.temp_allocator)
	testing.expect_value(t, err, .Unexpected_R_Bracket)
}

@(test)
lbracket_requires_rbracket :: proc(t: ^testing.T) {
	_, err := sut.read_next(reader(l_bracket, r_paren), context.temp_allocator)
	testing.expect_value(t, err, .Unexpected_R_Paren)
}

@(test)
brackets_return_empty_vector :: proc(t: ^testing.T) {
	vec, err := sut.read_next(
		reader(l_bracket, r_bracket),
		context.temp_allocator,
	)
	testing.expect_value(t, len(vec.(sut.Vector)), 0)
	testing.expect_value(t, err, .None)
}

@(test)
vector_reads_items :: proc(t: ^testing.T) {
	val, err := sut.read_next(
		reader(l_bracket, atom("foo"), atom("1"), r_bracket),
		context.temp_allocator,
	)
	vec := val.(sut.Vector)
	testing.expect_value(t, len(vec), 2)
	testing.expect_value(t, vec[0].(sut.Symbol).(string), "foo")
	testing.expect_value(t, vec[1].(sut.Literal).(sut.Number).(i64), 1)
	testing.expect_value(t, err, .None)
}

// parens
@(test)
rparen_returns_error :: proc(t: ^testing.T) {
	_, err := sut.read_next(reader(r_paren), context.temp_allocator)
	testing.expect_value(t, err, .Unexpected_R_Paren)
}

@(test)
lparen_requires_rparen :: proc(t: ^testing.T) {
	_, err := sut.read_next(reader(l_paren, r_bracket), context.temp_allocator)
	testing.expect_value(t, err, .Unexpected_R_Bracket)
}

@(test)
parens_return_empty_list :: proc(t: ^testing.T) {
	list, err := sut.read_next(
		reader(l_paren, r_paren),
		context.temp_allocator,
	)
	testing.expect_value(t, len(list.(sut.List)), 0)
	testing.expect_value(t, err, .None)
}

@(test)
function_returns_list :: proc(t: ^testing.T) {
	val, err := sut.read_next(
		reader(l_paren, atom("foo"), atom("1"), r_paren),
		context.temp_allocator,
	)
	list := val.(sut.List)
	testing.expect_value(t, len(list), 2)
	testing.expect_value(t, list[0].(sut.Symbol).(string), "foo")
	testing.expect_value(t, list[1].(sut.Literal).(sut.Number).(i64), 1)
	testing.expect_value(t, err, .None)
}

@(test)
nested_function_returns_list :: proc(t: ^testing.T) {
	val, err := sut.read_next(
		reader(l_paren, l_paren, atom("foo"), r_paren, atom("1"), r_paren),
		context.temp_allocator,
	)
	outer_list := val.(sut.List)
	inner_list := outer_list[0].(sut.List)
	testing.expect_value(t, len(outer_list), 2)
	testing.expect_value(t, len(inner_list), 1)
	testing.expect_value(t, inner_list[0].(sut.Symbol).(string), "foo")
	testing.expect_value(t, outer_list[1].(sut.Literal).(sut.Number).(i64), 1)
	testing.expect_value(t, err, .None)
}

@(test)
returns_multiple_forms :: proc(t: ^testing.T) {
	r := reader(atom(":foo"), atom(":bar"))
	sut.read_next(r, context.temp_allocator)
	val, _ := sut.read_next(r, context.temp_allocator)
	testing.expect_value(t, val.(sut.Symbol).(string), ":bar")
}

@(test)
special_forms_identifies :: proc(t: ^testing.T) {
	def, _ := sut.read_next(reader(atom("def")), context.temp_allocator)
	testing.expect_value(
		t,
		def.(sut.Symbol).(sut.Special_Form),
		sut.Special_Form.Def,
	)

	let, _ := sut.read_next(reader(atom("let")), context.temp_allocator)
	testing.expect_value(
		t,
		let.(sut.Symbol).(sut.Special_Form),
		sut.Special_Form.Let,
	)

	if_statement, _ := sut.read_next(
		reader(atom("if")),
		context.temp_allocator,
	)
	testing.expect_value(
		t,
		if_statement.(sut.Symbol).(sut.Special_Form),
		sut.Special_Form.If,
	)
}
