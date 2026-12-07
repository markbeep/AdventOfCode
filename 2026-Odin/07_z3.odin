package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:text/regex"
import "lib/z3"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/07.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}
	input := strings.trim_space(string(data))
	solved7(input)
}

solved7 :: proc(input: string) {
	re_coord, _ := regex.create(`(\w+) is at (\d+),(\d+)`)
	re_relative, _ := regex.create(`(\w+) is ([+-]\d+),([+-]\d+) from (\w+)`)
	re_between, _ := regex.create(`(\w+) is between (\w+) and (\w+)`)


	ctx := z3.mk_context(z3.mk_config())
	I := z3.mk_real_sort(ctx)
	TWO := z3.mk_int64(ctx, 2, I)
	solver := z3.mk_solver(ctx)
	Vars :: struct {
		x, y: z3.Ast,
	}
	vars := make(map[string]Vars)

	get_var :: proc(
		ctx: z3.Context,
		vars: ^map[string]Vars,
		int_sort: z3.Sort,
		name: string,
	) -> Vars {
		if v, ok := vars[name]; ok do return v
		v := Vars {
			z3.mk_const(ctx, z3.mk_string_symbol(ctx, fmt.ctprintf("%s_x", name)), int_sort),
			z3.mk_const(ctx, z3.mk_string_symbol(ctx, fmt.ctprintf("%s_y", name)), int_sort),
		}
		vars[name] = v
		return v
	}

	capture := regex.preallocate_capture()
	succ := false
	it := input
	for l in strings.split_lines_iterator(&it) {
		if _, succ = regex.match(re_coord, l, &capture); succ {
			x, _ := strconv.parse_int(capture.groups[2])
			y, _ := strconv.parse_int(capture.groups[3])
			// A = x
			A := get_var(ctx, &vars, I, capture.groups[1])
			z3.solver_assert(ctx, solver, z3.mk_eq(ctx, A.x, z3.mk_int64(ctx, i64(x), I)))
			z3.solver_assert(ctx, solver, z3.mk_eq(ctx, A.y, z3.mk_int64(ctx, i64(y), I)))
		} else if _, succ = regex.match(re_relative, l, &capture); succ {
			dx, _ := strconv.parse_int(capture.groups[2])
			dy, _ := strconv.parse_int(capture.groups[3])
			// A = B + dx
			A := get_var(ctx, &vars, I, capture.groups[1])
			B := get_var(ctx, &vars, I, capture.groups[4])
			eq_x := z3.mk_eq(ctx, A.x, z3.add(ctx, B.x, z3.mk_int64(ctx, i64(dx), I)))
			eq_y := z3.mk_eq(ctx, A.y, z3.add(ctx, B.y, z3.mk_int64(ctx, i64(dy), I)))
			z3.solver_assert(ctx, solver, eq_x)
			z3.solver_assert(ctx, solver, eq_y)
		} else if _, succ = regex.match(re_between, l, &capture); succ {
			// 2M = A + B
			M := get_var(ctx, &vars, I, capture.groups[1])
			A := get_var(ctx, &vars, I, capture.groups[2])
			B := get_var(ctx, &vars, I, capture.groups[3])
			M2_x := z3.mul(ctx, M.x, TWO)
			M2_y := z3.mul(ctx, M.y, TWO)
			z3.solver_assert(ctx, solver, z3.mk_eq(ctx, M2_x, z3.add(ctx, A.x, B.x)))
			z3.solver_assert(ctx, solver, z3.mk_eq(ctx, M2_y, z3.add(ctx, A.y, B.y)))
		}
	}

	if valid := z3.solver_check(ctx, solver); valid == .True {
		SHOVEL := vars["SHOVEL"]
		model := z3.solver_get_model(ctx, solver)
		rx, ry: z3.Ast
		z3.model_eval(ctx, model, SHOVEL.x, true, &rx)
		z3.model_eval(ctx, model, SHOVEL.y, true, &ry)
		fmt.printf("p1: %s,", z3.get_numeral_string(ctx, rx))
		fmt.printfln("%s", z3.get_numeral_string(ctx, ry))

		X := vars["X"]
		z3.model_eval(ctx, model, X.x, true, &rx)
		z3.model_eval(ctx, model, X.y, true, &ry)
		fmt.printf("p2: %s,", z3.get_numeral_string(ctx, rx))
		fmt.printfln("%s", z3.get_numeral_string(ctx, ry))
	} else {
		fmt.println("invalid: failed to find solution")
	}
}
