package main

import "core:fmt"
import "core:os"
import "core:strings"

// odinfmt: disable
@(rodata)
IDX := [256]int{'r' = 0, 'o' = 1, 'y' = 2, 'g' = 3, 'b' = 4, 'v' = 5}
// odinfmt: enable

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/02.txt"
	data, err := os.read_entire_file(path, context.allocator)
	if err != nil {
		fmt.printf("failed to read file: %v", err)
		return
	}
	defer delete(data)

	p1, p2 := 0, 0
	count := [256]int{}
	for c in strings.trim_space(string(data)) {
		p1 += next_step(p1, c)
		count[c] += 1
	}
	for c in "rvbgyo" {
		if count[c] == 0 {continue}
		p2 += next_step(p2, c)
		p2 += (count[c] - 1) * 6
	}

	fmt.printfln("p1: %d\np2: %d", p1, p2)
}

next_step :: proc(current: int, token: rune) -> int {
	pos := (IDX[token] - current) %% 6
	return pos == 0 ? 6 : pos
}
