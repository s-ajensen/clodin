package clodin

Lexer :: struct {
	src:    string,
	offset: int,
}

Token_Kind :: enum {
	EOF,
	ATOM,
	L_PAREN,
	R_PAREN,
	L_BRACKET,
	R_BRACKET,
}

Token :: struct {
	kind: Token_Kind,
	text: string,
}

next_token :: proc(l: ^Lexer) -> Token {
	skip_whitespace(l)
	start := l.offset
	if start >= len(l.src) {
		return Token{.EOF, ""}
	}
	switch l.src[start] {
	case '(':
		l.offset += 1
		return Token{.L_PAREN, "("}
	case ')':
		l.offset += 1
		return Token{.R_PAREN, ")"}
	case '[':
		l.offset += 1
		return Token{.L_BRACKET, "["}
	case ']':
		l.offset += 1
		return Token{.R_BRACKET, "]"}
	}
	for l.offset < len(l.src) && !is_delimiter(l.src[l.offset]) {
		l.offset += 1
	}
	return Token{.ATOM, l.src[start:l.offset]}
}

Ascii_Set :: bit_set[0 ..= 127;u128]

WHITESPACE :: Ascii_Set{' ', '\t', '\n', '\v', '\r', '\f', ','}

skip_whitespace :: proc(l: ^Lexer) {
	for l.offset < len(l.src) && (int(l.src[l.offset]) in WHITESPACE) {
		l.offset += 1
	}
}

DELIMITERS :: WHITESPACE + {'(', ')', '[', ']'}

is_delimiter :: proc(c: u8) -> bool {
	return int(c) in DELIMITERS
}
