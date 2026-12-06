package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"

Set :: distinct map[int]struct{}

Graph :: struct {
	edges: map[int]Set,
}

graph_insert :: proc(g: ^Graph, u, v: int) {
	_, set, just_inserted, _ := map_entry(&g.edges, u)
	if just_inserted {
		set^ = make(Set)
	}
	set[v] = {}
}

graph_delete :: proc(g: ^Graph, u: int) {
	delete_key(&g.edges, u)
	for _, &v in g.edges {
		delete_key(&v, u)
	}
}

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/06.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}
	input := strings.trim_space(string(data))
	fmt.println("p1:", solved6p1(input))
	c := solved6p2(input)
	fmt.printfln("p2: %d,%d", c.x, c.y)
}

solved6p1 :: proc(input: string) -> int {
	g := Graph{make(map[int]Set)}
	it := input
	for l in strings.split_lines_iterator(&it) {
		line := l
		first, _ := strings.split_by_byte_iterator(&line, '-')
		u, _ := strconv.parse_int(first, 10)
		second, _ := strings.split_by_byte_iterator(&line, '-')
		for value in strings.split_by_byte_iterator(&second, ',') {
			v, _ := strconv.parse_int(value, 10)
			graph_insert(&g, u, v)
			graph_insert(&g, v, u)
		}
	}

	q := make([dynamic]int)
	for len(g.edges) > 1 {
		for k, v in g.edges {
			if len(v) < 4 do append(&q, k)
		}
		for k in q {
			graph_delete(&g, k)
		}
	}

	for k in g.edges {
		return k
	}
	return 0
}

Step :: struct {
	u: int,
	n: int,
}

solved6p2 :: proc(input: string) -> Coord {
	g := Graph{make(map[int]Set)}
	it := input
	for l in strings.split_lines_iterator(&it) {
		line := l
		first, _ := strings.split_by_byte_iterator(&line, '-')
		u, _ := strconv.parse_int(first, 10)
		second, _ := strings.split_by_byte_iterator(&line, '-')
		for value in strings.split_by_byte_iterator(&second, ',') {
			v, _ := strconv.parse_int(value, 10)
			graph_insert(&g, u, v)
			graph_insert(&g, v, u)
		}
	}

	xs := [3]int{47, 29, 56}
	ys := [3]int{30, 59, 35}
	// xs := []int{11, 10, 12}
	// ys := []int{20, 22, 20}

	// check all neighbors of neighbors until a node is at an illegal spot
	neighbor: for og in get_coords(g, xs, ys, 2026) {
		vis := make(Set)
		q := make([dynamic]Step)
		for v in g.edges[2026] do append(&q, Step{v, 1})
		vis[2026] = {}

		for len(q) > 0 {
			jump := pop_front(&q)
			if _, visited := vis[jump.u]; visited do continue
			vis[jump.u] = {}

			valids := get_coords(g, xs, ys, jump.u)

			// check if man
			has_valid := false
			for valid in valids {
				dist := abs(og.x - valid.x) + abs(og.y - valid.y)
				if dist == jump.n do has_valid = true
			}
			if !has_valid {
				continue neighbor
			}
			for v in g.edges[jump.u] do append(&q, Step{u = v, n = jump.n + 1})
		}
		return og
	}

	return {0, 0}
}

get_man_dist :: proc(g: Graph, start: int, find: int) -> int {
	if start == find do return 0
	vis := make(Set)
	q := make([dynamic]Step)
	vis[start] = {}
	for v in g.edges[start] do append(&q, Step{v, 1})

	for len(q) > 0 {
		jump := pop_front(&q)
		if _, visited := vis[jump.u]; visited do continue
		vis[jump.u] = {}
		if jump.u == find do return jump.n
		for v in g.edges[jump.u] do append(&q, Step{u = v, n = jump.n + 1})
	}
	return 0
}

Coord :: struct {
	x: int,
	y: int,
}

get_coords_by_distance :: proc(distances, xs, ys: [3]int) -> [dynamic]Coord {
	valids := make([dynamic]Coord)
	for a in -distances[0] ..= distances[0] {
		xa := xs[0] + a
		for b in -distances[1] ..= distances[1] {
			xb := xs[1] + b
			for c in -distances[2] ..= distances[2] {
				xc := xs[2] + c
				if xa == xb && xb == xc {
					yas := []int{ys[0] + (distances[0] - abs(a)), ys[0] - (distances[0] - abs(a))}
					ybs := []int{ys[1] + (distances[1] - abs(b)), ys[1] - (distances[1] - abs(b))}
					ycs := []int{ys[2] + (distances[2] - abs(c)), ys[2] - (distances[2] - abs(c))}

					for ya in yas {
						for yb in ybs {
							for yc in ycs {
								if ya == yb && yb == yc {
									append(&valids, {xa, ya})
								}
							}
						}
					}
				}
			}
		}
	}
	return valids
}

get_coords :: proc(g: Graph, xs, ys: [3]int, find: int) -> [dynamic]Coord {
	dists: [3]int
	for i in 0 ..< 3 {
		dists[i] = get_man_dist(g, i + 1, find)
	}
	return get_coords_by_distance(dists, xs, ys)
}
