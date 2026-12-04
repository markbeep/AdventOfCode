package main

import "core:fmt"
import "core:testing"

main :: proc() {
	fmt.println("p1:", brute("o??v???y"))
}

comp_line :: proc(line: []u8) -> int {
	N := len(line)
	i, l := 1, 1
	for {
		matches := true
		// for k := 0; k < i
		if line[i] == line[(i - l)] {
			i += 1
		} else if i - l == 0 {
			l += 1
			i += 1
		} else {
			l += 1
		}
		if i >= N {
			break
		}
		// fmt.printfln(
		// 	"%s(%c)%s[%c]%s (len=%d)",
		// 	line[:i - l],
		// 	line[i - l],
		// 	line[i - l + 1:i],
		// 	line[i],
		// 	line[i + 1:],
		// 	l,
		// )
	}
	return l
}

ALL_COLORS := "roygbv"

brute :: proc(line: string) -> int {
	used: [256]bool
	ill := 0
	for c in line {
		if c != '?' do used[c] = true
		else do ill += 1
	}
	colors := make([dynamic]u8, 0, 6)
	defer delete(colors)
	for c in transmute([]u8)ALL_COLORS {
		if used[c] do append(&colors, c)
	}
	if len(colors) == 0 {return 1}


	it, _ := make_multiset_iterator(len(colors), ill)
	defer destroy_multiset_iterator(&it)

	mn := max(int)
	buf := make([]u8, len(line))
	defer delete(buf)

	for combine(&it) {
		q_idx := 0
		for c, i in line {
			if line[i] == '?' {
				buf[i] = colors[it.idx[q_idx]]
				q_idx += 1
			} else {
				buf[i] = line[i]
			}
		}
		res := comp_line(buf)
		fmt.println(string(buf), "res=", res)
		mn = min(mn, res)
	}

	return mn
}

@(test)
test_day4 :: proc(t: ^testing.T) {
	testing.expect_value(t, brute("????????"), 1)
	testing.expect_value(t, brute("rgbrgbrgbr"), 3)
	testing.expect_value(t, brute("rgby"), 4)
	testing.expect_value(t, brute("?rv"), 2)
	testing.expect_value(t, brute("ooovoovy"), 8)
	testing.expect_value(t, brute("o??v???y"), 5)
}
