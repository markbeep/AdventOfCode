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

solved11p2 :: proc(input: string) -> int {
	re_eq, _ := regex.create(`acc = (-?\w+) ([+-]) (-?\w+)(?: if acc ([<>]) (-?\w+))?`)
	capture := regex.preallocate_capture()
	defer regex.destroy_capture(capture)

	lines, _ := strings.split_lines(input)

	accs := make(map[int]struct{})
	accs[2026] = {}

	for i := len(lines) - 1; i >= 0; i -= 1 {
		fmt.println("line:", i, len(accs))
		line := lines[i]
		num, _ := regex.match_with_preallocated_capture(re_eq, line, &capture)

		summand: int
		if lhs, ok := strconv.parse_int(capture.groups[1], 10); ok do summand = -lhs
		if rhs, ok := strconv.parse_int(capture.groups[3], 10); ok do summand = -rhs

		// fmt.printfln("%s | sum=%d", line, summand)

		has_condition := num == 6
		gt := false
		cond_value: int
		if has_condition {
			// if condition
			cond_value, _ = strconv.parse_int(capture.groups[5], 10)
			gt = capture.groups[4][0] == '>'
		}

		new_accs := make(map[int]struct{}, len(accs))
		for acc in accs {
			x := acc + summand
			if capture.groups[2][0] == '-' do x = -x
			if has_condition {
				// fmt.printfln("cond=%v | %d %c %d", has_condition, x)
				if gt {
					if x > cond_value do new_accs[x] = {}
					if acc <= cond_value do new_accs[acc] = {}
				} else {
					if x < cond_value do new_accs[x] = {}
					if acc >= cond_value do new_accs[acc] = {}
				}
			} else do new_accs[x] = {}
		}
		delete(accs)
		accs = new_accs
	}

	return len(accs)
}
