package main

import "core:fmt"
import "core:os"
import "core:strings"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/10.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}

	input := strings.trim_space(string(data))
	raw_labs, _ := strings.split(input, "\n\n")
	p1 := 1
	for raw_lab, i in raw_labs {
		ncols := strings.index_byte(raw_lab, '\n')
		nrows := (len(raw_lab) + 1) / ncols
		lab := Labyrinth{raw_lab, ncols, nrows}
		fmt.println(lab.ncols, lab.nrows)
		p1 *= solve(lab)
	}

	fmt.printfln("p1: %d", p1)
}

Labyrinth :: struct {
	data:         string,
	ncols, nrows: int,
}

get_c :: proc(lab: Labyrinth, x, y: int) -> u8 {
	if x < 0 || y < 0 || x >= lab.ncols || y >= lab.nrows do return '#'
	return lab.data[y * (lab.ncols + 1) + x]
}

V2 :: distinct [2]int // x,y

solve :: proc(lab: Labyrinth) -> int {
	// Robot -> Shelter -> distance
	positions := make(map[V2]map[V2]int)

	for y in 0 ..< lab.nrows {
		for x in 0 ..< lab.ncols {
			c := get_c(lab, x, y)
			if c == '@' {
				robot_pos: V2 = {x, y}
				positions[robot_pos] = make(map[V2]int)
				dfs(lab, robot_pos, &positions[robot_pos])
			}
		}
	}

	fmt.println(positions)

	total := 0
	for k, v in positions {
		if len(v) == 1 {
			for _, dist in v do total += dist
		} else {
			fmt.printfln("k=%v has more than 1 possible shelter", k)
		}
	}
	return total
}

// odinfmt: disable
DistTo :: struct {to: V2, dist: int}
Dir :: enum {L, R, T, B}
Dirs :: bit_set[Dir]
Delta := [Dir][2]int {
	.L = {-1, 0},
	.R = {1, 0},
	.T = {0, -1},
	.B = {0, 1},
}
// odinfmt: enable

dfs :: proc(lab: Labyrinth, start: V2, dist_to: ^map[V2]int) {
	stack := make([dynamic]DistTo)
	defer delete(stack)
	vis := make(map[V2]struct{})
	defer delete(vis)
	append(&stack, {start, 0})

	for len(stack) > 0 {
		cur := pop(&stack)
		if _, visited := vis[cur.to]; visited do continue
		vis[cur.to] = {}
		if get_c(lab, cur.to.x, cur.to.y) == 'S' do dist_to[cur.to] = cur.dist
		for d in Dir {
			nx, ny := cur.to.x + Delta[d].x, cur.to.y + Delta[d].y
			c := get_c(lab, nx, ny)
			if c != '#' do append(&stack, DistTo{to = {nx, ny}, dist = cur.dist + 1})
		}
	}
}
