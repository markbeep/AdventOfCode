package main

import pq "core:container/priority_queue"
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
		if v, ok := a_star(lab).?; ok {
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
DistTo :: struct {to: V2, dist: i16}
Dir :: enum {L, R, T, B}
Delta := [Dir]V2 {.L = {-1, 0},.R = {1, 0},.T = {0, -1},.B = {0, 1}}
Dirs :: bit_set[Dir]
// odinfmt: enable

solved10p1 :: proc(lab: Labyrinth) -> int {
	// Robot -> distance
	positions := make(map[V2]i16)

	total := 0
	for y in 0 ..< lab.nrows {
		for x in 0 ..< lab.ncols {
			c := lab_get(lab, x, y)
			if c == '@' {
				_, dist := dist_to_shelter(lab, {x, y})
				total += int(dist)
			}
		}
	}
	return total
}


@(require_results)
dist_to_shelter :: proc(lab: Labyrinth, start: V2) -> (to: V2, distance: i16) {
	stack := make([dynamic]DistTo)
	defer delete(stack)
	vis := make(map[V2]struct{})
	defer delete(vis)
	append(&stack, {start, 0})

	for len(stack) > 0 {
		cur := pop(&stack)
		if _, visited := vis[cur.to]; visited do continue
		vis[cur.to] = {}
		if lab_get(lab, cur.to.x, cur.to.y) == 'S' do return cur.to, cur.dist
		for delta in Delta {
			n := cur.to + delta
			c := lab_get(lab, n.x, n.y)
			if c != '#' do append(&stack, DistTo{to = {n.x, n.y}, dist = cur.dist + 1})
		}
	}
	return
}

// odinfmt: disable
MAX_ROBOTS :: 16
MAX_SIZE :: 5000
MultiV2 :: distinct [MAX_ROBOTS]V2
MultiDistToH :: struct {to: MultiV2, dist: i16, h: i16}
// odinfmt: enable

a_star :: proc(lab: Labyrinth) -> Maybe(i16) {
	q: pq.Priority_Queue(MultiDistToH)
	pq.init(
		&q,
		less = proc(a, b: MultiDistToH) -> bool {return a.h + a.dist < b.h + b.dist},
		swap = pq.default_swap_proc(MultiDistToH),
	)
	defer pq.destroy(&q)
	vis := make(map[MultiV2]struct{}, MAX_SIZE)
	defer delete(vis)

	shelter_distances := make(map[V2]i16, MAX_ROBOTS)
	starts: MultiV2
	acc := 0
	for y in 0 ..< lab.nrows {
		for x in 0 ..< lab.ncols {
			c := lab_get(lab, x, y)
			if c == '@' {
				robot_pos: V2 = {x, y}
				starts[acc] = robot_pos
				acc += 1
			} else if c == 'S' {
				dist_to_all(lab, {x, y}, &shelter_distances)
			}
		}
	}

	pq.push(&q, {starts, 0, get_dist_to_shelter(starts[:acc], shelter_distances)})

	iter := 0

	for pq.len(q) > 0 {
		cur := pq.pop(&q)

		if _, visited := vis[cur.to]; visited do continue
		vis[cur.to] = {}

		// are all in a shelter?
		all_shelter := true
		for i in 0 ..< acc {
			if lab_get(lab, cur.to[i].x, cur.to[i].y) != 'S' {
				all_shelter = false
				break
			}
		}
		if all_shelter do return cur.dist


		for delta in Delta {
			next := MultiV2{}
			for i in 0 ..< acc {
				n := cur.to[i] + delta
				c := lab_get(lab, n.x, n.y)
				// stay at old pos (if trying to move into #), or update to new pos
				if c == '#' do next[i] = cur.to[i]
				else do next[i] = {n.x, n.y}
			}

			if next != cur.to {
				if _, visited := vis[next]; visited do continue
				h := get_dist_to_shelter(next[:acc], shelter_distances)
				pq.push(&q, MultiDistToH{to = next, dist = cur.dist + 1, h = h})
			}
		}
	}
	return nil
}

dist_to_all :: proc(lab: Labyrinth, start: V2, distances: ^map[V2]i16) {
	q: queue.Queue(DistTo)
	queue.init(&q)
	defer queue.destroy(&q)

	queue.enqueue(&q, {start, 0})

	for queue.len(q) > 0 {
		cur := queue.dequeue(&q)
		if _, visited := distances[cur.to]; visited do continue
		distances[cur.to] = cur.dist

		for delta in Delta {
			n := cur.to + delta
			c := lab_get(lab, n.x, n.y)
			if c != '#' do queue.enqueue(&q, DistTo{to = {n.x, n.y}, dist = cur.dist + 1})
		}
	}
}

// Compute the maximum distance from any robot's current position to its shelter's position
get_dist_to_shelter :: proc(currents: []V2, shelter_dists: map[V2]i16) -> i16 {
	mx: i16
	for v in currents {
		mx = max(mx, shelter_dists[v])
	}
	return mx
}
