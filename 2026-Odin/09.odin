package main

import "core:fmt"
import "core:os"
import "core:strings"
import "lib/draw"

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

solved9p1 :: proc(input: string) {
	n := strings.index_byte(input, '\n')
	ncols, nrows := n, n
	data := make([]u8, len(input))
	copy(data, input)
	board := Board{data, ncols, nrows}
	fill(board)
	fmt.printfln("p1: %d", estimate(board))
}

solved9p2 :: proc(input: string) {
	n := strings.index_byte(input, '\n')
	ncols, nrows := n, n
	data := make([]u8, len(input))
	copy(data, input)
	board := Board{data, ncols, nrows}

	full := try(board)
	if b, ok := full.?; ok {
		fmt.printfln("p2: %d", estimate(b))
		draw.draw(draw.Board(b), "day9.png", 10)
	} else {
		fmt.println("p2: <no sol>")
	}
}

Board :: struct {
	data:         []u8,
	ncols, nrows: int,
}


copy_board :: proc(src: Board) -> Board {
	dst := Board{make([]u8, len(src.data)), src.ncols, src.nrows}
	copy(dst.data, src.data)
	return dst
}

get_c :: proc(board: Board, y, x: int) -> u8 {
	return board.data[y * (board.ncols + 1) + x]
}

set_c :: proc(board: Board, y, x: int, c: u8) {
	board.data[y * (board.ncols + 1) + x] = c
}

// odinfmt: disable
Dir :: enum {L, R, T, B}
Dirs :: bit_set[Dir]
OPP := [Dir]Dir {
	.L = .R,
	.R = .L,
	.T = .B,
	.B = .T,
}
Delta := [Dir][2]int {
	.L = {-1, 0},
	.R = {1, 0},
	.T = {0, -1},
	.B = {0, 1},
}
SHAPES := [?]struct {c: u8,d: Dirs} {
	{'-', {.L, .R}},
	{'J', {.L, .T}},
	{'7', {.L, .B}},
	{'|', {.T, .B}},
	{'L', {.T, .R}},
	{'F', {.R, .B}},
}
// odinfmt: enable

opens :: proc(c: u8) -> Dirs {
	for s in SHAPES do if s.c == c do return s.d
	return {}
}

// Returns two bitsets. `can` contains all directions that are possible,
// while `has` returns all directions that have to be satisfied (because a pipe
// comes from that direction).
neighbors :: proc(board: Board, y, x: int) -> (can, has: Dirs) {
	for d in Dir {
		nx, ny := x + Delta[d][0], y + Delta[d][1]
		if nx < 0 || nx >= board.ncols || ny < 0 || ny >= board.nrows do continue
		c := get_c(board, ny, nx)
		if c == '.' do can += {d}
		if OPP[d] in opens(c) { 	// if in the left dir `d`, the pipe opens to OPP[left]=right
			has += {d}
			can += {d}
		}
	}
	return
}
// fills in all values that are guaranteed to be some pipe (Part 1)
// If `abort_early` is set, false will be returned if any `#`
// has to be placed.
fill :: proc(board: Board, abort_early: bool = false) -> (ok: bool) {
	changes := 0
	for {
		changes = 0
		for y in 0 ..< board.nrows {
			for x in 0 ..< board.ncols {
				old := get_c(board, y, x)
				if old != '.' do continue

				new: u8 = '.'
				can, has := neighbors(board, y, x)
				if card(can) <= 1 {
					if abort_early do return false
					new = '#'
				} else if card(has) == 2 {
					for s in SHAPES do if s.d == has do new = s.c
				} else if card(can) == 2 {
					for s in SHAPES do if s.d == can do new = s.c

				}

				if new != old {
					changes += 1
					set_c(board, y, x, new)
				}
			}
		}

		if changes == 0 {
			break
		}
	}

	return true
}

// estimate the circuit board cost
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

try :: proc(board: Board) -> Maybe(Board) {
	if !is_single_graph(board) do return nil

	// find the next '.'
	dot_x, dot_y := -1, -1
	outer: for y in 0 ..< board.nrows {
		for x in 0 ..< board.ncols {
			if get_c(board, y, x) == '.' {
				dot_x = x
				dot_y = y
				break outer
			}
		}
	}
	if dot_x == -1 do return board

	can, has := neighbors(board, dot_y, dot_x)
	for s in SHAPES {
		// s.d ⊆ can && has ⊆ s.d
		if !(s.d <= can && has <= s.d) do continue
		cpy := copy_board(board)
		set_c(cpy, dot_y, dot_x, s.c)
		if fill(cpy, true) {
			if b, ok := try(cpy).?; ok {
				return b
			}
		}
		delete(cpy.data)
	}

	return nil
}

Coord :: struct {
	x, y: int,
}

// DFS to see if everything is a single graph/connected.
// Tries to find a complete subgraph (ignoring graphs with '.')
// that is smaller than the total expected size
is_single_graph :: proc(board: Board) -> bool {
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

			clear(&q)
			append(&q, Coord{x, y})
			undisclosed := false

			for len(q) > 0 {
				cur := pop(&q)
				if cur.x < 0 || cur.x >= board.ncols || cur.y < 0 || cur.y >= board.nrows do continue
				if _, visited := vis[cur]; visited do continue
				c := get_c(board, cur.y, cur.x)
				if c == '#' do continue
				if c == '.' {
					undisclosed = true
					continue
				}

				vis[cur] = {}

				switch c {
				case '|':
					append(&q, Coord{cur.x, cur.y - 1})
					append(&q, Coord{cur.x, cur.y + 1})
				case '-':
					append(&q, Coord{cur.x + 1, cur.y})
					append(&q, Coord{cur.x - 1, cur.y})
				case 'F':
					append(&q, Coord{cur.x + 1, cur.y})
					append(&q, Coord{cur.x, cur.y + 1})
				case '7':
					append(&q, Coord{cur.x - 1, cur.y})
					append(&q, Coord{cur.x, cur.y + 1})
				case 'L':
					append(&q, Coord{cur.x, cur.y - 1})
					append(&q, Coord{cur.x + 1, cur.y})
				case 'J':
					append(&q, Coord{cur.x, cur.y - 1})
					append(&q, Coord{cur.x - 1, cur.y})
				}
			}

			if !undisclosed && len(vis) < total_size {
				return false
			}
		}
	}

	return true
}
