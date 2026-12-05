package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:testing"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/05.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}
	input := strings.trim_space(string(data))

	ops := make([dynamic]Op)
	defer delete(ops)
	parse_input(input, &ops)

	fmt.println("p1:", solved5p1(ops[:]))
	fmt.println("p2:", solved5p2(ops[:]))
}

// odinfmt: disable
Apnd :: distinct int
Mult :: distinct int
Div :: distinct int
Repl :: struct {from, to: u8}
Oct :: struct {}
Op :: union {Apnd,Mult,Div,Repl,Oct}
// odinfmt: enable

parse_input :: proc(input: string, ops: ^[dynamic]Op) {
	it := input
	for op in strings.split_iterator(&it, " ") {
		if op[2] == '-' do append(ops, Repl{op[1] - '0', op[4] - '0'})
		else if op[1] == '*' do append(ops, Mult(int(op[2] - '0')))
		else if op[1] == '/' do append(ops, Div(int(op[2] - '0')))
		else if op[1] == 'o' do append(ops, Oct{})
		else if op[1] == 'b' do append(ops, Div(10))
		else do append(ops, Apnd(int(op[1] - '0')))
	}
	append(ops, nil)
}

press :: proc(op: Op, v: int) -> int {
	switch o in op {
	case Apnd:
		return v * 10 + int(o)
	case Mult:
		return v * int(o)
	case Div:
		return v / int(o)
	case Repl:
		buf: [4]u8
		strconv.write_int(buf[:], i64(v), 10)
		for &c in buf {
			if c - '0' == o.from do c = '0' + o.to
		}
		new, _ := strconv.parse_int(string(buf[:]), 10)
		return new
	case Oct:
		rem, new, acc := v, 0, 1
		for 0 < rem {
			new += acc * (rem % 8)
			acc *= 10
			rem /= 8
		}
		return new
	case:
		return v // nil/nop handle
	}
}

solved5p1 :: proc(ops: []Op) -> int {
	visited: map[int]struct{}
	defer delete(visited)

	for a in ops {
		va := press(a, 0)
		for b in ops {
			vb := press(b, va)
			for c in ops do visited[press(c, vb)] = {}
		}
	}

	c := 0
	for k in visited do c += k
	return c
}

solved5p2 :: proc(ops: []Op) -> int {
	visited: map[int]struct{}
	defer delete(visited)
	work_queue := make([dynamic]int)
	defer delete(work_queue)
	append(&work_queue, 0)

	for len(work_queue) > 0 {
		v := pop(&work_queue)
		for op in ops {
			val := press(op, v)
			if val > 9999 do continue
			if _, v, inserted, _ := map_entry(&visited, val); inserted {
				append(&work_queue, val)
			}
		}
	}

	c := 0
	for k in visited do c += k
	return c
}

@(test)
test_day5 :: proc(t: ^testing.T) {
	testing.expect_value(t, press(Apnd(5), 3), 35)
	testing.expect_value(t, press(Apnd(0), 0), 0)
	testing.expect_value(t, press(Apnd(5), 0), 5)
	testing.expect_value(t, press(Apnd(0), 3), 30)

	testing.expect_value(t, press(Mult(0), 3), 0)
	testing.expect_value(t, press(Mult(11), 0), 0)
	testing.expect_value(t, press(Mult(11), 123), 1353)

	testing.expect_value(t, press(Div(7), 118), 16)

	testing.expect_value(t, press(Repl{1, 8}, 101), 808)
	testing.expect_value(t, press(Repl{0, 8}, 0), 8)
	testing.expect_value(t, press(Repl{5, 0}, 5055), 0)

	testing.expect_value(t, press(Oct{}, 123), 173)

	ops := make([dynamic]Op)
	defer delete(ops)
	parse_input("[0->9] [5] [1->9] [oct] [*7] [bksp] [7] [*9] [/3]", &ops)

	testing.expect_value(t, solved5p1(ops[:]), 26802)
	testing.expect_value(t, solved5p2(ops[:]), 38501760)
}
