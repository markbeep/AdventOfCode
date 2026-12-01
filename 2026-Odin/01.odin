package main

import pq "core:container/priority_queue"
import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"

ID :: struct {
	val:   u64,
	count: u8,
}

main :: proc() {
	p1 := solve(proc(a, b: ID) -> bool {return a.count > b.count})
	fmt.printfln("d1p1 = %d", p1)
	p2 := solve(proc(a, b: ID) -> bool {return a.count < b.count})
	fmt.printfln("d1p2 = %d", p2)

}

solve :: proc(less: proc(a, b: ID) -> bool) -> u64 {
	q: pq.Priority_Queue(ID)
	pq.init(pq = &q, less = less, swap = pq.default_swap_proc(ID))
	defer pq.destroy(&q)

	counts := make(map[u64]u8)
	defer delete(counts)

	data, err := os.read_entire_file_from_path("days/01.txt", context.allocator)
	if err != nil {
		fmt.printfln("failed to read file: %s", err)
		return 0
	}
	defer delete(data, context.allocator)

	it := string(data)
	for line in strings.split_lines_iterator(&it) {
		trimmed := strings.trim_space(line)
		if len(trimmed) == 0 {
			continue
		}
		val, ok := strconv.parse_u64(trimmed)
		if !ok {
			continue
		}
		counts[val] += 1
	}

	for val, count in counts {
		id := ID {
			val   = val,
			count = counts[val],
		}
		if err := pq.push(&q, id); err != nil {
			fmt.printfln("failed to add val: %s", err)
		}
	}

	return pq.pop(&q).val * pq.pop(&q).val * pq.pop(&q).val
}
