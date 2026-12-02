package main

import "core:bufio"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:testing"


main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/01.txt"
	p1, p2, err := solved1(path)
	if err != nil {
		fmt.printfln("failed to solve: %v", err)
	}
	fmt.printfln("p1: %d\np2: %d", p1, p2)
}

solved1 :: proc(path: string) -> (sol1: int, sol2: int, err: os.Error) {
	ID :: struct {
		val:   int,
		count: int,
	}

	o0, o1, o2 := ID{}, ID{}, ID{}
	t0, t1, t2 := ID {
			count = max(int),
		}, ID {
			count = max(int),
		}, ID {
			count = max(int),
		}

	f := os.open(path) or_return
	sc: bufio.Scanner
	bufio.scanner_init(&sc, os.to_stream(f))
	defer bufio.scanner_destroy(&sc)
	counts := make(map[int]int)
	defer delete(counts)

	for bufio.scan(&sc) {
		line := bufio.scanner_text(&sc)
		trimmed := strings.trim_space(line)
		if len(trimmed) == 0 {
			continue
		}
		val := strconv.parse_int(trimmed) or_continue
		counts[val] += 1
	}

	for val, count in counts {
		// p1
		if count > o0.count {
			o2 = o1
			o1 = o0
			o0 = ID{val, count}
		} else if count > o1.count {
			o2 = o1
			o1 = ID{val, count}
		} else if count > o2.count {
			o2 = ID{val, count}
		}
		// p2
		if count < t0.count {
			t2 = t1
			t1 = t0
			t0 = ID{val, count}
		} else if count < t1.count {
			t2 = t1
			t1 = ID{val, count}
		} else if count < t2.count {
			t2 = ID{val, count}
		}
	}

	p1 := o0.val * o1.val * o2.val
	p2 := t0.val * t1.val * t2.val
	return p1, p2, nil
}

@(test)
test_day1 :: proc(t: ^testing.T) {
	p1, p2, err := solved1("days/01.txt")
	if !testing.expect_value(t, err, nil) {
		return
	}
	testing.expect_value(t, p1, 145344468)
	testing.expect_value(t, p2, 11290448)
}
