package main

import "core:fmt"
import "core:os"
import "core:strings"
import "core:testing"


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
}

solved3 :: proc(grid: Grid) -> (int, int) {
	c1, c2 := 0, 0
	w := -2
	for y := 0; y < grid.rows; y += 1 {
		w += 1
		for x := 0; x < grid.cols; x += 1 {
			w += 1
			if !grid.data[w] {continue}
			for size := 1; size < min(grid.cols - x, grid.rows - y); size += 1 {
				p2_w := w + size
				p3_w := w + size * (grid.cols + 1)
				p4_w := w + size * (grid.cols + 2)

				c1 += int(grid.data[p2_w] & grid.data[p3_w] & grid.data[p4_w])
				c2 += int(grid.data[p2_w] & grid.data[p3_w] & grid.data[p4_w])

				for i := 0; i < min(x, grid.rows - y - size - 1); i += 1 {
					p2_w += grid.cols + 1
					p3_w -= 1
					p4_w += grid.cols
					c2 += int(grid.data[p2_w] & grid.data[p3_w] & grid.data[p4_w])
				}
			}
		}
	}
	return c1, c2
}

Grid :: struct {
	// data includes newlines
	data:       [24000]bool,
	rows, cols: int,
}

make_grid :: proc(input: string) -> Grid {
	trimmed := strings.trim_space(input)
	grid := Grid{}
	for c, i in trimmed {
		grid.rows += int(c == '\n')
		grid.data[i] = c == '#'
	}
	grid.rows += 1
	grid.cols = len(trimmed) / grid.rows
	return grid
}

// ======== TESTING ========

p2_of :: proc(g: Grid) -> int {
	_, p2 := solved3(g)
	return p2
}

@(test)
test_day3 :: proc(t: ^testing.T) {
	path := len(os.args) > 1 ? os.args[1] : "days/03.txt"
	data, err := os.read_entire_file(path, context.allocator)
	if !testing.expect_value(t, err, nil) {
		return
	}
	defer delete(data)

	grid := make_grid(string(data))
	p1, p2 := solved3(grid)

	// p1
	testing.expect_value(t, p1, 334)

	// p2
	ex1 := """
	#..#..#
	.......
	.......
	#..#..#
	.......
	.......
	#..#..#
	"""


	ex2 := """
	..#....
	....#..
	.#....#
	...#...
	#....#.
	..#....
	....#..
	"""


	ex3 := """
	#.###
	.##.#
	##.##
	.#.#.
	.##.#
	"""


	ex4 := """
	#######
	#######
	#######
	#######
	#######
	#######
	#######
	"""


	testing.expect_value(t, p2_of(make_grid(ex1)), 6)
	testing.expect_value(t, p2_of(make_grid(ex2)), 6)
	testing.expect_value(t, p2_of(make_grid(ex3)), 5)
	testing.expect_value(t, p2_of(make_grid(ex4)), 196)
	testing.expect_value(t, p2, 1620)


}
