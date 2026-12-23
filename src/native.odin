package clodin

add := Native(Function(proc(args: []Value) -> (Value, Eval_Error) {
		result: i64 = 0
		for val in args {
			result += as_number(val).(i64)
		}
		return as_val(i64(result)), .None
	}))

sub := Native(Function(proc(args: []Value) -> (Value, Eval_Error) {
		if len(args) == 0 {
			return nil, .Execution_Error
		}
		if len(args) == 1 {
			return as_val(0 - as_number(args[0]).(i64)), .None
		}
		result: i64 = as_number(args[0]).(i64)
		for val in args[1:] {
			result -= as_number(val).(i64)
		}
		return as_val(i64(result)), .None
	}))
