package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:testing"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/05.txt"
	data, err := os.read_entire_file(path, context.allocator)
	if err != nil {
		fmt.printf("failed to read file: %v", err)
		return
	}

	ops := make([dynamic]Op)
	defer delete(ops)
	append(&ops, Nop{})

	input := strings.trim_space(string(data))
	parse_input(input, &ops)

	fmt.println("p1:", solved5p1(ops[:]))
	fmt.println("p2:", solved5p2(ops[:]))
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

parse_input :: proc(input: string, ops: ^[dynamic]Op) {
	it := input
	for op in strings.split_iterator(&it, " ") {
		if op[2] == '-' do append(ops, Repl{op[1] - '0', op[4] - '0'})
		else if op[1] == '*' do append(ops, Mult{int(op[2] - '0')})
		else if op[1] == '/' do append(ops, Div{int(op[2] - '0')})
		else if op[1] == 'o' do append(ops, Oct{})
		else if op[1] == 'b' do append(ops, Bksp{})
		else do append(ops, Apnd{int(op[1] - '0')})
	}
}

press :: proc(op: Op, v: int) -> int {

	switch o in op {
	case Apnd:
		return v == 0 ? o.digit : v * 10 + o.digit
	case Mult:
		return v * o.digit
	case Div:
		return v / o.digit
	case Repl:
		buf: [4]u8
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
	defer delete(visited)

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

solved5p2 :: proc(ops: []Op) -> int {
	visited: map[int]struct{}
	defer delete(visited)
	visited[0] = {}

	prev := 0
	for {
		for v in visited {
			for op in ops {
				val := press(op, v)
				if val > 9999 do continue
				visited[val] = {}
			}
		}
		if x := len(visited); x == prev do break
		else do prev = x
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

	ops := make([dynamic]Op)
	defer delete(ops)
	append(&ops, Nop{})
	parse_input("[0->9] [5] [1->9] [oct] [*7] [bksp] [7] [*9] [/3]", &ops)

	testing.expect_value(t, solved5p1(ops[:]), 26802)
	testing.expect_value(t, solved5p2(ops[:]), 38501760)
}
