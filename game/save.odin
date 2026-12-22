// A game as text: version, place, speech, about, met, then for each of the five 0 (Master Leo has the package),
// 1 (Alex has it) or 2 (delivered), then the carried packages in order. A slot adds "|" and when it was written.
// Raise SAVE_VERSION if the town, the speeches or the fields change.
package game

import "core:fmt"
import "core:strconv"
import "core:strings"

SAVE_VERSION :: 1

// "" when no game is being played.
save_game :: proc(g: ^Game, buf: []u8) -> string {
	if !g.playing do return ""
	w := &g.world
	b := strings.builder_from_bytes(buf)
	fmt.sbprintf(&b, "%d %d %d %d %d", SAVE_VERSION, int(w.here), int(w.speech), int(w.about), int(w.met))
	for p in Person do fmt.sbprintf(&b, " %d", int(p in w.taken) + int(p in w.delivered))
	for p in w.carried[:w.carrying] do fmt.sbprintf(&b, " %d", int(p))
	return strings.to_string(b)
}

load_game :: proc(g: ^Game, text: string) -> bool {
	w, ok := parse_game(text)
	if ok {
		g.world = w
		g.playing = true
	}
	return ok
}

parse_game :: proc(text: string) -> (w: World, ok: bool) {
	fields: [10 + len(Person)]int
	count := 0
	rest := text
	for word in strings.split_iterator(&rest, " ") {
		if count == len(fields) do return
		fields[count] = strconv.parse_int(word, 10) or_return
		if fields[count] < 0 do return
		count += 1
	}
	if count < 10 || fields[0] != SAVE_VERSION || fields[1] >= len(Place) || fields[2] >= len(Speech) do return
	if fields[3] >= len(Person) || fields[4] > 1 do return
	w.here = Place(fields[1])
	w.speech = Speech(fields[2])
	w.about = Person(fields[3])
	w.met = fields[4] == 1
	for p in Person {
		state := fields[5 + int(p)]
		if state > 2 do return
		if state > 0 do w.taken += {p}
		if state > 1 do w.delivered += {p}
	}
	carried: bit_set[Person]
	for f in fields[10:count] {
		if f >= len(Person) do return
		carried += {Person(f)}
		w.carried[w.carrying] = Person(f)
		w.carrying += 1
	}
	ok = carried == w.taken - w.delivered && w.carrying == card(carried) && (!w.met || w.delivered == ALL) && speech_fits(&w)
	return
}

// Whether this could be said to Alex here and now.
@(private)
speech_fits :: proc(w: ^World) -> bool {
	home := w.here == .Home
	p, lives := resident(w.here)
	visiting := lives && p == w.about
	switch w.speech {
	case .None: return true
	case .Leo, .Eldorin: return home
	case .Klordicus_1, .Klordicus_2, .Klordicus_3: return home && w.met
	case .Tasks: return home && w.delivered != ALL
	case .Task, .Accept: return home && w.about not_in w.taken
	case .Greeting: return visiting && p not_in w.delivered
	case .Standing, .Thanks: return visiting && p in w.delivered
	case .Meeting_1, .Meeting_2: return w.here == .Town_Square && w.delivered == ALL && !w.met
	}
	return false
}

@(private)
save_slot :: proc(g: ^Game, slot: int) {
	buf: [80]u8
	game_text := save_game(g, buf[:])
	set_text(&g.slots[slot], fmt.tprintf("%s|%s", game_text, get_text(&g.now)))
	g.changed = slot
}

@(private)
load_slot :: proc(g: ^Game, slot: int) -> bool {
	w, _, ok := parse_slot(get_text(&g.slots[slot]))
	if !ok do return false
	g.world = w
	g.playing = true
	return true
}

@(private)
parse_slot :: proc(text: string) -> (w: World, stamp: string, ok: bool) {
	bar := strings.index_byte(text, '|')
	if bar < 0 do return
	w, ok = parse_game(text[:bar])
	return w, text[bar + 1:], ok
}
