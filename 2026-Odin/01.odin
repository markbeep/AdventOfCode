package main

import "core:bufio"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:testing"
import "core:time"


main :: proc() {
	N := 10000
	start := time.tick_now()
	for i := 0; i < N; i += 1 {
		p1 := solve(true) or_else 0
		// fmt.printfln("d1p1 = %d", p1)
		p2 := solve(false) or_else 0
		// fmt.printfln("d1p2 = %d", p2)
	}
	fmt.println("passed:", time.tick_since(start) / time.Duration(N))
}

solve :: proc(p1: bool) -> (sol: u64, err: os.Error) {
	ID :: struct {
		val:   u64,
		count: u16,
	}
	t := [3]ID{}
	if !p1 {
		t[0].count, t[1].count, t[2].count = max(u16), max(u16), max(u16)
	}

	f := os.open("days/01.txt") or_return
	sc: bufio.Scanner
	bufio.scanner_init(&sc, os.to_stream(f))
	defer bufio.scanner_destroy(&sc)
	counts := make(map[u64]u16)
	defer delete(counts)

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
		if better(count, t[0].count) {
			t[2] = t[1]
			t[1] = t[0]
			t[0] = ID{val, count}
		} else if better(count, t[1].count) {
			t[2] = t[1]
			t[1] = ID{val, count}
		} else if better(count, t[2].count) {
			t[2] = ID{val, count}
		}
	}

	return t[0].val * t[1].val * t[2].val, nil
}

@(test)
test_correctness :: proc(t: ^testing.T) {
	testing.expect(t, (solve(true) or_else 0) == 145344468, "p1 expected 145344468")
	testing.expect(t, (solve(false) or_else 0) == 11290448, "p2 expected 11290448")
}
