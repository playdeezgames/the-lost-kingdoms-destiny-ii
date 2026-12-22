#+build !js
package game

import "core:math/rand"
import "core:strings"
import "core:testing"

new_game :: proc() -> ^Game {
	g := new(Game, context.allocator)
	start(g)
	return g
}

// Picks the choice with this text; fails if it is not offered.
pick :: proc(t: ^testing.T, g: ^Game, text: string, loc := #caller_location) -> bool {
	for c, i in g.view.choices[:g.view.options] {
		if c.text == text {
			choose(g, i)
			return true
		}
	}
	testing.expectf(t, false, "%q not offered", text, loc = loc)
	return false
}

offered :: proc(g: ^Game, text: string) -> bool {
	for c in g.view.choices[:g.view.options] do if c.text == text do return true
	return false
}

go :: proc(t: ^testing.T, g: ^Game, ways: string) {
	names := [Direction]string{.North = "N", .East = "E", .South = "S", .West = "W"}
	for i in 0 ..< len(ways) {
		pick(t, g, "Move...")
		for name, d in names do if name == ways[i:i + 1] {
			pick(t, g, DIRECTION_NAMES[d])
			break
		}
	}
}

begin :: proc(t: ^testing.T) -> ^Game {
	g := new_game()
	pick(t, g, "Ok")
	pick(t, g, "Embark!")
	return g
}

// Takes all five, delivers them, and meets Dar Klordicus.
@(test)
whole_story :: proc(t: ^testing.T) {
	g := begin(t)
	defer free(g)
	testing.expect_value(t, g.view.lines[1].text, "Location: Home")
	testing.expect_value(t, g.view.lines[2].text, "Other Characters:\n    Master Leo")
	testing.expect(t, !offered(g, "Inventory") && !offered(g, "Inspect..."))
	for p in Person {
		pick(t, g, "Talk...")
		pick(t, g, "Master Leo")
		testing.expect(t, !offered(g, ASK_KLORDICUS))
		pick(t, g, ASK_TASKS)
		pick(t, g, TAKE[p])
		testing.expect_value(t, g.view.lines[1].text, TASK[p])
		pick(t, g, "You can count on me!")
		testing.expect_value(t, g.view.lines[1].text, ACCEPT[p])
		pick(t, g, "I will!")
		testing.expect(t, offered(g, "Inventory"))
	}
	pick(t, g, "Inventory")
	testing.expect_value(t, g.view.options, 6)
	pick(t, g, PACKAGE_NAME[.Selene])
	testing.expect_value(t, g.view.lines[1].text, PACKAGE[.Selene])
	pick(t, g, "Ok")
	ways := [Person]string{.Thalia = "NES", .Marten = "NN", .Gareth = "SWW", .Marcus = "ENW", .Selene = "EE"}
	for p in ([]Person{.Thalia, .Marten, .Gareth, .Marcus, .Selene}) {
		go(t, g, ways[p])
		pick(t, g, "Talk...")
		pick(t, g, PERSON_NAMES[p])
		testing.expect_value(t, g.view.lines[0].text, GREETING[p])
		pick(t, g, "Delivery for you!")
		testing.expect_value(t, g.view.lines[1].text, THANKS[p])
		pick(t, g, "Yer welcome!")
		pick(t, g, "Talk...")
		pick(t, g, PERSON_NAMES[p])
		testing.expect_value(t, g.view.lines[0].text, STANDING[p])
		pick(t, g, "Nothing right now, thanks!")
	}
	testing.expect_value(t, g.world.carrying, 0)
	go(t, g, "WN")
	testing.expect_value(t, g.view.lines[0].text, MEETING_1)
	pick(t, g, MEETING_REPLY)
	testing.expect_value(t, g.view.lines[1].text, MEETING_2)
	pick(t, g, "...")
	pick(t, g, "Inspect...")
	pick(t, g, STATUE_NAME)
	testing.expect_value(t, g.view.lines[0].text, STATUE)
	pick(t, g, "Ok")
	go(t, g, "SN") // he only comes once
	testing.expect_value(t, g.screen, Screen.Look)
	go(t, g, "SSS")
	pick(t, g, "Talk...")
	pick(t, g, "Master Leo")
	testing.expect(t, !offered(g, ASK_TASKS))
	for text in ([]string{ASK_KLORDICUS, KLORDICUS_REPLY_1, KLORDICUS_REPLY_2, "...", ASK_ELDORIN, SOMETHING_ELSE, LEO_BYE}) do pick(t, g, text)
	testing.expect_value(t, g.screen, Screen.Look)
}

@(test)
no_meeting_before_all_five :: proc(t: ^testing.T) {
	g := begin(t)
	defer free(g)
	go(t, g, "NNN")
	testing.expect_value(t, g.screen, Screen.Look)
	testing.expect(t, offered(g, "Inspect..."))
}

@(test)
every_route_leads_back :: proc(t: ^testing.T) {
	for place in Place {
		for r in routes(place) {
			back := false
			for other in routes(r.to) do back |= other.to == place && (u8(other.direction) + 2) % 4 == u8(r.direction)
			testing.expectf(t, back, "%v %v", place, r)
		}
	}
	for p in Person {
		who, lives := resident(Place(int(Place.Thalias_House) + int(p)))
		testing.expect(t, lives && who == p)
		testing.expect(t, strings.has_prefix(PLACE_NAMES[Place(int(Place.Thalias_House) + int(p))], PERSON_NAMES[p]))
	}
}

@(test)
slots :: proc(t: ^testing.T) {
	g := begin(t)
	defer free(g)
	set_text(&g.now, "June 1, 2023")
	go(t, g, "N")
	pick(t, g, "Menu")
	pick(t, g, "Save...")
	testing.expect_value(t, g.view.options, 6)
	pick(t, g, "Slot 3")
	testing.expect_value(t, g.changed, 2)
	pick(t, g, "Abandon Game")
	pick(t, g, "No")
	pick(t, g, "Abandon Game")
	pick(t, g, "Yes")
	testing.expect(t, !g.playing)
	pick(t, g, "Load...")
	testing.expect_value(t, g.view.options, 2)
	pick(t, g, "Slot 3 (Last Written To June 1, 2023)")
	testing.expect(t, g.playing && g.world.here == .Whisperwind_Lane)
}

@(test)
bad_saves :: proc(t: ^testing.T) {
	good := "1 3 0 0 0 1 0 0 0 0 0"
	_, ok := parse_game(good)
	testing.expect(t, ok)
	for text in ([]string {
			"", "x", "2 3 0 0 0 1 0 0 0 0 0", "1 10 0 0 0 1 0 0 0 0 0", "1 3 0 0 0 1 0 0 0 0", "1 3 0 0 0 1 0 0 0 0 0 0",
			"1 3 0 0 0 1 0 0 0 0 1", "1 3 0 0 0 3 0 0 0 0", "1 3 0 0 1 0 0 0 0 0", "1 4 12 0 0 0 0 0 0 0", "1 3 9 0 0 0 0 0 0 0",
			"1 3 0 0 0 0 0 0 0 -1", "1 3 14 0 0 0 0 0 0 0", "1 3 0 0 0 0 0 0 0 0 0 1 2 3 4 0 1 2",
		}) {
		_, bad := parse_game(text)
		testing.expectf(t, !bad, "%q", text)
	}
}

// Random play: there is always something to choose, and every state survives a save.
@(test)
wandering :: proc(t: ^testing.T) {
	seen: bit_set[Speech]
	for seed in 0 ..< 20 {
		state := rand.create(u64(seed))
		context.random_generator = rand.default_random_generator(&state)
		g := begin(t)
		defer free(g)
		for _ in 0 ..< 30000 {
			if g.view.options == 0 || g.view.count == 0 && g.view.title == "" {
				testing.expect(t, false)
				break
			}
			pick_index := rand.int_max(g.view.options)
			// Starting over all the time would never get to the end.
			#partial switch g.view.choices[pick_index].action {
			case .Abandon, .Load: if rand.int_max(500) > 0 do continue
			}
			choose(g, pick_index)
			seen += {g.world.speech}
			buf: [80]u8
			text := save_game(g, buf[:])
			if text == "" do continue
			w, ok := parse_game(text)
			testing.expectf(t, ok, "%q", text)
			w.carried = g.world.carried // what is past `carrying` is not kept
			testing.expect_value(t, w, g.world)
		}
	}
	testing.expect_value(t, card(seen), len(Speech))
}
