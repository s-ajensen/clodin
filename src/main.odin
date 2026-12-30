package clodin

import "core:fmt"
import "core:mem/virtual"
import "core:os"
import "core:strings"

main :: proc() {
	buf: [256]byte

	env_map := make(map[Symbol]Value)
	defer delete(env_map)
	env_map[Symbol("+")] = Value(Native(add))
	env_map[Symbol("-")] = Value(Native(sub))
	env := Env{env_map, nil}
	// leaks ^
	arena: virtual.Arena
	err := virtual.arena_init_growing(&arena)
	ensure(err == nil)
	alloc := virtual.arena_allocator(&arena)
	defer virtual.arena_destroy(&arena)

	for {
		fmt.print("=> ")

		n, io_err := os.read(os.stdin, buf[:])
		if io_err != nil {
			fmt.eprintln("Error reading stdin:", io_err)
			return
		}
		s := strings.clone(strings.trim_right(string(buf[:n]), "\r\n"))

		l := Lexer{s, 0}
		tokens: [dynamic]Token
		defer delete(tokens)

		for tok := next_token(&l); tok.kind != .EOF; tok = next_token(&l) {
			append(&tokens, tok)
		}

		r := Reader{tokens[:], 0}
		vals: [dynamic]Value
		defer delete(vals)
		for val, err := read_next(&r, alloc);
		    err != .End_Of_Stream;
		    val, err = read_next(&r, alloc) {
			if err != nil {
				fmt.eprintfln("Reader error:", err)
				continue
			}
			append(&vals, val)
		}

		for val in vals {
			result, err := eval(val, &env)
			if err != nil {
				fmt.eprintfln("Evaluation error:", err)
			}
			fmt.println(result)
		}
	}
}
