package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:testing"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/04.txt"
	data, err := os.read_entire_file(path, context.allocator)
	if err != nil {
		fmt.printf("failed to read file: %v", err)
		return
	}

	c := 0
	trimmed := strings.trim_space(string(data))
	it := trimmed
	for line in strings.split_lines_iterator(&it) {
		c += comp_line(line)
	}

	fmt.println("p1:", c)
	// one_line, _ := strings.replace_all(trimmed, "\n", "")
	// fmt.println("p2:", comp_line(one_line))
}

fits :: proc(input: []u8, sub: []u8) -> bool {
	for offset := 0; offset < len(sub); offset += 1 {
		match := true
		for i := 0; i < len(input); i += 1 {
			a := input[i]
			b := sub[(i + offset) % len(sub)]

			if a == '?' && b == '?' do continue
			if a == '?' {
				input[i] = b
				continue
			}
			if b == '?' {
				sub[(i + offset) % len(sub)] = a
				continue
			}
			if a != b {
				match = false
				break
			}
		}
		if match do return true
	}
	return false
}

comp_line :: proc(line: string) -> int {
	has_char := false
	for c in line {
		if c != '?' {
			has_char = true
			break
		}
	}
	if !has_char do return 1

	mn := len(line)
	for i := 0; i < len(line); i += 1 {
		for l := 1; l < len(line) - i + 1; l += 1 {
			sub := make([]u8, l)
			copy(sub, line[i:i + l])
			defer delete(sub)
			line_buf := make([]u8, len(line))
			copy(line_buf, line)
			defer delete(line_buf)

			if fits(line_buf, sub) do mn = min(mn, l)
		}
	}
	return mn
}


@(test)
test_day4 :: proc(t: ^testing.T) {
	testing.expect_value(t, comp_line("????????"), 1)
	testing.expect_value(t, comp_line("rgbrgbrgbr"), 3)
	testing.expect_value(t, comp_line("rgby"), 4)
	testing.expect_value(t, comp_line("?rv"), 2)
	testing.expect_value(t, comp_line("ooovoovy"), 8)
	testing.expect_value(t, comp_line("o??v???y"), 5)
}
