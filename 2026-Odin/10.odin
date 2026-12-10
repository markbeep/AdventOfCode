package main

import "core:container/queue"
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

	p1, p2 := 1, 1
	for raw_lab, i in raw_labs {
		ncols := i8(strings.index_byte(raw_lab, '\n'))
		nrows := i8((len(raw_lab) + 1) / int(ncols))
		lab := Labyrinth{raw_lab, ncols, nrows}

		p1 *= solved10p1(lab)
		if v, ok := solved10p2(lab).?; ok {
			p2 *= int(v)
		} else {
			fmt.printfln("solve p2 failed for i=%d", i)
		}
	}
	fmt.printfln("p1: %d\np2: %d", p1, p2)
}

Labyrinth :: struct {
	data:         string,
	ncols, nrows: i8,
}

lab_get :: proc(lab: Labyrinth, x, y: i8) -> u8 {
	if x < 0 || y < 0 || x >= lab.ncols || y >= lab.nrows do return '#'
	return lab.data[int(y) * int(lab.ncols + 1) + int(x)]
}

// odinfmt: disable
V2 :: distinct [2]i8
DistTo :: struct {to: V2, dist: int}
Dir :: enum {L, R, T, B}
Delta := [Dir]V2 {.L = {-1, 0},.R = {1, 0},.T = {0, -1},.B = {0, 1}}
Dirs :: bit_set[Dir]
// odinfmt: enable

solved10p1 :: proc(lab: Labyrinth) -> int {
	// Robot -> Shelter -> distance
	positions := make(map[V2]map[V2]int)

	for y in 0 ..< lab.nrows {
		for x in 0 ..< lab.ncols {
			c := lab_get(lab, x, y)
			if c == '@' {
				robot_pos: V2 = {x, y}
				positions[robot_pos] = make(map[V2]int)
				dist_to_all_shelters(lab, robot_pos, &positions[robot_pos])
			}
		}
	}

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


dist_to_all_shelters :: proc(lab: Labyrinth, start: V2, dist_to: ^map[V2]int) {
	stack := make([dynamic]DistTo)
	defer delete(stack)
	vis := make(map[V2]struct{})
	defer delete(vis)
	append(&stack, {start, 0})

	for len(stack) > 0 {
		cur := pop(&stack)
		if _, visited := vis[cur.to]; visited do continue
		vis[cur.to] = {}
		if lab_get(lab, cur.to.x, cur.to.y) == 'S' do dist_to[cur.to] = cur.dist
		for delta in Delta {
			n := cur.to + delta
			c := lab_get(lab, n.x, n.y)
			if c != '#' do append(&stack, DistTo{to = {n.x, n.y}, dist = cur.dist + 1})
		}
	}
}

// odinfmt: disable
MAX_ROBOTS :: 16
MultiV2 :: distinct [MAX_ROBOTS]V2
MultiDistTo :: struct #packed {to: MultiV2, dist: i16}
// odinfmt: enable

solved10p2 :: proc(lab: Labyrinth) -> Maybe(i16) {
	q: queue.Queue(MultiDistTo)
	queue.init(&q)
	defer queue.destroy(&q)
	vis := make(map[MultiV2]struct{})
	defer delete(vis)

	start := MultiV2{}
	acc := 0
	for y in 0 ..< lab.nrows {
		for x in 0 ..< lab.ncols {
			c := lab_get(lab, x, y)
			if c == '@' {
				robot_pos: V2 = {x, y}
				start[acc] = robot_pos
				acc += 1
			}
		}
	}
	queue.push(&q, {start, 0})
	vis[start] = {}

	for queue.len(q) > 0 {
		cur := queue.pop_front(&q)
		for delta in Delta {
			// are all in a shelter?
			all_shelter := true

			next := MultiV2{}
			for i in 0 ..< acc {
				n := cur.to[i] + delta
				c := lab_get(lab, n.x, n.y)
				// stay at old pos (if trying to move into #), or update to new pos
				if c == '#' {
					next[i] = cur.to[i]
					all_shelter &&= lab_get(lab, cur.to[i].x, cur.to[i].y) == 'S'
				} else {
					next[i] = {n.x, n.y}
					all_shelter &&= c == 'S'
				}
			}
			if all_shelter do return cur.dist + 1

			if _, visited := vis[next]; next != cur.to && !visited {
				queue.push(&q, MultiDistTo{to = next, dist = cur.dist + 1})
				vis[next] = {}
			}
		}
	}

	return nil
}
