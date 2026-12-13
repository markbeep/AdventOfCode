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

@(require_results)
room_get_name :: proc(room: Room, room_map: map[byte]Room, x, y: int, level: int = 0) -> byte {
	if level == 0 do return room.recursive[y * room.size + x]
	current_size := room.size
	for i in 0 ..< (level - 1) do current_size *= room.size
	next_room := room.recursive[(y / current_size) * room.size + (x / current_size)]
	return room_get_name(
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
		smaller_level_size := total_size / room.size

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

			name := room_get_name(room, rooms, entry.pos.x, entry.pos.y, level)
			fmt.printfln("IN %c, %v, %v", name, entry.pos, level)

			lower_level_pos := [2]int {
				entry.pos.x % smaller_level_size,
				entry.pos.y % smaller_level_size,
			}
			off_x, off_y := entry.pos.x / smaller_level_size, entry.pos.y / smaller_level_size

			for exit in solved[name][lower_level_pos] {
				actual_exit_pos := [2]int {
					exit.pos.x + smaller_level_size * off_x,
					exit.pos.y + smaller_level_size * off_y,
				}
				if actual_exit_pos.y > 0 && actual_exit_pos.y < entry.pos.y {
					whats_there := room_get_name(
						room,
						rooms,
						actual_exit_pos.x,
						actual_exit_pos.y - 1,
						level,
					)
					fmt.printfln(
						"=> OUT %c to %c, %v, %v",
						name,
						whats_there,
						actual_exit_pos,
						level,
					)
				}
				pq.push(q, DistanceNode{actual_exit_pos, entry.distance + exit.distance})
			}

			// // TODO: Huge coordinates mess. Fix
			// lower_size := total_size / room.size
			// adjusted_pos := [2]int{entry.pos.x % lower_size, entry.pos.y % lower_size}
			// x_off, y_off := entry.pos.x / lower_size, entry.pos.y / lower_size
			// for exit in solved[name][adjusted_pos] {
			// 	exit_pos := [2]int{exit.pos.x + x_off, exit.pos.y + y_off}
			// 	pq.push(q, DistanceNode{exit_pos, exit.distance})
			// }
			// for d in Delta {
			// 	n := cur.pos + d
			// 	if n.x < 0 || n.y < 0 || n.x >= total_size || n.y >= total_size do continue
			// 	if room_get(room, room_map, n.x, n.y, level) do pq.push(q, {n, cur.distance + 1})
			// }
		}

		if len(possible_exits) == 0 do delete(possible_exits)
		else do exits[start] = possible_exits[:]

		pq.clear(q)
		clear(vis)
	}

	// Idea: start on every node and compute new SolvedRoom
	// lt, rt, lb, rb: [2]int =
	// 	{0, 0}, {room.size - 1, 0}, {0, room.size - 1}, {room.size - 1, room.size - 1}

	// dijkstra(room, rooms, solved, &q, &vis, lt, &exits, total_size, level)
	// dijkstra(room, rooms, solved, &q, &vis, rt, &exits, total_size, level)
	// dijkstra(room, rooms, solved, &q, &vis, lb, &exits, total_size, level)
	// dijkstra(room, rooms, solved, &q, &vis, rb, &exits, total_size, level)


	smaller_level_size := total_size / room.size
	for offset in 1 ..< room.size - 1 {
		name := room.recursive[offset * room.size]
		// all starts on the left side
		for entry in solved[name] {
			if entry.x != 0 do continue
			fmt.printfln("ENTRY for %c (off=%d): %v", name, offset, entry)
			pos := [2]int{0, entry.y + offset * smaller_level_size}
			dijkstra(room, rooms, solved, &q, &vis, pos, &exits, total_size, level)
		}


		// top, left, right, bot: [2]int =
		// 	{offset, 0}, {0, offset}, {room.size - 1, offset}, {offset, room.size - 1}
		// dijkstra(room, rooms, solved, &q, &vis, left, &exits, total_size, level)
		// dijkstra(room, rooms, solved, &q, &vis, right, &exits, total_size, level)
		// dijkstra(room, rooms, solved, &q, &vis, bot, &exits, total_size, level)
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

	fmt.println(size)

	solved := make(map[byte]SolvedRoom)
	defer delete(solved)

	// fmt.printfln("%v", shortest_paths(rooms['T'], rooms, size, REC))
	for k, v in rooms {
		solved[k] = shortest_paths(v, rooms, size, REC)
		fmt.printfln("%c: %v", k, shortest_paths(v, rooms, size, REC))
	}

	sol := shortest_higher_level(rooms['T'], rooms, solved, size * rooms['T'].size, REC + 1)
	fmt.println("SOL", sol)
}
