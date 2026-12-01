package main

import "core:bufio"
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
	ID :: struct {
		val:   u64,
		count: u16,
	}
	t1, t2, t3 := ID{}, ID{}, ID{}
	if !p1 {
		t1.count, t2.count, t3.count = max(u16), max(u16), max(u16)
	}

	f := os.open("days/01.txt") or_return
	sc: bufio.Scanner
	bufio.scanner_init(&sc, os.to_stream(f))
	counts := make(map[u64]u16)

	for bufio.scan(&sc) {
		line := bufio.scanner_text(&sc)
		trimmed := strings.trim_space(line)
		if len(trimmed) == 0 {
			continue
		}
		val := strconv.parse_u64(trimmed) or_continue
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
