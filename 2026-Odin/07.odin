package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:text/regex"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/07.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}
	input := strings.trim_space(string(data))
	solved7(input)
}

// odinfmt: disable
Coord :: struct {x, y: int, source: string}
Relative :: struct {dx, dy: int, source, from: string}
Between :: struct {source, a, b: string}
Position :: union {Coord,Relative,Between}
// odinfmt: enable


EPS :: 0.0001
solve_gauss :: proc(m: ^[dynamic][dynamic]f64) {
	r := 0
	nrows, ncols := len(m), len(m[0])
	for col in 0 ..< ncols {
		p_opt: Maybe(int)
		for i in r ..< nrows {
			if abs(m[i][col]) > EPS do p_opt = i
		}
		p := p_opt.? or_continue
		// swap
		m[p], m[r] = m[r], m[p]
		// scale
		fact := m[r][col]
		for i in col ..< ncols do m[r][i] /= fact
		// sub other rows
		for i in 0 ..< nrows {
			if i == r do continue
			fact = m[i][col]
			if abs(fact) <= EPS do continue
			for c in 0 ..< ncols {
				m[i][c] -= m[r][c] * fact
			}
		}
		r += 1
	}
}

get_gauss :: proc(gauss_x, gauss_y: [dynamic][dynamic]f64, idx: int) -> (f64, f64) {
	nrows, ncols := len(gauss_x), len(gauss_x[0])
	x, y: f64
	for row in gauss_x {
		if (abs(row[idx]) <= EPS) do continue
		x = row[ncols - 1]
	}
	for row in gauss_y {
		if (abs(row[idx]) <= EPS) do continue
		y = row[ncols - 1]
	}
	return x, y
}

solved7 :: proc(input: string) {
	re_coord, _ := regex.create(`(\w+) is at (\d+),(\d+)`)
	re_relative, _ := regex.create(`(\w+) is ([+-]\d+),([+-]\d+) from (\w+)`)
	re_between, _ := regex.create(`(\w+) is between (\w+) and (\w+)`)

	idxs := make(map[string]int)
	idx_acc := 0
	insert_name_col :: proc(idxs: ^map[string]int, acc: ^int, name: string) {
		if _, v, inserted, _ := map_entry(idxs, name); inserted {
			v^ = acc^
			acc^ += 1
		}
	}

	capture := regex.preallocate_capture()
	succ := false
	rules := make([dynamic]Position)

	it := input
	for l in strings.split_lines_iterator(&it) {
		if _, succ = regex.match(re_coord, l, &capture); succ {
			x, _ := strconv.parse_int(capture.groups[2])
			y, _ := strconv.parse_int(capture.groups[3])
			insert_name_col(&idxs, &idx_acc, capture.groups[1])
			append(&rules, Coord{x, y, capture.groups[1]})
		} else if _, succ = regex.match(re_relative, l, &capture); succ {
			dx, _ := strconv.parse_int(capture.groups[2])
			dy, _ := strconv.parse_int(capture.groups[3])
			append(&rules, Relative{dx, dy, capture.groups[1], capture.groups[4]})
			insert_name_col(&idxs, &idx_acc, capture.groups[1])
			insert_name_col(&idxs, &idx_acc, capture.groups[4])
		} else if _, succ = regex.match(re_between, l, &capture); succ {
			append(&rules, Between{capture.groups[1], capture.groups[2], capture.groups[3]})
			insert_name_col(&idxs, &idx_acc, capture.groups[1])
			insert_name_col(&idxs, &idx_acc, capture.groups[2])
			insert_name_col(&idxs, &idx_acc, capture.groups[3])
		}
	}

	ncols := len(idxs) + 1
	nrows := len(rules)
	gauss_x := make([dynamic][dynamic]f64, nrows)
	gauss_y := make([dynamic][dynamic]f64, nrows)
	for i in 0 ..< nrows {
		gauss_x[i] = make([dynamic]f64, ncols)
		gauss_y[i] = make([dynamic]f64, ncols)
	}

	i := 0
	for rule in rules {
		switch p in rule {
		case Coord:
			idx := idxs[p.source]
			// A = x
			gauss_x[i][idx] = 1
			gauss_x[i][ncols - 1] = f64(p.x)

			gauss_y[i][idx] = 1
			gauss_y[i][ncols - 1] = f64(p.y)
		case Relative:
			idx := idxs[p.source]
			// A - B = dx
			from_idx := idxs[p.from]
			gauss_x[i][idx] = 1
			gauss_x[i][from_idx] = -1
			gauss_x[i][ncols - 1] = f64(p.dx)

			gauss_y[i][idx] = 1
			gauss_y[i][from_idx] = -1
			gauss_y[i][ncols - 1] = f64(p.dy)
		case Between:
			idx := idxs[p.source]
			// 2M - A - B = 0
			a_idx, b_idx := idxs[p.a], idxs[p.b]
			gauss_x[i][idx] = 2
			gauss_x[i][a_idx] = -1
			gauss_x[i][b_idx] = -1

			gauss_y[i][idx] = 2
			gauss_y[i][a_idx] = -1
			gauss_y[i][b_idx] = -1
		}
		i += 1
	}

	solve_gauss(&gauss_x)
	solve_gauss(&gauss_y)

	s1, s2 := get_gauss(gauss_x, gauss_y, idxs["SHOVEL"])
	fmt.printfln("p1: %.0f,%.0f", s1, s2)
	x1, x2 := get_gauss(gauss_x, gauss_y, idxs["X"])
	fmt.printfln("p2: %.0f,%.0f", x1, x2)
}
