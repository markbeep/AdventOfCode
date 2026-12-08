package main

import "core:fmt"
import "core:math"
import "core:os"
import "core:strconv"
import "core:strings"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/08.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}
	input := strings.trim_space(string(data))
	first, _ := strings.split_lines_iterator(&input)
	res, _ := strings.split(first, ": ")
	seed := res[1]
	second, _ := strings.split_lines_iterator(&input)
	res, _ = strings.split(second, ": ")
	start, _ := strconv.parse_int(res[1])
	third, _ := strings.split_lines_iterator(&input)
	res, _ = strings.split(third, ": ")
	length, _ := strconv.parse_int(res[1])

	fmt.printfln("p1: %s", build_string(seed, start, length))
	fmt.printfln("p2: %s", build_string(seed, start + 100000000000000, length))
}

build_string :: proc(seed: string, start, length: int) -> string {
	s := make([]u8, length)
	for i in 0 ..< length {
		s[i] = get_pos(seed, i + start - 1)
	}
	return string(s)
}

get_pos :: proc(seed: string, pos: int) -> u8 {
	offset := pos - len(seed)
	N := math.floor((math.sqrt(1 + 8 * f64(offset)) - 1) / 2) + 1
	append_count := (math.pow(N, 2) + N) / 2 // how many chars were appended up to step N

	start_batch := int(append_count - N)
	batch_index := offset - start_batch

	// index in seed
	last_possible_index := int(2 * (N - 1))
	i := last_possible_index - batch_index

	if i < len(seed) do return seed[i]
	else do return get_pos(seed, i)
}
