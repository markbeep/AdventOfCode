package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:testing"

Grid :: struct {
	// data includes newlines
	data:       string,
	rows, cols: int,
}

make_grid :: proc(input: string) -> Grid {
	trimmed := strings.trim_space(input)
	rows := strings.count(trimmed, "\n") + 1
	cols := len(trimmed) / rows
	return Grid{data = trimmed, rows = rows, cols = cols}
}

get :: proc(grid: Grid, y, x: int) -> bool {
	return grid.data[(grid.cols + 1) * y + x] == '#'
}

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/03.txt"
	data, err := os.read_entire_file(path, context.allocator)
	if err != nil {
		fmt.printf("failed to read file: %v", err)
		return
	}
	defer delete(data)
	grid := make_grid(string(data))

	p1, p2 := solved3(grid)
	fmt.println("p1:", p1)
	fmt.println("p2:", p2)

	/*
	iter 19'881
	p1: 334
	iter 33'860'680
	p2: 1620
	*/


}

is_square :: proc(grid: Grid, y, x, size, rotation: int) -> (is_square: bool, out_bounds: bool) {
	if y + rotation >= grid.rows || x + size >= grid.cols {return false, true}
	if !get(grid, y + rotation, x + size) {return false, false}
	if y + size >= grid.rows || x - rotation < 0 {return false, true}
	if !get(grid, y + size, x - rotation) {return false, false}
	if y + size + rotation >= grid.rows || x + size - rotation >= grid.cols {return false, true}
	if !get(grid, y + size + rotation, x + size - rotation) {return false, false}
	return true, false
}

solved3 :: proc(grid: Grid) -> (int, int) {
	c1, c2 := 0, 0
	for y := 0; y < grid.rows; y += 1 {
		for x := 0; x < grid.cols; x += 1 {
			for size := 1; size < min(grid.cols - x, grid.rows - y); size += 1 {
				if !get(grid, y, x) {continue}

				if sq, _ := is_square(grid, y, x, size, 0); sq {
					c1 += 1
				}

				p2_y := y // x + size
				p3_x := x // y + size
				p4_x := x + size
				p4_y := y + size

				// for each rotation:
				for i := 0; i <= min(x, grid.rows - y - size - 1); i += 1 {
					p2 := get(grid, p2_y, x + size)
					p3 := get(grid, y + size, p3_x)
					p4 := get(grid, p4_y, p4_x)
					if p2 && p3 && p4 {
						c2 += 1
					}
					p2_y += 1
					p3_x -= 1
					p4_y += 1
					p4_x -= 1
				}
			}
		}
	}
	return c1, c2
}

// @(test)
// test_day3 :: proc(t: ^testing.T) {
// 	path := len(os.args) > 1 ? os.args[1] : "days/03.txt"
// 	data, err := os.read_entire_file(path, context.allocator)
// 	if !testing.expect_value(t, err, nil) {
// 		return
// 	}
// 	defer delete(data)

// 	trimmed := strings.trim_space(string(data))
// 	rows := strings.count(trimmed, "\n") + 1
// 	cols := len(trimmed) / rows
// 	grid := Grid {
// 		data = trimmed,
// 		rows = rows,
// 		cols = cols,
// 	}

// 	// p1
// 	testing.expect_value(t, solved3p1(grid), 334)

// 	// p2
// 	ex1 := """
// 	#..#..#
// 	.......
// 	.......
// 	#..#..#
// 	.......
// 	.......
// 	#..#..#
// 	"""


// 	ex2 := """
// 	..#....
// 	....#..
// 	.#....#
// 	...#...
// 	#....#.
// 	..#....
// 	....#..
// 	"""


// 	ex3 := """
// 	#.###
// 	.##.#
// 	##.##
// 	.#.#.
// 	.##.#
// 	"""


// 	ex4 := """
// 	#######
// 	#######
// 	#######
// 	#######
// 	#######
// 	#######
// 	#######
// 	"""


// 	testing.expect_value(t, solved3p2(make_grid(ex1)), 6)
// 	testing.expect_value(t, solved3p2(make_grid(ex2)), 6)
// 	testing.expect_value(t, solved3p2(make_grid(ex3)), 5)
// 	testing.expect_value(t, solved3p2(make_grid(ex4)), 196)
// 	testing.expect_value(t, solved3p2(grid), 1620)


// }
