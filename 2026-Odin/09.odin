package main

import "core:fmt"
import "core:os"
import "core:strings"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/09.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}
	input := strings.trim_space(string(data))

	solved9p1(input)
}

Board :: struct {
	data:         []u8,
	ncols, nrows: int,
}

get_c :: proc(board: Board, y, x: int) -> u8 {
	return board.data[y * (board.ncols + 1) + x]
}

set_c :: proc(board: Board, y, x: int, c: u8) {
	board.data[y * (board.ncols + 1) + x] = c
}

get_trace :: proc(board: Board, y, x: int) -> u8 {
	can_l, can_r, can_t, can_b := false, false, false, false
	has_l, has_r, has_t, has_b := false, false, false, false
	if x > 0 {
		left := get_c(board, y, x - 1)
		can_l = left == '.' || left == '-' || left == 'F' || left == 'L'
		has_l = left == '-' || left == 'F' || left == 'L'
	}
	if x < board.ncols - 1 {
		right := get_c(board, y, x + 1)
		can_r = right == '.' || right == '-' || right == '7' || right == 'J'
		has_r = right == '-' || right == '7' || right == 'J'
	}
	if y > 0 {
		top := get_c(board, y - 1, x)
		can_t = top == '.' || top == '|' || top == 'F' || top == '7'
		has_t = top == '|' || top == 'F' || top == '7'
	}
	if y < board.nrows - 1 {
		bot := get_c(board, y + 1, x)
		can_b = bot == '.' || bot == '|' || bot == 'L' || bot == 'J'
		has_b = bot == '|' || bot == 'L' || bot == 'J'
	}

	cans := int(can_l) + int(can_r) + int(can_t) + int(can_b)
	hass := int(has_l) + int(has_r) + int(has_t) + int(has_b)

	// fmt.println("trace:", can_l, can_r, can_t, can_b)
	// fmt.println("hass:", has_l, has_r, has_t, has_b)

	if hass == 2 {
		if has_l && has_r do return '-'
		if has_l && has_t do return 'J'
		if has_l && has_b do return '7'
		if has_t && has_b do return '|'
		if has_t && has_r do return 'L'
		if has_b && has_r do return 'F'
	}

	if cans <= 1 do return '#'
	if cans >= 3 do return '.'

	if can_l && can_r do return '-'
	if can_l && can_t do return 'J'
	if can_l && can_b do return '7'
	if can_t && can_b do return '|'
	if can_t && can_r do return 'L'
	if can_b && can_r do return 'F'

	panic("missed a case")
}

estimate :: proc(board: Board) -> int {
	est := 0
	for y in 0 ..< board.nrows {
		for x in 0 ..< board.ncols {
			fact := 1 + y + x * 1000
			switch get_c(board, y, x) {
			case '|':
				est += 2 * fact
			case '-':
				est += 3 * fact
			case 'F':
				est += 5 * fact
			case '7':
				est += 7 * fact
			case 'L':
				est += 11 * fact
			case 'J':
				est += 13 * fact
			}
		}
	}
	return est
}

solved9p1 :: proc(input: string) {
	data := make([]u8, len(input))
	copy(data, input)
	ncols, nrows := 140, 140
	board := Board{data, ncols, nrows}

	changes := 0
	for {
		changes = 0
		for y in 0 ..< nrows {
			for x in 0 ..< ncols {
				old := get_c(board, y, x)
				if old != '.' do continue

				nw := get_trace(board, y, x)
				if nw != old {
					changes += 1
					set_c(board, y, x, nw)
				}
			}
		}

		if changes == 0 {
			break
		}
	}

	fmt.printfln("%s", board.data)
	fmt.printfln("p1: %d", estimate(board))

	count := 0
	for c in board.data {
		if c == '.' do count += 1
	}
	fmt.println("total", count)
}
