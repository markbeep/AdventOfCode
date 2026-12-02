package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:testing"

main :: proc() {
	data, err := os.read_entire_file("days/02.txt", context.allocator)
	if err != nil {
		fmt.printf("failed to read file: %v", err)
		return
	}
	defer delete(data)
	it := strings.trim_space(string(data))

	fmt.println("p1", solve1(it))
	fmt.println("p2", solve2(it))
}

next_step :: proc(current: int, token: rune) -> int {
	next: int
	switch token {
	case 'r':
		next = 0
	case 'o':
		next = 1
	case 'y':
		next = 2
	case 'g':
		next = 3
	case 'b':
		next = 4
	case 'v':
		next = 5
	}
	pos := (next - current) %% 6
	return pos == 0 ? 6 : pos
}

solve1 :: proc(input: string) -> (distance: int) {
	for c in input {
		distance += next_step(distance, c)
	}
	return
}

solve2 :: proc(input: string) -> (distance: int) {
	count := make(map[rune]int)
	defer delete(count)
	for c in input {count[c] += 1}

	for c in "rvbgyo" {
		distance += ((count[c] or_continue) - 1) * 6
		distance += next_step(distance, c)
	}
	return
}

@(test)
test_day2 :: proc(t: ^testing.T) {
	data, err := os.read_entire_file("days/02.txt", context.allocator)
	if !testing.expect_value(t, err, nil) {
		return
	}
	defer delete(data, context.allocator)
	it := strings.trim_space(string(data))

	// p1
	testing.expect_value(t, solve1(it), 3582)
	testing.expect_value(t, solve1("obbvb"), 16)
	testing.expect_value(t, solve1("roygbv"), 11)
	testing.expect_value(t, solve1("vbgyor"), 30)
	testing.expect_value(t, solve1("vvvvvv"), 35)
	// p2
	testing.expect_value(t, solve2(it), 5695)
	testing.expect_value(t, solve2("rybryb"), 32)
	testing.expect_value(t, solve2("vrvbvg"), 33)
	testing.expect_value(t, solve2("groovyyoyo"), 55)
	testing.expect_value(t, solve2("roygbvroygbvroygbv"), 103)
}
