package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:text/regex"
import "lib/z3"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/11.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}
	input := strings.trim_space(string(data))
	p1 := solved11p1(input)
	fmt.printfln("p1: %d", p1)

	p2 := solved11p2(input)
	fmt.printfln("p2: %d", p2)
}

solved11p1 :: proc(input: string) -> int {
	acc := 2026
	re_eq, _ := regex.create(`acc = (-?\w+) ([+-]) (-?\w+)(?: if acc ([<>]) (-?\w+))?`)
	capture := regex.preallocate_capture()
	defer regex.destroy_capture(capture)

	it := input
	for line in strings.split_lines_iterator(&it) {
		num, _ := regex.match_with_preallocated_capture(re_eq, line, &capture)
		if num == 6 {
			condition, _ := strconv.parse_int(capture.groups[5], 10)
			if capture.groups[4][0] == '<' {
				if acc >= condition do continue
			} else {
				if acc <= condition do continue
			}
		}
		first := strconv.parse_int(capture.groups[1], 10) or_else acc
		second := strconv.parse_int(capture.groups[3], 10) or_else acc
		if capture.groups[2][0] == '+' do acc = first + second
		else do acc = first - second
	}
	return acc
}

solved11p2 :: proc(input: string) -> int {
	re_eq, _ := regex.create(`acc = (-?\w+) ([+-]) (-?\w+)(?: if acc ([<>]) (-?\w+))?`)
	capture := regex.preallocate_capture()
	defer regex.destroy_capture(capture)

	ctx := z3.mk_context(z3.mk_config())
	I := z3.mk_int_sort(ctx)
	solver := z3.mk_solver(ctx)
	z3.solver_inc_ref(ctx, solver)

	acc_var := z3.mk_const(ctx, z3.mk_string_symbol(ctx, cstring("acc")), I)
	last_equation: Maybe(z3.Ast)

	it := input
	i := 0
	for line in strings.split_lines_iterator(&it) {
		num, _ := regex.match_with_preallocated_capture(re_eq, line, &capture)

		equation: z3.Ast
		lhs, rhs: z3.Ast

		last := last_equation.? or_else acc_var

		if first, ok := strconv.parse_int(capture.groups[1], 10); ok {
			lhs = z3.mk_int64(ctx, i64(first), I)
		} else {
			lhs = last
		}

		if second, ok := strconv.parse_int(capture.groups[3], 10); ok {
			rhs = z3.mk_int64(ctx, i64(second), I)
		} else {
			rhs = last
		}

		if capture.groups[2][0] == '+' do equation = z3.add(ctx, lhs, rhs)
		else do equation = z3.sub(ctx, lhs, rhs)

		if num == 6 {
			cond_val, _ := strconv.parse_int(capture.groups[5], 10)
			lhs_cond := z3.mk_int64(ctx, i64(cond_val), I)
			condition: z3.Ast
			if capture.groups[4][0] == '<' do condition = z3.mk_lt(ctx, last, lhs_cond)
			else do condition = z3.mk_gt(ctx, last, lhs_cond)
			equation = z3.mk_ite(ctx, condition, equation, last)
		}

		last_equation = equation
		i += 1
	}

	final_equation := z3.mk_eq(ctx, last_equation.?, z3.mk_int64(ctx, 2026, I))
	final_equation = z3.simplify(ctx, final_equation)
	z3.solver_assert(ctx, solver, final_equation)
	count := 0
	for {
		if valid := z3.solver_check(ctx, solver); valid == .True {
			model := z3.solver_get_model(ctx, solver)
			acc: z3.Ast
			z3.model_eval(ctx, model, acc_var, true, &acc)
			fmt.printfln("iter: %s", z3.get_numeral_string(ctx, acc))
			count += 1
			z3.solver_assert(ctx, solver, z3.mk_not(ctx, z3.mk_eq(ctx, acc_var, acc)))
		} else {
			fmt.printfln("p2: <no sol>")
			break
		}
	}

	return count
}
