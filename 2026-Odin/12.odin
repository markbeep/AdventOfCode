package main

import "core:fmt"
import "core:math"
import "core:os"
import "core:strconv"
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

rec_get :: proc(room: Room, room_map: map[byte]Room, x, y: int, level: int = 0) -> bool {
	// fmt.printfln("get x=%d y=%d l=%d", x, y, level)
	if level == 0 do return room.mundane[y * room.size + x]
	current_size := room.size
	for i in 0 ..< (level - 1) do current_size *= room.size
	next_room := room.recursive[(y / current_size) * room.size + (x / current_size)]
	return rec_get(room_map[next_room], room_map, x % current_size, y % current_size, level - 1)
}

SolvedRoom :: struct {
	name:     byte,
	distance: Maybe(int), // min distance L->R if a path exists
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


solved12p1 :: proc(input: string) {
	rooms := parse_rooms(input)
	defer delete(rooms)
	defer for _, v in rooms {delete(v.mundane); delete(v.recursive)}


	// test print 2-recursive room structure:
	size := rooms['T'].size
	REC := 2
	for i in 0 ..< REC do size *= rooms['T'].size
	for y in 0 ..< size {
		for x in 0 ..< size {
			is_dot := rec_get(rooms['T'], rooms, x, y, REC)
			fmt.print(is_dot ? '.' : '#')
		}
		fmt.println()
	}

}
