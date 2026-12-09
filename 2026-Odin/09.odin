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
	solved9p2(input)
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

fill :: proc(board: Board, abort_early: bool = false) -> (ok: bool) {
	changes := 0
	for {
		changes = 0
		for y in 0 ..< board.nrows {
			for x in 0 ..< board.ncols {
				old := get_c(board, y, x)
				if old != '.' do continue

				nw := get_trace(board, y, x)
				if abort_early && nw == '#' do return false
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

	return true
}

solved9p1 :: proc(input: string) {
	data := make([]u8, len(input))
	copy(data, input)
	ncols, nrows := 140, 140
	board := Board{data, ncols, nrows}


	fill(board)
	fmt.printfln("p1: %d", estimate(board))
}

solved9p2 :: proc(input: string) {
	data := make([]u8, len(input))
	copy(data, input)
	ncols, nrows := 140, 140
	board := Board{data, ncols, nrows}

	full := try(board)
	if b, ok := full.?; ok {
		fmt.printfln("p2: %d", estimate(b))
	} else {
		fmt.println("p1: <no sol>")
	}
}

get_cans :: proc(board: Board, y, x: int) -> (can_l: bool, can_r: bool, can_t: bool, can_b: bool) {
	if x > 0 {
		left := get_c(board, y, x - 1)
		can_l = left == '.' || left == '-' || left == 'F' || left == 'L'
	}
	if x < board.ncols - 1 {
		right := get_c(board, y, x + 1)
		can_r = right == '.' || right == '-' || right == '7' || right == 'J'
	}
	if y > 0 {
		top := get_c(board, y - 1, x)
		can_t = top == '.' || top == '|' || top == 'F' || top == '7'
	}
	if y < board.nrows - 1 {
		bot := get_c(board, y + 1, x)
		can_b = bot == '.' || bot == '|' || bot == 'L' || bot == 'J'
	}
	return
}

get_hass :: proc(board: Board, y, x: int) -> (has_l: bool, has_r: bool, has_t: bool, has_b: bool) {
	if x > 0 {
		left := get_c(board, y, x - 1)
		has_l = left == '-' || left == 'F' || left == 'L'
	}
	if x < board.ncols - 1 {
		right := get_c(board, y, x + 1)
		has_r = right == '-' || right == '7' || right == 'J'
	}
	if y > 0 {
		top := get_c(board, y - 1, x)
		has_t = top == '|' || top == 'F' || top == '7'
	}
	if y < board.nrows - 1 {
		bot := get_c(board, y + 1, x)
		has_b = bot == '|' || bot == 'L' || bot == 'J'
	}
	return
}

copy_board :: proc(src: Board) -> Board {
	dst := Board{make([]u8, len(src.data)), src.ncols, src.nrows}
	copy(dst.data, src.data)
	return dst
}

try :: proc(board: Board) -> Maybe(Board) {
	if !is_single(board) do return nil

	dot_x, dot_y := -1, -1
	mn := max(int)
	outer: for y in 0 ..< board.nrows {
		for x in 0 ..< board.ncols {
			if get_c(board, y, x) == '.' {
				// a, b, c, d := get_cans(board, dot_y, dot_x)
				// cans := int(a) + int(b) + int(c) + int(d)
				// if cans == 2
				dot_x = x
				dot_y = y
				break outer
			}
		}
	}
	if dot_x == -1 do return board

	can_l, can_r, can_t, can_b := get_cans(board, dot_y, dot_x)
	has_l, has_r, has_t, has_b := get_hass(board, dot_y, dot_x)

	cans := int(can_l) + int(can_r) + int(can_t) + int(can_b)
	hass := int(has_l) + int(has_r) + int(has_t) + int(has_b)
	if hass <= 1 && cans <= 1 do return nil
	if hass > 2 do return nil

	if can_l && can_r && !has_t && !has_b {
		cpy := copy_board(board)
		set_c(cpy, dot_y, dot_x, '-')
		if fill(cpy, true) {
			if b, ok := try(cpy).?; ok {
				return b
			}
			delete(cpy.data)
		}
	}
	if can_l && can_t && !has_r && !has_b {
		cpy := copy_board(board)
		set_c(cpy, dot_y, dot_x, 'J')
		if fill(cpy, true) {
			if b, ok := try(cpy).?; ok {
				return b
			}
			delete(cpy.data)
		}
	}
	if can_l && can_b && !has_t && !has_r {
		cpy := copy_board(board)
		set_c(cpy, dot_y, dot_x, '7')
		if fill(cpy, true) {
			if b, ok := try(cpy).?; ok {
				return b
			}
			delete(cpy.data)
		}
	}
	if can_t && can_b && !has_l && !has_r {
		cpy := copy_board(board)
		set_c(cpy, dot_y, dot_x, '|')
		if fill(cpy, true) {
			if b, ok := try(cpy).?; ok {
				return b
			}
			delete(cpy.data)
		}
	}
	if can_t && can_r && !has_l && !has_b {
		cpy := copy_board(board)
		set_c(cpy, dot_y, dot_x, 'L')
		if fill(cpy, true) {
			if b, ok := try(cpy).?; ok {
				return b
			}
			delete(cpy.data)
		}
	}
	if can_b && can_r && !has_l && !has_t {
		cpy := copy_board(board)
		set_c(cpy, dot_y, dot_x, 'F')
		if fill(cpy, true) {
			if b, ok := try(cpy).?; ok {
				return b
			}
			delete(cpy.data)
		}
	}

	return nil
}

Coord :: struct {
	x, y: int,
}

// bfs to see if everything is connected
is_single :: proc(board: Board) -> bool {
	vis := make(map[Coord]struct{})
	defer delete(vis)
	q := make([dynamic]Coord)
	defer delete(q)

	total_size := 0
	for y in 0 ..< board.nrows {
		for x in 0 ..< board.ncols {
			c := get_c(board, y, x)
			if c != '#' && c != '.' do total_size += 1
		}
	}

	for y in 0 ..< board.nrows {
		bfs: for x in 0 ..< board.ncols {
			if _, visited := vis[Coord{x, y}]; visited do continue
			c := get_c(board, y, x)
			if c == '#' || c == '.' do continue

			// perform full BFS to see if its a closed loop
			clear(&q)
			append(&q, Coord{x, y})
			open := false

			for len(q) > 0 {
				cur := pop(&q)
				if cur.x < 0 || cur.x >= board.ncols || cur.y < 0 || cur.y >= board.nrows do continue
				if _, visited := vis[cur]; visited do continue
				c := get_c(board, cur.y, cur.x)
				if c == '#' do continue
				if c == '.' {
					open = true
					continue
				}

				vis[cur] = {}

				switch c {
				case '|':
					append(&q, {cur.x, cur.y - 1})
					append(&q, {cur.x, cur.y + 1})
				case '-':
					append(&q, {cur.x + 1, cur.y})
					append(&q, {cur.x - 1, cur.y})
				case 'F':
					append(&q, {cur.x + 1, cur.y})
					append(&q, {cur.x, cur.y + 1})
				case '7':
					append(&q, {cur.x - 1, cur.y})
					append(&q, {cur.x, cur.y + 1})
				case 'L':
					append(&q, {cur.x, cur.y - 1})
					append(&q, {cur.x + 1, cur.y})
				case 'J':
					append(&q, {cur.x, cur.y - 1})
					append(&q, {cur.x - 1, cur.y})
				}
			}

			if !open && len(vis) < total_size {
				return false
			}
		}
	}

	return true
}
