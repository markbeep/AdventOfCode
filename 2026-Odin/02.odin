package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:testing"

main :: proc() {
	data, err := os.read_entire_file("days/02.txt", context.allocator)
	if err != nil {
		fmt.printf("failed to read file: %s", err)
		return
	}
	defer delete(data, context.allocator)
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
	pos := current % 6
	if next <= pos {
		return 6 + next - pos
	} else {
		return next - pos
	}
}

solve1 :: proc(input: string) -> (distance: int) {
	for c in input {
		distance += next_step(distance, c)
	}
	return distance
}

solve2 :: proc(input: string) -> (distance: int) {
	count := make(map[rune]int)
	defer delete(count)
	for c in input {count[c] += 1}

	for c in "rvbgyo" {
		distance += ((count[c] or_continue) - 1) * 6
		distance += next_step(distance, c)
	}
	return distance
}

@(test)
test_day2 :: proc(t: ^testing.T) {
	data, err := os.read_entire_file("days/02.txt", context.allocator)
	testing.expect(t, err == nil, "expected no error reading 02.txt")
	defer delete(data, context.allocator)
	it := strings.trim_space(string(data))

	testing.expect(t, solve1(it) == 3582, "p1 expected 3582")

	testing.expect(t, solve2(it) == 5695, "p2 expected 5695")
	testing.expect(t, solve2("rybryb") == 32, "p2: rybryb expected 32")
	testing.expect(t, solve2("vrvbvg") == 33, "p2: vrvbvg expected 33")
	testing.expect(t, solve2("groovyyoyo") == 55, "p2: groovyyoyo expected 55")
	testing.expect(t, solve2("roygbvroygbvroygbv") == 103, "p2: roygbvroygbvroygbv expected 103")
}
