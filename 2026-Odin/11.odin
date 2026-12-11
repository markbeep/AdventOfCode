package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:text/regex"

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

Interval :: struct {
	from, to: int,
}

interval_join :: proc(a, b: Interval) -> Maybe(Interval) {
	b_from_in_a := a.from <= b.from && b.from <= a.to
	b_to_in_a := a.from <= b.to && b.to <= a.to
	a_from_in_b := b.from <= a.from && a.from <= b.to
	a_to_in_b := b.from <= a.to && a.to <= b.to
	one_off := abs(a.to - b.from) == 1 || abs(a.from - b.to) == 1
	if b_from_in_a || b_to_in_a || a_from_in_b || a_to_in_b || one_off {
		return Interval{min(a.from, b.from), max(a.to, b.to)}
	}
	return nil
}

interval_insert :: proc(intvls: ^[dynamic]Interval, a: Interval) {
	for i in 0 ..< len(intvls) {
		if joined, ok := interval_join(intvls[i], a).?; ok {
			intvls[i] = joined
			return
		}
	}
	append(intvls, a)
}

interval_len :: proc(a: Interval) -> int {return a.to - a.from + 1}

solved11p2 :: proc(input: string) -> int {
	re_eq, _ := regex.create(`acc = (-?\w+) ([+-]) (-?\w+)(?: if acc ([<>]) (-?\w+))?`)
	capture := regex.preallocate_capture()
	defer regex.destroy_capture(capture)
	lines, _ := strings.split_lines(input)

	accs := make([dynamic]Interval)
	new_accs := make([dynamic]Interval)
	append(&accs, {2026, 2026})

	for i := len(lines) - 1; i >= 0; i -= 1 {
		line := lines[i]
		num, _ := regex.match_with_preallocated_capture(re_eq, line, &capture)

		summand: int
		if lhs, ok := strconv.parse_int(capture.groups[1], 10); ok do summand = -lhs
		if rhs, ok := strconv.parse_int(capture.groups[3], 10); ok do summand = -rhs

		has_condition := num == 6
		gt := false
		cond_value: int
		if has_condition {
			// if condition
			cond_value, _ = strconv.parse_int(capture.groups[5], 10)
			gt = capture.groups[4][0] == '>'
		}


		for acc, i in accs {
			x_from, x_to := acc.from + summand, acc.to + summand
			x := (capture.groups[2][0] == '-') ? Interval{-x_to, -x_from} : Interval{x_from, x_to}

			if has_condition {
				if gt {
					if cond_value < x.to {
						interval_insert(
							&new_accs,
							Interval{max(cond_value + 1, x.from), max(cond_value + 1, x.to)},
						)
					}
					if acc.from <= cond_value {
						interval_insert(
							&new_accs,
							Interval{min(acc.from, cond_value), min(acc.to, cond_value)},
						)
					}
				} else {
					if cond_value > x.from {
						interval_insert(
							&new_accs,
							Interval{min(cond_value - 1, x.from), min(cond_value - 1, x.to)},
						)
					}
					if acc.to >= cond_value {
						interval_insert(
							&new_accs,
							Interval{max(cond_value, acc.from), max(cond_value, acc.to)},
						)
					}
				}
			} else do interval_insert(&new_accs, x)
		}

		clear(&accs)
		accs, new_accs = new_accs, accs
	}

	c := 0
	for i in accs do c += interval_len(i)
	return c
}
