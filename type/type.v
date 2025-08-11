module type

pub enum PrimitiveType {
	nil
	number
	bits32
	bits64
	float32
	float64
	byte_
	bool_
	string
	tuple
	arrow
}

pub struct Tuple {
	indices []TypeIndex
}

pub struct Arrow {
	from TypeIndex
	to   TypeIndex
}

pub union TypeData {
	nil        voidptr
	number     string
	bits32     i32
	bits64     i32
	float32    f32
	float64    f64
	byte_      u8
	bool_      bool
	string     string
	tuple      Tuple
	arrow      Arrow
	generic    TypeIndex
	constraint TypeIndex
}

pub type TypeIndex = int

pub struct Record {
	name       string
	names      []string
	values     []TypeIndex
	name_index map[string]int
}

pub struct Wrapper {
	some TypeIndex
}

pub struct Empty {
	name string
}

pub type Variant = Record | Wrapper | Empty

pub enum VariantType {
	record
	wrapper
	empty
}

pub union VariantData {
	record  Record
	wrapper Wrapper
	empty   Empty
}
