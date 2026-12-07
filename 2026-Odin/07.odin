package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:testing"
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
	// solved7p1(input)
	solved7p2(input)
}

// odinfmt: disable
Coord :: struct {x, y: int}
Relative :: struct {dx, dy: int, from: string}
Between :: struct {a, b: string}
Position :: union {Coord,Relative,Between}
// odinfmt: enable

solved7p1 :: proc(input: string) {
	positions := make(map[string]Position)

	re_coord, _ := regex.create(`(\w+) is at (\d+),(\d+)`)
	re_relative, _ := regex.create(`(\w+) is ([+-]\d+),([+-]\d+) from (\w+)`)
	re_between, _ := regex.create(`(\w+) is between (\w+) and (\w+)`)

	it := input
	capture := regex.preallocate_capture()
	succ := false
	for l in strings.split_lines_iterator(&it) {
		if _, succ = regex.match(re_coord, l, &capture); succ {
			x, _ := strconv.parse_int(capture.groups[2])
			y, _ := strconv.parse_int(capture.groups[3])
			positions[capture.groups[1]] = Coord{x, y}
		} else if _, succ = regex.match(re_relative, l, &capture); succ {
			dx, _ := strconv.parse_int(capture.groups[2])
			dy, _ := strconv.parse_int(capture.groups[3])
			positions[capture.groups[1]] = Relative{dx, dy, capture.groups[4]}
		} else if _, succ = regex.match(re_between, l, &capture); succ {
			positions[capture.groups[1]] = Between{capture.groups[2], capture.groups[3]}
		}
	}

	shovel := get_position(&positions, "SHOVEL")
	fmt.printfln("p1: %d,%d", shovel.x, shovel.y)
}

get_position :: proc(positions: ^map[string]Position, key: string) -> Coord {
	switch p in positions[key] {
	case Coord:
		return p
	case Relative:
		from := get_position(positions, p.from)
		c := Coord{from.x + p.dx, from.y + p.dy}
		positions[key] = c
		return c
	case Between:
		a := get_position(positions, p.a)
		b := get_position(positions, p.b)
		c := Coord{(a.x + b.x) / 2, (a.y + b.y) / 2}
		positions[key] = c
		return c
	case:
		return Coord{0, 0}
	}
}

// EPS :: 0.000001
EPS :: 0

solved7p2 :: proc(input: string) {
	positions := make(map[string][dynamic]Position)
	rules := 0

	re_coord, _ := regex.create(`(\w+) is at (\d+),(\d+)`)
	re_relative, _ := regex.create(`(\w+) is ([+-]\d+),([+-]\d+) from (\w+)`)
	re_between, _ := regex.create(`(\w+) is between (\w+) and (\w+)`)

	it := input
	capture := regex.preallocate_capture()
	succ := false
	for l in strings.split_lines_iterator(&it) {
		if _, succ = regex.match(re_coord, l, &capture); succ {
			x, _ := strconv.parse_int(capture.groups[2])
			y, _ := strconv.parse_int(capture.groups[3])
			if _, ex := positions[capture.groups[1]]; !ex do positions[capture.groups[1]] = make([dynamic]Position)
			append(&positions[capture.groups[1]], Coord{x, y})
			rules += 1
		} else if _, succ = regex.match(re_relative, l, &capture); succ {
			dx, _ := strconv.parse_int(capture.groups[2])
			dy, _ := strconv.parse_int(capture.groups[3])

			if _, ex := positions[capture.groups[1]]; !ex do positions[capture.groups[1]] = make([dynamic]Position)
			if _, ex := positions[capture.groups[4]]; !ex do positions[capture.groups[4]] = make([dynamic]Position)
			append(&positions[capture.groups[1]], Relative{dx, dy, capture.groups[4]})
			rules += 1
		} else if _, succ = regex.match(re_between, l, &capture); succ {
			if _, ex := positions[capture.groups[1]]; !ex do positions[capture.groups[1]] = make([dynamic]Position)
			if _, ex := positions[capture.groups[2]]; !ex do positions[capture.groups[2]] = make([dynamic]Position)
			if _, ex := positions[capture.groups[3]]; !ex do positions[capture.groups[3]] = make([dynamic]Position)

			append(&positions[capture.groups[1]], Between{capture.groups[2], capture.groups[3]})
			rules += 1
		}
	}

	idxs := make(map[string]int)
	idx_acc := 0
	get_name_col :: proc(idxs: ^map[string]int, acc: ^int, name: string) -> int {
		idx, exists := idxs[name]
		if !exists {
			idx = acc^
			idxs[name] = acc^
			acc^ += 1
		}
		return idx
	}

	ncols := len(positions) + 1
	nrows := rules
	gauss_x := make([dynamic][dynamic]int, nrows)
	gauss_y := make([dynamic][dynamic]int, nrows)

	i := 0
	for name, equations in positions {
		idx := get_name_col(&idxs, &idx_acc, name)
		for eq in equations {
			gauss_x[i] = make([dynamic]int, ncols)
			gauss_y[i] = make([dynamic]int, ncols)
			switch p in eq {
			case Coord:
				// A = x
				gauss_x[i][idx] = 1
				gauss_x[i][ncols - 1] = p.x

				gauss_y[i][idx] = 1
				gauss_y[i][ncols - 1] = p.y
			case Relative:
				// A - B = dx
				from_idx := get_name_col(&idxs, &idx_acc, p.from)
				gauss_x[i][idx] = 1
				gauss_x[i][from_idx] = -1
				gauss_x[i][ncols - 1] = p.dx

				gauss_y[i][idx] = 1
				gauss_y[i][from_idx] = -1
				gauss_y[i][ncols - 1] = p.dy
			case Between:
				// 2M - A - B = 0
				a_idx := get_name_col(&idxs, &idx_acc, p.a)
				b_idx := get_name_col(&idxs, &idx_acc, p.b)
				gauss_x[i][idx] = 2
				gauss_x[i][a_idx] = -1
				gauss_x[i][b_idx] = -1

				gauss_y[i][idx] = 2
				gauss_y[i][a_idx] = -1
				gauss_y[i][b_idx] = -1
			}
			i += 1
		}
	}

	fmt.println(gauss_x[:])

	r := 0
	for col in 0 ..< ncols {
		p_opt: Maybe(int)
		for i in r ..< nrows {
			if abs(gauss_x[i][col]) > EPS do p_opt = i
		}
		p := p_opt.? or_continue
		// swap
		gauss_x[p], gauss_x[r] = gauss_x[r], gauss_x[p]
		// scale
		fact := gauss_x[r][col]
		for i in col ..< ncols do gauss_x[r][i] /= fact
		// sub other rows
		for i in 0 ..< nrows {
			if i == r do continue
			fact = gauss_x[i][col]
			if abs(fact) <= EPS do continue
			for c in 0 ..< ncols {
				gauss_x[i][c] -= gauss_x[r][c] * fact
			}
		}
		r += 1
	}

	// fmt.println(gauss_x[:])

	shov_idx := get_name_col(&idxs, &idx_acc, "SHOVEL")
	for row in gauss_x {
		if (abs(row[shov_idx]) <= EPS) do continue
		fmt.println(row[shov_idx], "=", row[ncols - 1])
	}

	// vis := make(map[string]struct{})
	// shovel := get_positions_fix(&positions, &vis, "SHOVEL")
	// fmt.println("p1:", shovel)
	// vis = make(map[string]struct{})
	// x := get_positions_fix(&positions, &vis, "X")
	// fmt.println("p2:", x)
}

get_positions_fix :: proc(
	positions: ^map[string][dynamic]Position,
	vis: ^map[string]struct{},
	key: string,
) -> Maybe(Coord) {
	vis[key] = {}
	defer delete_key(vis, key)

	for position in positions[key] {
		switch p in position {
		case Coord:
			return p
		case Relative:
			if _, visited := vis[p.from]; visited do continue
			from := get_positions_fix(positions, vis, p.from).? or_continue
			c := Coord{from.x + p.dx, from.y + p.dy}
			return c
		case Between:
			if _, visited := vis[p.a]; visited do continue
			if _, visited := vis[p.b]; visited do continue
			a := get_positions_fix(positions, vis, p.a).? or_continue
			b := get_positions_fix(positions, vis, p.b).? or_continue
			c := Coord{(a.x + b.x) / 2, (a.y + b.y) / 2}
			return c
		// case Away:
		// 	if _, visited := vis[p.mid]; visited do continue
		// 	if _, visited := vis[p.side]; visited do continue
		// 	mid := get_positions_fix(positions, vis, p.mid).? or_continue
		// 	side := get_positions_fix(positions, vis, p.side).? or_continue
		// 	x := mid.x - side.x + mid.x
		// 	y := mid.y - side.y + mid.y
		// 	c := Coord{x, y}
		// 	return c
		}
	}
	fmt.printfln("key %s failed: %v", key, positions[key])
	return nil
}

@(test)
test_day7 :: proc(t: ^testing.T) {
	positions := make(map[string]Position)
	defer delete(positions)

	positions["F"] = Coord{9960, 13817}
	positions["SHOVEL"] = Coord{10185, 13797}
	// positions["C"] = Away{"SHOVEL", "F"}

	// testing.expect_value(t, get_position(&positions, "C"), Coord{10410, 13777})
}
