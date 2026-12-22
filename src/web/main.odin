// Browser layer: hands each view to the page, takes choices, keeps the game in progress and the five slots.
#+build js
package main

import "base:runtime"
import "destiny:game"

foreign import page "page"
@(default_calling_convention = "contextless")
foreign page {
	begin :: proc(clear: bool) ---
	add_line :: proc(style: i32, text: string) ---
	set_title :: proc(text: string) ---
	add_choice :: proc(text: string) ---
	finish :: proc() ---
	fetch :: proc(slot: i32, buf: [^]u8, cap: i32) -> i32 --- // slot 0 is the game in progress
	store :: proc(slot: i32, text: string) --- // "" forgets it
	clock :: proc(buf: [^]u8, cap: i32) -> i32 ---
}

ctx: runtime.Context
state: game.Game

main :: proc() {
	ctx = context
	for &slot, i in state.slots do slot.count = int(fetch(i32(i + 1), raw_data(slot.bytes[:]), i32(len(slot.bytes))))
	buf: [80]u8
	game.load_game(&state, string(buf[:fetch(0, raw_data(buf[:]), i32(len(buf)))]))
	game.start(&state)
	show()
}

@(export)
choose :: proc "c" (index: i32) {
	context = ctx
	state.now.count = int(clock(raw_data(state.now.bytes[:]), 60))
	game.choose(&state, int(index))
	show()
}

show :: proc() {
	buf: [80]u8
	store(0, game.save_game(&state, buf[:]))
	if slot := state.changed; slot >= 0 do store(i32(slot + 1), game.get_text(&state.slots[slot]))
	v := &state.view
	begin(v.clear)
	for line in v.lines[:v.count] do add_line(i32(line.style), line.text)
	set_title(v.title)
	for choice in v.choices[:v.options] do add_choice(choice.text)
	finish()
}
