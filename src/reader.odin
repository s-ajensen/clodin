package clodin

import "core:mem"
import "core:strconv"

Reader :: struct {
	tokens: []Token,
	offset: int,
}

Reader_Error :: enum {
	None = 0,
	Unexpected_EOF,
	Unexpected_R_Paren,
	Unexpected_R_Bracket,
	End_Of_Stream,
}

read_next :: proc(r: ^Reader, a: mem.Allocator) -> (Value, Reader_Error) {
	if r.offset == len(r.tokens) {
		return nil, .End_Of_Stream
	}
	next := r.tokens[r.offset]
	r.offset += 1
	#partial switch next.kind {
	case .EOF:
		return nil, .Unexpected_EOF
	case .ATOM:
		return parse_atom(next), .None
	case .R_PAREN:
		return nil, .Unexpected_R_Paren
	case .R_BRACKET:
		return nil, .Unexpected_R_Bracket
	case .L_BRACKET:
		vec, err := read_seq(r, a, .R_BRACKET)
		if err != nil {
			return nil, err
		}
		return Vector(vec), nil
	case .L_PAREN:
		list, err := read_seq(r, a, .R_PAREN)
		if err != nil {
			return nil, err
		}
		return List(list), nil
	case:
		return nil, .None
	}
}

Value_Set :: bit_set[Token_Kind]
closing_tokens: Value_Set

read_seq :: proc(
	r: ^Reader,
	a: mem.Allocator,
	delim: Token_Kind,
) -> (
	[]Value,
	Reader_Error,
) {
	vals := make([dynamic]Value, a)
	for (r.tokens[r.offset].kind != delim) {
		val, err := read_next(r, a)
		if err != nil {
			return nil, err
		}
		append(&vals, val)
	}
	r.offset += 1
	return vals[:], nil
}

parse_atom :: proc(token: Token) -> Value {
	if i, iok := strconv.parse_i64(token.text); iok {
		return Literal(Number(i))
	}
	if f, fok := strconv.parse_f64(token.text); fok {
		return Literal(Number(f64(f)))
	}

	switch token.text {
	case "def":
		return Symbol(Special_Form.Def)
	case "let":
		return Symbol(Special_Form.Let)
	case "if":
		return Symbol(Special_Form.If)
	case "true":
		return Literal(true)
	case "false":
		return Literal(false)
	case "nil":
		return nil
	case:
		return Symbol(token.text)
	}
}
