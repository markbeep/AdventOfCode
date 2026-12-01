package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"


main :: proc() {
	p1 := solve(true) or_else 0
	fmt.printfln("d1p1 = %d", p1)
	p2 := solve(false) or_else 0
	fmt.printfln("d1p2 = %d", p2)
}

solve :: proc(p1: bool) -> (sol: u64, err: os.Error) {
	data := os.read_entire_file_from_path("days/01.txt", context.allocator) or_return
	counts := make(map[u64]u16)

	ID :: struct {
		val:   u64,
		count: u16,
	}
	t1, t2, t3 := ID{}, ID{}, ID{}
	if !p1 {
		t1.count = max(u16)
		t2.count = max(u16)
		t3.count = max(u16)
	}

	it := string(data)
	for line in strings.split_lines_iterator(&it) {
		trimmed := strings.trim_space(line)
		if len(trimmed) == 0 {
			continue
		}
		val, ok := strconv.parse_u64(trimmed)
		if !ok {
			continue
		}
		counts[val] += 1
	}

	better := p1 ? proc(a, b: u16) -> bool {return a > b} : proc(a, b: u16) -> bool {return a < b}
	for val, count in counts {
		if better(count, t1.count) {
			t3 = t2
			t2 = t1
			t1 = ID{val, count}
		} else if better(count, t2.count) {
			t3 = t2
			t2 = ID{val, count}
		} else if better(count, t3.count) {
			t3 = ID{val, count}
		}
	}


	return t1.val * t2.val * t3.val, nil
}
