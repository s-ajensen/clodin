package clodin_spec

import sut "../src"
import "core:testing"

@(test)
empty_tokenizes_eof :: proc(t: ^testing.T) {
	l := sut.Lexer{"", 0}
	tok := sut.next_token(&l)
	testing.expect_value(t, tok.kind, .EOF)
	testing.expect_value(t, tok.text, "")
}

@(test)
literal_tokenizes_atom :: proc(t: ^testing.T) {
	l := sut.Lexer{"3", 0}
	tok := sut.next_token(&l)
	testing.expect_value(t, tok.kind, .ATOM)
	testing.expect_value(t, tok.text, "3")

	l = sut.Lexer{"33", 0}
	tok = sut.next_token(&l)
	testing.expect_value(t, tok.kind, .ATOM)
	testing.expect_value(t, tok.text, "33")

	l = sut.Lexer{"3.3", 0}
	tok = sut.next_token(&l)
	testing.expect_value(t, tok.kind, .ATOM)
	testing.expect_value(t, tok.text, "3.3")

	l = sut.Lexer{"foo", 0}
	tok = sut.next_token(&l)
	testing.expect_value(t, tok.kind, .ATOM)
	testing.expect_value(t, tok.text, "foo")
}

@(test)
parens_tokenize :: proc(t: ^testing.T) {
	l := sut.Lexer{"()", 0}
	lparen := sut.next_token(&l)
	rparen := sut.next_token(&l)
	eof := sut.next_token(&l)
	testing.expect_value(t, lparen.kind, .L_PAREN)
	testing.expect_value(t, lparen.text, "(")
	testing.expect_value(t, rparen.kind, .R_PAREN)
	testing.expect_value(t, rparen.text, ")")
	testing.expect_value(t, eof.kind, .EOF)
	testing.expect_value(t, eof.text, "")
}

@(test)
brackets_tokenize :: proc(t: ^testing.T) {
	l := sut.Lexer{"[1]", 0}
	lbracket := sut.next_token(&l)
	sut.next_token(&l)
	rbracket := sut.next_token(&l)
	eof := sut.next_token(&l)
	testing.expect_value(t, lbracket.kind, .L_BRACKET)
	testing.expect_value(t, lbracket.text, "[")
	testing.expect_value(t, rbracket.kind, .R_BRACKET)
	testing.expect_value(t, rbracket.text, "]")
	testing.expect_value(t, eof.kind, .EOF)
	testing.expect_value(t, eof.text, "")
}

@(test)
functions_tokenize :: proc(t: ^testing.T) {
	l := sut.Lexer{"(foo)", 0}
	lparen := sut.next_token(&l)
	foo := sut.next_token(&l)

	testing.expect_value(t, lparen.kind, .L_PAREN)
	testing.expect_value(t, foo.kind, .ATOM)
	testing.expect_value(t, foo.text, "foo")

	l = sut.Lexer{"(foo 1 2)", 0}
	sut.next_token(&l)
	foo = sut.next_token(&l)
	one := sut.next_token(&l)
	two := sut.next_token(&l)

	testing.expect_value(t, foo.kind, .ATOM)
	testing.expect_value(t, foo.text, "foo")
	testing.expect_value(t, one.kind, .ATOM)
	testing.expect_value(t, one.text, "1")
	testing.expect_value(t, two.kind, .ATOM)
	testing.expect_value(t, two.text, "2")
}

@(test)
whitespace_ignored :: proc(t: ^testing.T) {
	l := sut.Lexer{"( :src/foo-bar, 1,  2  ) ,\n", 0}
	lparen := sut.next_token(&l)
	keyw := sut.next_token(&l)
	one := sut.next_token(&l)
	two := sut.next_token(&l)
	rparen := sut.next_token(&l)
	eof := sut.next_token(&l)

	testing.expect_value(t, lparen.kind, .L_PAREN)
	testing.expect_value(t, keyw.kind, .ATOM)
	testing.expect_value(t, one.kind, .ATOM)
	testing.expect_value(t, two.kind, .ATOM)
	testing.expect_value(t, rparen.kind, .R_PAREN)
	testing.expect_value(t, eof.text, "")

}
