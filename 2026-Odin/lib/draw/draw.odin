package draw

import "core:fmt"
import "core:strings"
import stbi "vendor:stb/image"

Board :: struct {
	data:         []u8,
	ncols, nrows: int,
}

Color :: [4]u8

draw :: proc(board: Board, save_path: string, cell_size: int) {
	w, h := board.ncols * cell_size, board.nrows * cell_size
	pixels := make([]Color, w * h)
	defer delete(pixels)
	for &p in pixels do p = {0, 0, 0, 255}

	// order[i] = position of cell i along the DFS path, -1 if never reached
	order := make([]int, board.nrows * board.ncols)
	defer delete(order)
	for &o in order do o = -1
	visited := 0

	stack := make([dynamic][2]int)
	defer delete(stack)
	for y in 0 ..< board.nrows {
		for x in 0 ..< board.ncols {
			if order[y * board.ncols + x] != -1 || len(pipe_dirs(cell(board, y, x))) == 0 do continue
			append(&stack, [2]int{x, y})
			for len(stack) > 0 {
				cur := pop(&stack)
				cx, cy := cur.x, cur.y
				if cx < 0 || cx >= board.ncols || cy < 0 || cy >= board.nrows do continue
				if order[cy * board.ncols + cx] != -1 do continue
				dirs := pipe_dirs(cell(board, cy, cx))
				if len(dirs) == 0 do continue
				order[cy * board.ncols + cx] = visited
				visited += 1
				for d in dirs do append(&stack, cur + d)
			}
		}
	}

	for y in 0 ..< board.nrows {
		for x in 0 ..< board.ncols {
			o := order[y * board.ncols + x]
			shade: f32 = 1
			if o == -1 {
				// unvisited ('#'): borrow a neighboring path cell's color, darkened
				shade = 0.9
				for d in ([4][2]int{{-1, 0}, {1, 0}, {0, -1}, {0, 1}}) {
					nx, ny := x + d.x, y + d.y
					if nx < 0 || nx >= board.ncols || ny < 0 || ny >= board.nrows do continue
					if n := order[ny * board.ncols + nx]; n != -1 {
						o = n
						break
					}
				}
				if o == -1 do continue // all neighbors are '#' too: stays black
			}
			c := rainbow(f32(o) / f32(max(visited, 1)))
			c.rgb = {u8(f32(c.r) * shade), u8(f32(c.g) * shade), u8(f32(c.b) * shade)}
			fill_rect(pixels, w, x, y, cell_size, c)
		}
	}

	path := strings.clone_to_cstring(save_path, context.temp_allocator)
	if stbi.write_png(path, i32(w), i32(h), 4, raw_data(pixels), i32(w * size_of(Color))) == 0 {
		fmt.eprintln("failed to write", save_path)
	}
}

// rows in data are newline-terminated, hence ncols + 1
cell :: proc(board: Board, y, x: int) -> u8 {
	return board.data[y * (board.ncols + 1) + x]
}

// {dx, dy} offsets a pipe connects to; empty for '#', '.' and anything else
pipe_dirs :: proc(c: u8) -> [][2]int {
	@(static) V := [][2]int{{0, -1}, {0, 1}}
	@(static) H := [][2]int{{-1, 0}, {1, 0}}
	@(static) F := [][2]int{{1, 0}, {0, 1}}
	@(static) S := [][2]int{{-1, 0}, {0, 1}}
	@(static) L := [][2]int{{0, -1}, {1, 0}}
	@(static) J := [][2]int{{0, -1}, {-1, 0}}
	switch c {
	case '|':
		return V
	case '-':
		return H
	case 'F':
		return F
	case '7':
		return S
	case 'L':
		return L
	case 'J':
		return J
	}
	return nil
}

// fills the cell_size x cell_size square of board cell (x, y); width is in pixels
fill_rect :: proc(pixels: []Color, width, x, y, cell_size: int, c: Color) {
	for py in y * cell_size ..< (y + 1) * cell_size {
		for px in x * cell_size ..< (x + 1) * cell_size {
			pixels[py * width + px] = c
		}
	}
}

rainbow :: proc(t: f32) -> Color {
	h := clamp(t, 0, 1) * 300 / 60
	i := int(h)
	f := h - f32(i)
	r, g, b: f32
	switch i {
	case 0:
		r, g, b = 1, f, 0 // red → yellow
	case 1:
		r, g, b = 1 - f, 1, 0 // yellow → green
	case 2:
		r, g, b = 0, 1, f // green → cyan
	case 3:
		r, g, b = 0, 1 - f, 1 // cyan → blue
	case:
		r, g, b = f, 0, 1 // blue → magenta
	}
	return {u8(r * 255), u8(g * 255), u8(b * 255), 255}
}
