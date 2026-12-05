// Function parameters and return values of an enum with a backing type must keep
// its storage: a 64 bit value used to be truncated to `int`, and a `mut` parameter
// of a `u8` enum used to write an `int` over the fields after it. Values of such an
// enum used to be C `int` outside locals and fields: a value parameter's `&value`
// was an `int*`, a `&Small` local read and wrote 4 bytes, and function pointers
// truncated 64 bit values.

enum Wide as u64 {
	low  = 1
	high = 9223372036854775808
}

enum Small as u8 {
	a = 1
	b = 200
}

struct Fields {
mut:
	small Small
	next  u8 = 7
	more  u8 = 9
}

fn wide_value(w Wide) u64 {
	return u64(w)
}

fn wide_result() Wide {
	return .high
}

fn set_wide(mut w Wide) {
	w = .high
}

fn set_small(mut s Small) {
	s = .b
}

fn generic_value[T](value T) u64 {
	return u64(value)
}

fn small_from_ref(s &Small) Small {
	return *s
}

fn small_value_size(s Small) int {
	return int(sizeof(s))
}

fn small_through_ref(s Small) Small {
	return small_from_ref(&s)
}

fn generic_ref_size[T](value &T) int {
	return int(sizeof(*value))
}

fn generic_through_ref[T](value T) int {
	return generic_ref_size(&value)
}

type SmallFn = fn (Small) Small

struct SmallHooks {
	on   SmallFn
	wide fn (Wide) u64
	list []SmallFn
}

type WideFn = fn (Wide) u64

fn small_identity(s Small) Small {
	return s
}

fn call_small(f SmallFn, s Small) Small {
	return f(s)
}

fn test_wide_enum_params_and_results() {
	assert wide_value(.high) == 9223372036854775808
	assert wide_result() == .high
	mut w := Wide.low
	set_wide(mut w)
	assert w == .high
	assert generic_value(Wide.high) == 9223372036854775808
}

fn test_mut_param_of_narrow_enum_keeps_the_next_fields() {
	mut fields := Fields{}
	set_small(mut fields.small)
	assert fields.small == .b
	assert fields.next == 7
	assert fields.more == 9
}

fn test_value_param_of_narrow_enum_has_the_enum_type() {
	assert small_value_size(.b) == 1
	assert small_through_ref(.b) == .b
	assert generic_through_ref(Small.b) == 1
	assert generic_through_ref(Wide.high) == 8
}

fn test_fn_pointers_with_backed_enum_params() {
	assert call_small(small_identity, .b) == .b
	f := WideFn(wide_value)
	assert f(.high) == 9223372036854775808
}

fn test_pointer_to_narrow_enum_field_keeps_the_next_fields() {
	mut fields := Fields{
		small: .b
	}
	p := &fields.small
	assert *p == .b
	unsafe {
		*p = .a
	}
	assert fields.small == .a
	assert fields.next == 7
	assert fields.more == 9
}

fn test_fn_fields_with_backed_enum_params() {
	hooks := SmallHooks{
		on:   small_identity
		wide: wide_value
		list: [SmallFn(small_identity)]
	}
	assert hooks.on(.b) == .b
	assert hooks.wide(.high) == 9223372036854775808
	assert hooks.list[0](.b) == .b
}
