package main

import "core:fmt"
import "core:math"
import "core:strconv"
import "core:strings"
import "core:testing"

main :: proc() {
	ops := [?]Op {
		Nop{},
		Repl{0, 9},
		Apnd{5},
		Repl{1, 9},
		Oct{},
		Mult{7},
		Bksp{},
		Apnd{7},
		Mult{9},
		Div{3},
	}
	fmt.println(solved5p1(ops[:]))
}

Apnd :: struct {
	digit: int,
}

Mult :: struct {
	digit: int,
}

Div :: struct {
	digit: int,
}

Repl :: struct {
	from, to: u8,
}

Oct :: struct {}
Bksp :: struct {}
Nop :: struct {}

Op :: union {
	Apnd,
	Mult,
	Div,
	Repl,
	Oct,
	Bksp,
	Nop,
}

press :: proc(op: Op, v: int) -> int {
	buf: [4]u8

	switch o in op {
	case Apnd:
		return v == 0 ? o.digit : v * 10 + o.digit
	case Mult:
		return v * o.digit
	case Div:
		return v / o.digit
	case Repl:
		strconv.write_int(buf[:], i64(v), 10)
		for c, i in buf {
			if c - '0' == o.from do buf[i] = '0' + o.to
		}
		new, _ := strconv.parse_int(string(buf[:]), 10)
		return new
	case Oct:
		rem := v
		new := 0
		acc := 1
		for i := 0; rem > 0; i += 1 {
			new += acc * (rem % 8)
			acc *= 10
			rem /= 8
		}
		return new
	case Bksp:
		return v / 10
	case Nop:
		return v
	}
	return 0
}

solved5p1 :: proc(ops: []Op) -> int {
	visited: map[int]struct{}

	for a in ops {
		va := press(a, 0)
		for b in ops {
			vb := press(b, va)
			for c in ops {
				visited[press(c, vb)] = {}
			}
		}
	}

	c := 0
	for k in visited {
		c += k
	}
	return c
}

@(test)
test_day5 :: proc(t: ^testing.T) {
	testing.expect_value(t, press(Apnd{5}, 3), 35)
	testing.expect_value(t, press(Apnd{0}, 0), 0)
	testing.expect_value(t, press(Apnd{5}, 0), 5)
	testing.expect_value(t, press(Apnd{0}, 3), 30)

	testing.expect_value(t, press(Mult{0}, 3), 0)
	testing.expect_value(t, press(Mult{11}, 0), 0)
	testing.expect_value(t, press(Mult{11}, 123), 1353)

	testing.expect_value(t, press(Div{7}, 118), 16)

	testing.expect_value(t, press(Repl{1, 8}, 101), 808)
	testing.expect_value(t, press(Repl{0, 8}, 0), 8)
	testing.expect_value(t, press(Repl{5, 0}, 5055), 0)

	testing.expect_value(t, press(Oct{}, 123), 173)

	testing.expect_value(t, press(Bksp{}, 555), 55)
	testing.expect_value(t, press(Bksp{}, 0), 0)
	testing.expect_value(t, press(Bksp{}, 2), 0)
}
