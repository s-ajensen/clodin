package clodin

Value :: union {
	List,
	Vector,
	Symbol,
	Native,
	Literal,
}

List :: distinct []Value
Vector :: distinct []Value

Symbol :: union {
	string,
	Special_Form,
}

Special_Form :: enum {
	Def,
	Let,
	If,
}

string_to_val :: proc(s: string) -> Value {
	return Value(Symbol(s))
}
as_string :: proc(val: Value) -> string {
	return val.(Symbol).(string)
}

Function :: proc(args: []Value) -> (Value, Eval_Error)

Native :: Function

Literal :: union {
	Number,
	bool,
}

Number :: union {
	i64,
	f64,
}

i64_to_val :: proc(n: i64) -> Value {
	return Value(Literal(Number(n)))
}

as_number :: proc(val: Value) -> Number {
	return val.(Literal).(Number)
}

as_val :: proc {
	string_to_val,
	i64_to_val,
}
