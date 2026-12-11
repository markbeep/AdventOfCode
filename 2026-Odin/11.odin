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
