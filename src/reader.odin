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
	End_Of_Stream,
}

read_next :: proc(r: ^Reader, a: mem.Allocator) -> (Value, Reader_Error) {
	if r.offset == len(r.tokens) {
		return nil, .End_Of_Stream
	}
	next := r.tokens[r.offset]
	r.offset += 1
	switch next.kind {
	case .EOF:
		return nil, .Unexpected_EOF
	case .ATOM:
		return parse_atom(next), .None
	case .R_PAREN:
		return nil, .Unexpected_R_Paren
	case .L_PAREN:
		vals := make([dynamic]Value, a)
		for r.tokens[r.offset].kind != .R_PAREN {
			val, err := read_next(r, a)
			if err != nil {
				return nil, err
			}
			append(&vals, val)
		}
		r.offset += 1
		return vals[:], nil
	case:
		return nil, .None
	}
}

parse_atom :: proc(token: Token) -> Value {
	if i, iok := strconv.parse_i64(token.text); iok {
		return Literal(Number(i))
	}
	if f, fok := strconv.parse_f64(token.text); fok {
		return Literal(Number(f64(f)))
	}

	return Symbol{token.text}
}
