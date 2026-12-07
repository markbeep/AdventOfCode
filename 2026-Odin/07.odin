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
Away :: struct {mid, side: string}
Position :: union {Coord,Relative,Between,Away}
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

	vis := make(map[string]struct{})
	shovel, ok := get_position_fix(&positions, &vis, "SHOVEL").?
	if ok do fmt.printfln("p1: %d,%d", shovel.x, shovel.y)

	x, ok2 := get_position_fix(&positions, &vis, "X").?
	if ok2 do fmt.printfln("p2: %d,%d", x.x, x.y)
	else do fmt.println("p2: <pos not found>")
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
	case Away:
		mid := get_position(positions, p.mid)
		side := get_position(positions, p.side)
		x := mid.x - side.x + mid.x
		y := mid.y - side.y + mid.y
		c := Coord{x, y}
		positions[key] = c
		return c
	case:
		return Coord{0, 0}
	}
}

get_position_fix :: proc(
	positions: ^map[string]Position,
	vis: ^map[string]struct{},
	key: string,
) -> Maybe(Coord) {
	if _, visited := vis[key]; visited {
		if c, ok := positions[key].(Coord); ok do return c
		return nil
	}
	vis[key] = {}

	switch p in positions[key] {
	case Coord:
		return p
	case Relative:
		from, ok := get_position_fix(positions, vis, p.from).?
		if !ok do return nil
		c := Coord{from.x + p.dx, from.y + p.dy}
		positions[key] = c
		return c
	case Between:
		a, ok := get_position_fix(positions, vis, p.a).?
		if !ok do return nil
		b, ok2 := get_position_fix(positions, vis, p.b).?
		if !ok2 do return nil
		c := Coord{(a.x + b.x) / 2, (a.y + b.y) / 2}
		positions[key] = c
		return c
	case Away:
		mid, ok := get_position_fix(positions, vis, p.mid).?
		if !ok do return nil
		side, ok2 := get_position_fix(positions, vis, p.side).?
		if !ok2 do return nil
		x := mid.x - side.x + mid.x
		y := mid.y - side.y + mid.y
		c := Coord{x, y}
		positions[key] = c
		return c
	case:
		return nil
	}
}

solved7p2 :: proc(input: string) {
	positions := make(map[string][dynamic]Position)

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
		} else if _, succ = regex.match(re_relative, l, &capture); succ {
			dx, _ := strconv.parse_int(capture.groups[2])
			dy, _ := strconv.parse_int(capture.groups[3])

			if _, ex := positions[capture.groups[1]]; !ex do positions[capture.groups[1]] = make([dynamic]Position)
			if _, ex := positions[capture.groups[4]]; !ex do positions[capture.groups[4]] = make([dynamic]Position)
			append(&positions[capture.groups[1]], Relative{dx, dy, capture.groups[4]})
			// p2
			append(&positions[capture.groups[4]], Relative{-dx, -dy, capture.groups[1]})
		} else if _, succ = regex.match(re_between, l, &capture); succ {
			if _, ex := positions[capture.groups[1]]; !ex do positions[capture.groups[1]] = make([dynamic]Position)
			if _, ex := positions[capture.groups[2]]; !ex do positions[capture.groups[2]] = make([dynamic]Position)
			if _, ex := positions[capture.groups[3]]; !ex do positions[capture.groups[3]] = make([dynamic]Position)

			append(&positions[capture.groups[1]], Between{capture.groups[2], capture.groups[3]})
			// p2
			append(&positions[capture.groups[2]], Away{capture.groups[1], capture.groups[3]})
			append(&positions[capture.groups[3]], Away{capture.groups[1], capture.groups[2]})
		}
	}

	vis := make(map[string]struct{})
	shovel := get_positions_fix(&positions, &vis, "SHOVEL")
	fmt.println("p1:", shovel)
	vis = make(map[string]struct{})
	x := get_positions_fix(&positions, &vis, "X")
	fmt.println("p2:", x)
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
		case Away:
			if _, visited := vis[p.mid]; visited do continue
			if _, visited := vis[p.side]; visited do continue
			mid := get_positions_fix(positions, vis, p.mid).? or_continue
			side := get_positions_fix(positions, vis, p.side).? or_continue
			x := mid.x - side.x + mid.x
			y := mid.y - side.y + mid.y
			c := Coord{x, y}
			return c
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
	positions["C"] = Away{"SHOVEL", "F"}

	testing.expect_value(t, get_position(&positions, "C"), Coord{10410, 13777})
}
