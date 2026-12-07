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
	solved7p1(input)
}


Coord :: struct {
	x, y: int,
}
Relative :: struct {
	dx, dy: int,
	from:   string,
}
Between :: struct {
	a, b: string,
}
Away :: struct {
	mid, side: string,
}
Position :: union {
	Coord,
	Relative,
	Between,
	Away,
}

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
			// p2
			if _, exists := positions[capture.groups[4]]; !exists do positions[capture.groups[4]] = Relative{-dx, -dy, capture.groups[1]}
		} else if _, succ = regex.match(re_between, l, &capture); succ {
			positions[capture.groups[1]] = Between{capture.groups[2], capture.groups[3]}
			// p2
			if _, exists := positions[capture.groups[2]]; !exists do positions[capture.groups[2]] = Away{capture.groups[1], capture.groups[3]}
			if _, exists := positions[capture.groups[3]]; !exists do positions[capture.groups[3]] = Away{capture.groups[1], capture.groups[2]}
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

@(test)
test_day7 :: proc(t: ^testing.T) {
	positions := make(map[string]Position)
	defer delete(positions)

	positions["F"] = Coord{9960, 13817}
	positions["SHOVEL"] = Coord{10185, 13797}
	positions["C"] = Away{"SHOVEL", "F"}

	testing.expect_value(t, get_position(&positions, "C"), Coord{10410, 13777})
}
