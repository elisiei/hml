module data

pub type ConstraintIndex = int

pub struct GenericConstraint {
pub mut:
	id       ConstraintIndex
	instance ConstraintIndex
	mutable  bool
}

pub struct FunctionConstraint {
	id      ConstraintIndex
	param   ConstraintIndex
	returns ConstraintIndex
}

pub struct TupleConstraint {
	id          ConstraintIndex
	constraints []ConstraintIndex
}

pub struct PrimitiveConstraint {
	id        ConstraintIndex
	primitive ValueType
}

pub union ConstraintData {
	generic   GenericConstraint
	function  FunctionConstraint
	primitive PrimitiveConstraint
	tuple     TupleConstraint
}

pub enum ConstraintType {
	generic
	function
	primitive
	tuple
}

pub type Constraint = GenericConstraint
	| FunctionConstraint
	| PrimitiveConstraint
	| TupleConstraint

pub struct Forall {
pub:
	constraints []ConstraintIndex
	into        ConstraintIndex
}

pub struct ConstraintBatch {
pub mut:
	constraints []ConstraintData
	types       []ConstraintType
}

pub fn (mut cb ConstraintBatch) new_var() ConstraintIndex {
	id := cb.constraints.len
	cb.constraints << ConstraintData{
		generic: GenericConstraint{
			id:       id
			instance: id // Points to self initially
			mutable:  true
		}
	}
	cb.types << .generic
	return id
}

pub fn (mut cb ConstraintBatch) new_function(param ConstraintIndex, ret ConstraintIndex) {
	id := cb.constraints.len
	cb.constraints << ConstraintData{
		function: FunctionConstraint{id, param, ret}
	}
	cb.types << .function
}

pub fn (mut cb ConstraintBatch) unify(a ConstraintIndex, b ConstraintIndex) {
	// ..
}

pub fn (mut cb ConstraintBatch) find(cidx ConstraintIndex) ConstraintIndex {
	// ..
	return 0
}

pub fn (mut cb ConstraintBatch) union(a ConstraintIndex, b ConstraintIndex) ConstraintIndex {
	// ..
	return 0
}

pub fn (mut cb ConstraintBatch) infer_expr(expr_batch ExprBatch, expr ExprIndex) !ConstraintIndex {
	// ..
	return 0
}

pub fn (mut cb ConstraintBatch) instantiate(scheme Forall) ConstraintIndex {
	// ..
	return 0
}

pub fn (mut cb ConstraintBatch) generalize(cidx ConstraintIndex) Forall {
	// ..
	return Forall{}
}

pub fn (mut cb ConstraintBatch) substitute(cidx ConstraintIndex) ConstraintIndex {
	// ..
	return 0
}
