package main

import pq "core:container/priority_queue"
import "core:fmt"
import "core:os"
import "core:strings"
import "core:text/regex"

main :: proc() {
	path := len(os.args) > 1 ? os.args[1] : "days/12.txt"
	data, err := os.read_entire_file(path, context.allocator)
	defer delete(data)
	if err != nil {
		fmt.printfln("failed to read file: %v", err)
		return
	}
	input := strings.trim_space(string(data))
	solved12p1(input)
}

Room :: struct {
	name:      byte,
	recursive: []byte,
	mundane:   []bool, // T='.' | F='#'
	size:      int,
}

// Returns true if the coordinate at the given coordinate and recursion level is walkable (=='.')
@(require_results)
room_get_path :: proc(room: Room, room_map: map[byte]Room, x, y: int, level: int = 0) -> bool {
	if level == 0 do return room.mundane[y * room.size + x]
	current_size := room.size
	for i in 0 ..< (level - 1) do current_size *= room.size
	next_room := room.recursive[(y / current_size) * room.size + (x / current_size)]
	return room_get_path(
		room_map[next_room],
		room_map,
		x % current_size,
		y % current_size,
		level - 1,
	)
}

parse_rooms :: proc(input: string) -> map[byte]Room {
	rooms := make(map[byte]Room)
	re_name, _ := regex.create(`Room "(\w)":`)
	defer regex.destroy_regex(re_name)
	capture := regex.preallocate_capture()
	defer regex.destroy_capture(capture)
	size := 0

	it := input
	for raw_room in strings.split_iterator(&it, "\n\n\n") {
		room_it := raw_room
		room_ident, _ := strings.split_iterator(&room_it, "\n\n")
		recursive, _ := strings.split_iterator(&room_it, "\n\n")
		mundane, _ := strings.split_iterator(&room_it, "\n\n")

		room: Room
		if _, succ := regex.match(re_name, room_ident, &capture); !succ do panic("failed to parse name")
		room.name = capture.groups[1][0]

		if size == 0 {
			size = strings.index_byte(recursive, '\n')
		}
		room.size = size

		room.recursive = make([]byte, size * size)
		room.mundane = make([]bool, size * size)
		i := 0
		for k in 0 ..< len(recursive) {
			if recursive[k] == '\n' do continue
			room.recursive[i] = recursive[k]
			room.mundane[i] = mundane[k] == '.'
			i += 1
		}

		rooms[room.name] = room
	}
	return rooms
}

DistanceNode :: struct {
	pos:      [2]int,
	distance: int,
}
Dir :: enum {
	L,
	R,
	T,
	B,
}
Delta := [Dir][2]int {
	.L = {-1, 0},
	.R = {1, 0},
	.T = {0, -1},
	.B = {0, 1},
}
SolvedRoom :: distinct map[[2]int][]DistanceNode

destroy_solved_room :: proc(solved_room: SolvedRoom) {
	for start, exits in solved_room {
		delete(exits)
	}
	delete(solved_room)
}

shortest_paths :: proc(room: Room, room_map: map[byte]Room, total_size, level: int) -> SolvedRoom {
	exits := make(SolvedRoom)
	padding := room.size / 2

	q: pq.Priority_Queue(DistanceNode)
	pq.init(
		&q,
		less = proc(a, b: DistanceNode) -> bool {return a.distance < b.distance},
		swap = pq.default_swap_proc(DistanceNode),
	)
	defer pq.destroy(&q)
	vis := make(map[[2]int]struct{})
	defer delete(vis)

	// Dijkstra to get distance from start_pos to all reachable exits
	dijkstra :: proc(
		room: Room,
		room_map: map[byte]Room,
		q: ^pq.Priority_Queue(DistanceNode),
		vis: ^map[[2]int]struct{},
		start: [2]int,
		exits: ^SolvedRoom,
		total_size: int,
		level: int,
	) {
		pq.push(q, DistanceNode{start, 0})
		possible_exits := make([dynamic]DistanceNode)

		for cur in pq.pop_safe(q) {
			if cur.pos in vis do continue
			vis[cur.pos] = {}
			if cur.distance > 0 &&
			   (cur.pos.x == 0 ||
					   cur.pos.y == 0 ||
					   cur.pos.x == total_size - 1 ||
					   cur.pos.y == total_size - 1) {
				append(&possible_exits, cur)
			}
			for d in Delta {
				n := cur.pos + d
				if n.x < 0 || n.y < 0 || n.x >= total_size || n.y >= total_size do continue
				if room_get_path(room, room_map, n.x, n.y, level) do pq.push(q, {n, cur.distance + 1})
			}
		}

		if len(possible_exits) == 0 do delete(possible_exits)
		else do exits[start] = possible_exits[:]

		pq.clear(q)
		clear(vis)
	}

	for offset := padding; offset < total_size; offset += 2 * padding + 1 {
		dijkstra(room, room_map, &q, &vis, {0, offset}, &exits, total_size, level)
		dijkstra(room, room_map, &q, &vis, {total_size - 1, offset}, &exits, total_size, level)

		dijkstra(room, room_map, &q, &vis, {offset, 0}, &exits, total_size, level)
		dijkstra(room, room_map, &q, &vis, {offset, total_size - 1}, &exits, total_size, level)
	}

	return exits
}

shortest_higher_level :: proc(
	room: Room,
	rooms: map[byte]Room,
	solved: map[byte]SolvedRoom,
	total_size, level: int,
) -> SolvedRoom {
	exits := make(SolvedRoom)
	padding := room.size / 2

	q: pq.Priority_Queue(DistanceNode)
	pq.init(
		&q,
		less = proc(a, b: DistanceNode) -> bool {return a.distance < b.distance},
		swap = pq.default_swap_proc(DistanceNode),
	)
	defer pq.destroy(&q)
	vis := make(map[[2]int]struct{})
	defer delete(vis)

	// Dijkstra to get distance from start_pos to all reachable exits
	dijkstra :: proc(
		room: Room,
		rooms: map[byte]Room,
		solved: map[byte]SolvedRoom,
		q: ^pq.Priority_Queue(DistanceNode),
		vis: ^map[[2]int]struct{},
		start: [2]int,
		exits: ^SolvedRoom,
		total_size: int,
		level: int,
	) {
		pq.push(q, DistanceNode{start, 0})
		possible_exits := make([dynamic]DistanceNode)
		sub := total_size / room.size

		for entry in pq.pop_safe(q) {
			if entry.pos in vis do continue
			vis[entry.pos] = {}
			if entry.distance > 0 &&
			   (entry.pos.x == 0 ||
					   entry.pos.y == 0 ||
					   entry.pos.x == total_size - 1 ||
					   entry.pos.y == total_size - 1) {
				append(&possible_exits, entry)
			}

			lower_level_pos := entry.pos % sub
			offset := entry.pos / sub
			name := room.recursive[offset.y * room.size + offset.x]

			for exit in solved[name][lower_level_pos] {
				actual_exit_pos := exit.pos + offset * sub

				next_pos: [2]int
				if actual_exit_pos.y > 0 && exit.pos.y == 0 {
					next_pos = {actual_exit_pos.x, actual_exit_pos.y - 1}
				} else if actual_exit_pos.y < total_size - 1 && exit.pos.y == sub - 1 {
					next_pos = {actual_exit_pos.x, actual_exit_pos.y + 1}
				} else if actual_exit_pos.x > 0 && exit.pos.x == 0 {
					next_pos = {actual_exit_pos.x - 1, actual_exit_pos.y}
				} else if actual_exit_pos.x < total_size - 1 && exit.pos.x == sub - 1 {
					next_pos = {actual_exit_pos.x + 1, actual_exit_pos.y}
				} else {
					pq.push(q, DistanceNode{actual_exit_pos, entry.distance + exit.distance})
					continue
				}

				child_pos := next_pos / sub
				next_room := room.recursive[child_pos.y * room.size + child_pos.x]
				if next_pos % sub in solved[next_room] {
					pq.push(q, DistanceNode{next_pos, entry.distance + exit.distance + 1})
				}
			}
		}

		if len(possible_exits) == 0 do delete(possible_exits)
		else do exits[start] = possible_exits[:]

		pq.clear(q)
		clear(vis)
	}

	sub := total_size / room.size
	for offset in 0 ..< room.size {
		// top entry
		name := room.recursive[offset]
		for entry in solved[name] {
			if entry.y != 0 do continue
			pos := [2]int{entry.x + offset * sub, 0}
			dijkstra(room, rooms, solved, &q, &vis, pos, &exits, total_size, level)
		}

		// bottom entry
		name = room.recursive[(room.size - 1) * room.size + offset]
		for entry in solved[name] {
			if entry.y != sub - 1 do continue
			pos := [2]int{entry.x + offset * sub, total_size - 1}
			dijkstra(room, rooms, solved, &q, &vis, pos, &exits, total_size, level)
		}

		// left entry
		name = room.recursive[offset * room.size]
		for entry in solved[name] {
			if entry.x != 0 do continue
			pos := [2]int{0, entry.y + offset * sub}
			dijkstra(room, rooms, solved, &q, &vis, pos, &exits, total_size, level)
		}

		// right entry
		name = room.recursive[room.size - 1 + offset * room.size]
		for entry in solved[name] {
			if entry.x != sub - 1 do continue
			pos := [2]int{total_size - 1, entry.y + offset * sub}
			dijkstra(room, rooms, solved, &q, &vis, pos, &exits, total_size, level)
		}
	}

	return exits
}

solved12p1 :: proc(input: string) {
	rooms := parse_rooms(input)
	defer delete(rooms)
	defer for _, v in rooms {delete(v.mundane); delete(v.recursive)}


	size := rooms['T'].size
	REC := 0
	for i in 0 ..< REC do size *= rooms['T'].size

	solved := make(map[byte]SolvedRoom)
	defer delete(solved)
	for k, v in rooms {
		solved[k] = shortest_paths(v, rooms, size, REC)
	}

	new_solved := make(map[byte]SolvedRoom)
	for i in 0 ..< 9 {
		size *= rooms['T'].size
		for k, room in rooms {
			new_solved[k] = shortest_higher_level(room, rooms, solved, size, i + 1)
		}
		clear(&solved)
		solved, new_solved = new_solved, solved
	}

	min_distance := max(int)
	for _, paths in solved['T'] {
		for d in paths {
			min_distance = min(min_distance, d.distance)
		}
	}
	fmt.printfln("p1: %d", min_distance)
}
