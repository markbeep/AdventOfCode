// Minimal Z3 bindings (C API, see /usr/include/z3_api.h)
//
// Typical flow:
//   ctx := mk_context(mk_config())
//   I := mk_int_sort(ctx)
//   x := mk_const(ctx, mk_string_symbol(ctx, "x"), I)
//   s := mk_solver(ctx); solver_inc_ref(ctx, s)
//   solver_assert(ctx, s, mk_eq(ctx, add(ctx, x, mk_int64(ctx, 2, I)), mk_int64(ctx, 5, I)))
//   if solver_check(ctx, s) == .True { m := solver_get_model(ctx, s); model_inc_ref(ctx, m); ... }
package z3

import "core:c"
foreign import lib "system:z3"

Context :: distinct rawptr
Config :: distinct rawptr
Solver :: distinct rawptr
Optimize :: distinct rawptr
Model :: distinct rawptr
Ast :: distinct rawptr
Sort :: distinct rawptr
Symbol :: distinct rawptr
Goal :: distinct rawptr
Tactic :: distinct rawptr
ApplyResult :: distinct rawptr

// Result of a check: True = satisfiable (a model exists), False = unsatisfiable, Undef = gave up (timeout etc).
Lbool :: enum c.int {
	False = -1,
	Undef = 0,
	True  = 1,
}

@(default_calling_convention = "c", link_prefix = "Z3_")
foreign lib {
	// ---- context & config ----

	// Create a config object, only needed to pass options to mk_context.
	mk_config :: proc() -> Config ---
	// Free a config. Safe right after mk_context.
	del_config :: proc(cfg: Config) ---
	// Set a context option on a config before mk_context, e.g. ("model", "true").
	set_param_value :: proc(cfg: Config, id, value: cstring) ---
	// Set a global option for everything, e.g. ("timeout", "5000") in milliseconds.
	global_param_set :: proc(id, value: cstring) ---
	// Create a context. Every expression, solver and model belongs to one context.
	mk_context :: proc(cfg: Config) -> Context ---
	// Free a context and everything created in it.
	del_context :: proc(ctx: Context) ---

	// ---- sorts (types) ----

	// The mathematical integer type (unbounded, no overflow).
	mk_int_sort :: proc(ctx: Context) -> Sort ---
	// The exact rational number type (not floating point).
	mk_real_sort :: proc(ctx: Context) -> Sort ---
	// The boolean type.
	mk_bool_sort :: proc(ctx: Context) -> Sort ---
	// A machine integer of `size` bits with wrapping arithmetic.
	mk_bv_sort :: proc(ctx: Context, size: c.uint) -> Sort ---

	// ---- unknowns & literals ----

	// Turn a name into a symbol, used to name constants.
	mk_string_symbol :: proc(ctx: Context, s: cstring) -> Symbol ---
	// An unknown of the given sort ("variable"). Same name + sort gives the same constant.
	mk_const :: proc(ctx: Context, s: Symbol, ty: Sort) -> Ast ---
	// A number literal of the given sort (int, real or bitvector).
	mk_int64 :: proc(ctx: Context, v: i64, ty: Sort) -> Ast ---
	// A number literal from text, for values beyond i64 or fractions like "1/3".
	mk_numeral :: proc(ctx: Context, numeral: cstring, ty: Sort) -> Ast ---
	// The boolean literal true.
	mk_true :: proc(ctx: Context) -> Ast ---
	// The boolean literal false.
	mk_false :: proc(ctx: Context) -> Ast ---

	// ---- arithmetic (int/real), prefer the variadic wrappers below ----

	// args[0] + args[1] + ... (n args).
	mk_add :: proc(ctx: Context, n: c.uint, args: [^]Ast) -> Ast ---
	// args[0] - args[1] - ... (n args).
	mk_sub :: proc(ctx: Context, n: c.uint, args: [^]Ast) -> Ast ---
	// args[0] * args[1] * ... (n args). Two unknowns multiplied = nonlinear = slow.
	mk_mul :: proc(ctx: Context, n: c.uint, args: [^]Ast) -> Ast ---
	// -a
	mk_unary_minus :: proc(ctx: Context, a: Ast) -> Ast ---
	// a / b. Integer division on ints (rounds towards -inf for positive b), exact on reals.
	mk_div :: proc(ctx: Context, a, b: Ast) -> Ast ---
	// a mod b, always non-negative for ints.
	mk_mod :: proc(ctx: Context, a, b: Ast) -> Ast ---
	// Convert an int expression to a real one (needed to mix ints and reals).
	mk_int2real :: proc(ctx: Context, a: Ast) -> Ast ---
	// floor() of a real expression, as an int.
	mk_real2int :: proc(ctx: Context, a: Ast) -> Ast ---

	// ---- comparisons (return a bool expression) ----

	// a == b (works on any sort).
	mk_eq :: proc(ctx: Context, l, r: Ast) -> Ast ---
	// a < b
	mk_lt :: proc(ctx: Context, l, r: Ast) -> Ast ---
	// a <= b
	mk_le :: proc(ctx: Context, l, r: Ast) -> Ast ---
	// a > b
	mk_gt :: proc(ctx: Context, l, r: Ast) -> Ast ---
	// a >= b
	mk_ge :: proc(ctx: Context, l, r: Ast) -> Ast ---
	// All n args have pairwise different values.
	mk_distinct :: proc(ctx: Context, n: c.uint, args: [^]Ast) -> Ast ---

	// ---- boolean logic ----

	// !a
	mk_not :: proc(ctx: Context, a: Ast) -> Ast ---
	// args[0] && args[1] && ... (n args).
	mk_and :: proc(ctx: Context, n: c.uint, args: [^]Ast) -> Ast ---
	// args[0] || args[1] || ... (n args).
	mk_or :: proc(ctx: Context, n: c.uint, args: [^]Ast) -> Ast ---
	// a implies b (if a then b must hold).
	mk_implies :: proc(ctx: Context, a, b: Ast) -> Ast ---
	// cond ? t : e as an expression. t and e must have the same sort.
	mk_ite :: proc(ctx: Context, cond, t, e: Ast) -> Ast ---
	// Rewrite an expression into a simpler equivalent one (constant folding, flattening, etc).
	simplify :: proc(ctx: Context, a: Ast) -> Ast ---

	// ---- bitvectors (both args same bit width) ----

	// a + b with wraparound.
	mk_bvadd :: proc(ctx: Context, a, b: Ast) -> Ast ---
	// a & b
	mk_bvand :: proc(ctx: Context, a, b: Ast) -> Ast ---
	// a | b
	mk_bvor :: proc(ctx: Context, a, b: Ast) -> Ast ---
	// a ~ b (xor)
	mk_bvxor :: proc(ctx: Context, a, b: Ast) -> Ast ---
	// a << b
	mk_bvshl :: proc(ctx: Context, a, b: Ast) -> Ast ---
	// a >> b (logical, fills with zeros)
	mk_bvlshr :: proc(ctx: Context, a, b: Ast) -> Ast ---

	// ---- solver: "is there an assignment that satisfies everything?" ----

	// Create a solver. Call solver_inc_ref right after, or it can be freed under you.
	mk_solver :: proc(ctx: Context) -> Solver ---
	// Keep the solver alive.
	solver_inc_ref :: proc(ctx: Context, s: Solver) ---
	// Release the solver (pairs with solver_inc_ref).
	solver_dec_ref :: proc(ctx: Context, s: Solver) ---
	// Add a bool expression that must hold.
	solver_assert :: proc(ctx: Context, s: Solver, a: Ast) ---
	// Search for a solution. .True means solver_get_model has one.
	solver_check :: proc(ctx: Context, s: Solver) -> Lbool ---
	// The solution found by the last check (only valid after .True). Call model_inc_ref on it.
	solver_get_model :: proc(ctx: Context, s: Solver) -> Model ---
	// Save the current set of assertions.
	solver_push :: proc(ctx: Context, s: Solver) ---
	// Undo everything asserted since the last n pushes.
	solver_pop :: proc(ctx: Context, s: Solver, n: c.uint) ---
	// Remove all assertions.
	solver_reset :: proc(ctx: Context, s: Solver) ---

	// ---- optimize: like a solver, but finds the min/max of objectives ----

	// Create an optimizer. Call optimize_inc_ref right after.
	mk_optimize :: proc(ctx: Context) -> Optimize ---
	// Keep the optimizer alive.
	optimize_inc_ref :: proc(ctx: Context, o: Optimize) ---
	// Release the optimizer.
	optimize_dec_ref :: proc(ctx: Context, o: Optimize) ---
	// Add a bool expression that must hold.
	optimize_assert :: proc(ctx: Context, o: Optimize, a: Ast) ---
	// Ask for the smallest possible value of t. Returns the objective's index.
	optimize_minimize :: proc(ctx: Context, o: Optimize, t: Ast) -> c.uint ---
	// Ask for the largest possible value of t. Returns the objective's index.
	optimize_maximize :: proc(ctx: Context, o: Optimize, t: Ast) -> c.uint ---
	// Solve and optimize. Pass 0, nil for the assumptions.
	optimize_check :: proc(ctx: Context, o: Optimize, n: c.uint, assumptions: [^]Ast) -> Lbool ---
	// The optimal solution (only valid after .True). Call model_inc_ref on it.
	optimize_get_model :: proc(ctx: Context, o: Optimize) -> Model ---
	// Save the current assertions and objectives.
	optimize_push :: proc(ctx: Context, o: Optimize) ---
	// Undo back to the last push.
	optimize_pop :: proc(ctx: Context, o: Optimize) ---

	// ---- reading results ----

	// Keep the model alive.
	model_inc_ref :: proc(ctx: Context, m: Model) ---
	// Release the model.
	model_dec_ref :: proc(ctx: Context, m: Model) ---
	// Compute the value of expression t in the model. completion=true picks a value for unconstrained unknowns.
	model_eval :: proc(ctx: Context, m: Model, t: Ast, completion: bool, out: ^Ast) -> bool ---
	// Read a number literal (e.g. from model_eval) as i64. False if it isn't one or doesn't fit.
	get_numeral_int64 :: proc(ctx: Context, a: Ast, out: ^i64) -> bool ---
	// Read a number literal as text (big values, fractions like "7/2"). Valid until the next Z3 call.
	get_numeral_string :: proc(ctx: Context, a: Ast) -> cstring ---
	// Read a bool literal (e.g. from model_eval).
	get_bool_value :: proc(ctx: Context, a: Ast) -> Lbool ---

	// ---- quantifiers ----

	// exists bound[0..n]: body. bound are consts from mk_const. Prefer the `exists` wrapper below.
	mk_exists_const :: proc(ctx: Context, weight: c.uint, num_bound: c.uint, bound: [^]Ast, num_patterns: c.uint, patterns: rawptr, body: Ast) -> Ast ---

	// ---- goals & tactics: rewrite formulas instead of just checking them ----
	// Flow: g := mk_goal(ctx, false, false, false); goal_inc_ref; goal_assert(...);
	//       t := mk_tactic(ctx, "qe"); tactic_inc_ref; r := tactic_apply(ctx, t, g); apply_result_inc_ref;
	//       for i in 0..<apply_result_get_num_subgoals(ctx, r) { sub := apply_result_get_subgoal(ctx, r, i); ... }
	// A result with several subgoals means their disjunction (OR). Formulas within one goal are a conjunction (AND).

	// A new empty goal. Pass false for all three flags unless you need models/cores/proofs. Call goal_inc_ref.
	mk_goal :: proc(ctx: Context, models, unsat_cores, proofs: bool) -> Goal ---
	goal_inc_ref :: proc(ctx: Context, g: Goal) ---
	goal_dec_ref :: proc(ctx: Context, g: Goal) ---
	// Add a formula to the goal.
	goal_assert :: proc(ctx: Context, g: Goal, a: Ast) ---
	// Number of formulas in the goal.
	goal_size :: proc(ctx: Context, g: Goal) -> c.uint ---
	// The idx-th formula of the goal.
	goal_formula :: proc(ctx: Context, g: Goal, idx: c.uint) -> Ast ---
	// A goal as text.
	goal_to_string :: proc(ctx: Context, g: Goal) -> cstring ---

	// A tactic by name, e.g. "qe", "simplify", "ctx-solver-simplify". Call tactic_inc_ref.
	mk_tactic :: proc(ctx: Context, name: cstring) -> Tactic ---
	tactic_inc_ref :: proc(ctx: Context, t: Tactic) ---
	tactic_dec_ref :: proc(ctx: Context, t: Tactic) ---
	// Run t1, then t2 on every resulting subgoal.
	tactic_and_then :: proc(ctx: Context, t1, t2: Tactic) -> Tactic ---
	// Help text for a tactic.
	tactic_get_help :: proc(ctx: Context, t: Tactic) -> cstring ---
	// Apply a tactic to a goal. Call apply_result_inc_ref on the result.
	tactic_apply :: proc(ctx: Context, t: Tactic, g: Goal) -> ApplyResult ---
	apply_result_inc_ref :: proc(ctx: Context, r: ApplyResult) ---
	apply_result_dec_ref :: proc(ctx: Context, r: ApplyResult) ---
	apply_result_get_num_subgoals :: proc(ctx: Context, r: ApplyResult) -> c.uint ---
	// The i-th subgoal. Owned by the result: keep the result alive (or goal_inc_ref this) while you use it.
	apply_result_get_subgoal :: proc(ctx: Context, r: ApplyResult, i: c.uint) -> Goal ---
	apply_result_to_string :: proc(ctx: Context, r: ApplyResult) -> cstring ---

	// ---- debugging (strings valid until the next Z3 call) ----

	// An expression as text (SMT-LIB syntax).
	ast_to_string :: proc(ctx: Context, a: Ast) -> cstring ---
	// All values in a model as text.
	model_to_string :: proc(ctx: Context, m: Model) -> cstring ---
	// All assertions of a solver as text.
	solver_to_string :: proc(ctx: Context, s: Solver) -> cstring ---
}

// ---- variadic wrappers for the count+pointer procs ----

// args[0] + args[1] + ...
add :: proc(ctx: Context, args: ..Ast) -> Ast {return mk_add(
		ctx,
		c.uint(len(args)),
		raw_data(args),
	)}
// args[0] - args[1] - ...
sub :: proc(ctx: Context, args: ..Ast) -> Ast {return mk_sub(
		ctx,
		c.uint(len(args)),
		raw_data(args),
	)}
// args[0] * args[1] * ...
mul :: proc(ctx: Context, args: ..Ast) -> Ast {return mk_mul(
		ctx,
		c.uint(len(args)),
		raw_data(args),
	)}
// args[0] && args[1] && ...
and :: proc(ctx: Context, args: ..Ast) -> Ast {return mk_and(
		ctx,
		c.uint(len(args)),
		raw_data(args),
	)}
// args[0] || args[1] || ...
or :: proc(ctx: Context, args: ..Ast) -> Ast {return mk_or(ctx, c.uint(len(args)), raw_data(args))}
// All args have pairwise different values. (`distinct` is an Odin keyword.)
all_distinct :: proc(ctx: Context, args: ..Ast) -> Ast {return mk_distinct(
		ctx,
		c.uint(len(args)),
		raw_data(args),
	)}

// exists vars: body. vars are consts from mk_const.
exists :: proc(ctx: Context, body: Ast, vars: ..Ast) -> Ast {
	return mk_exists_const(ctx, 0, c.uint(len(vars)), raw_data(vars), 0, nil, body)
}
