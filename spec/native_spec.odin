package clodin_spec

import sut "../src"
import "core:testing"

@(test)
add_reduces :: proc(t: ^testing.T) {
	result, _ := sut.apply(sut.add, []sut.Value{})
	testing.expect_value(t, sut.as_number(result).(i64), 0)

	result, _ = sut.apply(sut.add, []sut.Value{sut.as_val(3)})
	testing.expect_value(t, sut.as_number(result).(i64), 3)

	result, _ = sut.apply(sut.add, []sut.Value{sut.as_val(3), sut.as_val(3)})
	testing.expect_value(t, sut.as_number(result).(i64), 6)
}

@(test)
sub_reduces :: proc(t: ^testing.T) {
	_, err := sut.apply(sut.sub, []sut.Value{})
	testing.expect_value(t, err, .Execution_Error)

	result, _ := sut.apply(sut.sub, []sut.Value{sut.as_val(3)})
	testing.expect_value(t, sut.as_number(result).(i64), -3)

	result, _ = sut.apply(sut.sub, []sut.Value{sut.as_val(3), sut.as_val(2)})
	testing.expect_value(t, sut.as_number(result).(i64), 1)
}
