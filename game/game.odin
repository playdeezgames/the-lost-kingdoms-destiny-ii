// The Lost Kingdom's Destiny II: the town, the talking and the menus. No JS in this package.
// `choose` runs one menu choice and leaves what the page should show in `view`: whether to clear the page,
// lines to add, and a title with the choices.
package game

import "core:fmt"

Person :: enum u8 {Thalia, Selene, Gareth, Marcus, Marten} // the five who get packages

Place :: enum u8 {
	Whisperwind_Lane, North_Lane, East_Lane, Home, Town_Square,
	Thalias_House, Selenes_House, Gareths_House, Marcuss_House, Martens_House,
}

Direction :: enum u8 {North, East, South, West}
Route :: struct {direction: Direction, to: Place}

@(rodata)
PLACE_NAMES := [Place]string {
	.Whisperwind_Lane = "Whisperwind Lane", .North_Lane = "North Whisperwind Lane", .East_Lane = "East Whisperwind Lane",
	.Home = "Home", .Town_Square = "Town Square", .Thalias_House = "Thalia's House", .Selenes_House = "Selene's House",
	.Gareths_House = "Gareth's House", .Marcuss_House = "Marcus's House", .Martens_House = "Mårten's House",
}

// In the order the original lists them.
routes :: proc(place: Place) -> []Route {
	@(static, rodata) lane := []Route{{.South, .Home}, {.North, .North_Lane}, {.East, .East_Lane}, {.West, .Gareths_House}}
	@(static, rodata) north := []Route{{.South, .Whisperwind_Lane}, {.West, .Marcuss_House}, {.East, .Selenes_House}, {.North, .Town_Square}}
	@(static, rodata) east := []Route{{.West, .Whisperwind_Lane}, {.South, .Thalias_House}, {.North, .Martens_House}}
	@(static, rodata) home := []Route{{.North, .Whisperwind_Lane}}
	@(static, rodata) square := []Route{{.South, .North_Lane}}
	@(static, rodata) thalia := []Route{{.North, .East_Lane}}
	@(static, rodata) selene := []Route{{.West, .North_Lane}}
	@(static, rodata) gareth := []Route{{.East, .Whisperwind_Lane}}
	@(static, rodata) marcus := []Route{{.East, .North_Lane}}
	@(static, rodata) marten := []Route{{.South, .East_Lane}}
	switch place {
	case .Whisperwind_Lane: return lane
	case .North_Lane: return north
	case .East_Lane: return east
	case .Home: return home
	case .Town_Square: return square
	case .Thalias_House: return thalia
	case .Selenes_House: return selene
	case .Gareths_House: return gareth
	case .Marcuss_House: return marcus
	case .Martens_House: return marten
	}
	return nil
}

// Whose house this is, if one of the five lives here.
resident :: proc(place: Place) -> (Person, bool) {
	if place < .Thalias_House do return {}, false
	return Person(u8(place) - u8(Place.Thalias_House)), true
}

@(rodata)
DIRECTION_NAMES := [Direction]string{.North = "North", .East = "East", .South = "South", .West = "West"}

// What is being said to Alex. Task to Thanks are about one person (`World.about`).
Speech :: enum u8 {
	None,
	Leo, Eldorin, Klordicus_1, Klordicus_2, Klordicus_3, Tasks, // Master Leo, at home
	Task, Accept,
	Greeting, Standing, Thanks, // the five, at their houses
	Meeting_1, Meeting_2, // Dar Klordicus, in the town square
}

// Everything that is saved.
World :: struct {
	here:      Place,
	speech:    Speech,
	about:     Person,
	taken:     bit_set[Person], // packages Master Leo has handed over
	delivered: bit_set[Person], // and the ones that got there
	met:       bool, // Dar Klordicus has said his piece
	carried:   [len(Person)]Person, // the packages in hand, oldest first
	carrying:  int,
}

Screen :: enum u8 {Title, Main_Menu, Abandon, Load, Save, Look, Talk, Move, Inventory, Inspect, Describe, Read}
Style :: enum u8 {Text, Heading, You} // the page's CSS classes, in this order

Action :: enum u8 {
	To_Menu, Embark, To_Load, Load, To_Save, Save, To_Abandon, Abandon, Continue,
	To_Talk, To_Move, To_Inventory, To_Inspect, To_Describe,
	Talk, Move, Read_Item, Read_Statue, Read_Alex, Read_Other,
	Say, Take, Deliver, Met,
}

Choice :: struct {
	text:   string,
	action: Action,
	index:  u8, // a slot, a route or a carried package
	speech: Speech, // what comes next, for Say, Take, Deliver and Met
	about:  Person,
}

View :: struct {
	clear:   bool,
	lines:   [24]Line,
	count:   int,
	title:   string,
	choices: [10]Choice,
	options: int,
}
Line :: struct {style: Style, text: string}

SLOTS :: 5
Game :: struct {
	playing: bool,
	world:   World,
	screen:  Screen,
	view:    View,
	now:     Text, // the page's clock, as it writes it; stamped on a save
	slots:   [SLOTS]Text,
	changed: int, // the slot just written, or -1
}
Text :: struct {bytes: [160]u8, count: int}

set_text :: proc(t: ^Text, s: string) {t.count = copy(t.bytes[:], s)}
get_text :: proc(t: ^Text) -> string {return string(t.bytes[:t.count])}

ALL :: bit_set[Person]{.Thalia, .Selene, .Gareth, .Marcus, .Marten}
NEVER_MIND :: "Never Mind"

start :: proc(g: ^Game) {
	g.changed = -1
	if g.playing {
		look(g)
	} else {
		title(g)
	}
}

// Strings in the view live in the temporary allocator until the next choice.
choose :: proc(g: ^Game, index: int) {
	g.changed = -1
	if index < 0 || index >= g.view.options do return
	c := g.view.choices[index]
	said: [160]u8 // the choice's text may be about to be freed
	said_text := string(said[:copy(said[:], c.text)])
	free_all(context.temp_allocator)
	g.view = {}
	w := &g.world
	switch c.action {
	case .To_Menu: main_menu(g)
	case .Embark:
		g.world = {here = .Home}
		g.playing = true
		look(g)
	case .To_Load: slot_menu(g, .Load)
	case .To_Save: slot_menu(g, .Save)
	case .Load:
		if load_slot(g, int(c.index)) {
			look(g)
		} else {
			main_menu(g)
		}
	case .Save:
		save_slot(g, int(c.index))
		main_menu(g)
	case .To_Abandon:
		ask(g, .Abandon, "[red]Are you sure you want to abandon the game?[/]")
		offer(g, {text = "No", action = .To_Menu})
		offer(g, {text = "Yes", action = .Abandon})
	case .Abandon:
		g.playing = false
		g.world = {}
		main_menu(g)
	case .Continue: look(g)
	case .To_Talk:
		ask(g, .Talk, "Talk To:")
		offer(g, {text = NEVER_MIND, action = .Continue})
		offer(g, {text = other_name(w.here), action = .Talk})
	case .To_Move:
		ask(g, .Move, "[olive]Move Which way?[/]")
		offer(g, {text = NEVER_MIND, action = .Continue})
		for r, i in routes(w.here) do offer(g, {text = DIRECTION_NAMES[r.direction], action = .Move, index = u8(i)})
	case .To_Inventory:
		ask(g, .Inventory, "[olive]Yer inventory:[/]")
		offer(g, {text = NEVER_MIND, action = .Continue})
		for p, i in w.carried[:w.carrying] do offer(g, {text = PACKAGE_NAME[p], action = .Read_Item, index = u8(i)})
	case .To_Inspect:
		ask(g, .Inspect, "[olive]Inspect what?[/]")
		offer(g, {text = NEVER_MIND, action = .Continue})
		offer(g, {text = STATUE_NAME, action = .Read_Statue})
	case .To_Describe:
		ask(g, .Describe, "[olive]Describe whom?[/]")
		offer(g, {text = NEVER_MIND, action = .Continue})
		offer(g, {text = "Alex", action = .Read_Alex})
		if other := other_name(w.here); other != "" do offer(g, {text = other, action = .Read_Other})
	case .Talk:
		if p, lives := resident(w.here); lives {
			say(g, p in w.delivered ? .Standing : .Greeting, p)
		} else {
			say(g, .Leo)
		}
	case .Move: move(g, routes(w.here)[c.index].to)
	case .Read_Item:
		p := w.carried[c.index]
		add_line(g, .Text, fmt.tprintf("[olive]%s:[/]", PACKAGE_NAME[p]))
		read(g, PACKAGE[p])
	case .Read_Statue: read(g, STATUE)
	case .Read_Alex: read(g, ALEX)
	case .Read_Other:
		p, lives := resident(w.here)
		read(g, lives ? PERSON[p] : MASTER_LEO)
	case .Say, .Take, .Deliver, .Met:
		add_line(g, .You, fmt.tprintf("[blue]You[/]: %s", said_text))
		#partial switch c.action {
		case .Take:
			w.taken += {c.about}
			w.carried[w.carrying] = c.about
			w.carrying += 1
		case .Deliver:
			w.delivered += {c.about}
			for p, i in w.carried[:w.carrying] {
				if p != c.about do continue
				copy(w.carried[i:], w.carried[i + 1:])
				w.carrying -= 1
				break
			}
		case .Met: w.met = true
		}
		if c.speech == .None {
			w.speech = .None
			look(g)
		} else {
			say(g, c.speech, c.about)
		}
	}
}

@(private)
move :: proc(g: ^Game, to: Place) {
	w := &g.world
	w.here = to
	if to == .Town_Square && w.delivered == ALL && !w.met {
		say(g, .Meeting_1)
	} else {
		look(g)
	}
}

@(private)
other_name :: proc(here: Place) -> string {
	if p, lives := resident(here); lives do return PERSON_NAMES[p]
	return here == .Home ? "Master Leo" : ""
}

// Where Alex is, or whatever is being said there.
@(private)
look :: proc(g: ^Game) {
	w := &g.world
	if w.speech != .None {
		say(g, w.speech, w.about)
		return
	}
	g.view = {clear = true}
	add_line(g, .Text, "Yer Character: Alex")
	add_line(g, .Text, fmt.tprintf("Location: %s", PLACE_NAMES[w.here]))
	other := other_name(w.here)
	if other != "" do add_line(g, .Text, fmt.tprintf("Other Characters:\n    %s", other))
	statue := w.here == .Town_Square
	if statue do add_line(g, .Text, "Features:\n    " + STATUE_NAME)
	exits := "Exits:"
	for r in routes(w.here) do exits = fmt.tprintf("%s\n    %s to %s", exits, DIRECTION_NAMES[r.direction], PLACE_NAMES[r.to])
	add_line(g, .Text, exits)
	ask(g, .Look, "[olive]Now What?[/]")
	if other != "" do offer(g, {text = "Talk...", action = .To_Talk})
	offer(g, {text = "Move...", action = .To_Move})
	if w.carrying > 0 do offer(g, {text = "Inventory", action = .To_Inventory})
	if statue do offer(g, {text = "Inspect...", action = .To_Inspect})
	offer(g, {text = "Describe...", action = .To_Describe})
	offer(g, {text = "Menu", action = .To_Menu})
}

@(private)
say :: proc(g: ^Game, speech: Speech, about: Person = {}) {
	w := &g.world
	w.speech = speech
	w.about = about
	reply :: proc(g: ^Game, text: string, next: Speech = .None, action: Action = .Say, about: Person = {}) {
		offer(g, {text = text, action = action, speech = next, about = about})
	}
	text: string
	ask(g, .Read, "[olive]You say...[/]")
	switch speech {
	case .None:
	case .Leo:
		text = LEO_ROOT
		reply(g, ASK_ELDORIN, .Eldorin)
		if w.met do reply(g, ASK_KLORDICUS, .Klordicus_1)
		if w.delivered != ALL do reply(g, ASK_TASKS, .Tasks)
		reply(g, LEO_BYE)
	case .Eldorin:
		text = ELDORIN
		reply(g, SOMETHING_ELSE, .Leo)
	case .Klordicus_1:
		text = KLORDICUS_1
		reply(g, KLORDICUS_REPLY_1, .Klordicus_2)
	case .Klordicus_2:
		text = KLORDICUS_2
		reply(g, KLORDICUS_REPLY_2, .Klordicus_3)
	case .Klordicus_3:
		text = KLORDICUS_3
		reply(g, "...", .Leo)
	case .Tasks:
		text = TASKS
		for p in Person do if p not_in w.taken do reply(g, TAKE[p], .Task, about = p)
		reply(g, SOMETHING_ELSE, .Leo)
	case .Task:
		text = TASK[about]
		reply(g, "You can count on me!", .Accept, about = about)
		reply(g, "Maybe later...", .Tasks)
	case .Accept:
		text = ACCEPT[about]
		reply(g, "I will!", .None, .Take, about)
	case .Greeting:
		text = GREETING[about]
		if about in w.taken do reply(g, "Delivery for you!", .Thanks, .Deliver, about)
		reply(g, "Nice to meet you.")
	case .Standing:
		text = STANDING[about]
		reply(g, "Nothing right now, thanks!")
	case .Thanks:
		text = THANKS[about]
		reply(g, "Yer welcome!")
	case .Meeting_1:
		text = MEETING_1
		reply(g, MEETING_REPLY, .Meeting_2)
	case .Meeting_2:
		text = MEETING_2
		reply(g, "...", .None, .Met)
	}
	add_line(g, .Text, text)
}

@(private)
read :: proc(g: ^Game, text: string) {
	add_line(g, .Text, text)
	ask(g, .Read, "")
	offer(g, {text = "Ok", action = .Continue})
}

@(private)
title :: proc(g: ^Game) {
	g.view = {clear = true}
	add_line(g, .Heading, "The Lost Kingdom's Destiny ][")
	add_line(g, .Text, "A Production of TheGrumpyGameDev")
	ask(g, .Title, "")
	offer(g, {text = "Ok", action = .To_Menu})
}

@(private)
main_menu :: proc(g: ^Game) {
	g.view = {clear = true}
	ask(g, .Main_Menu, "[olive]Main Menu:[/]")
	if g.playing {
		offer(g, {text = "Continue", action = .Continue})
		offer(g, {text = "Save...", action = .To_Save})
		offer(g, {text = "Abandon Game", action = .To_Abandon})
	} else {
		offer(g, {text = "Embark!", action = .Embark})
		offer(g, {text = "Load...", action = .To_Load})
	}
}

@(private)
slot_menu :: proc(g: ^Game, screen: Screen) {
	loading := screen == .Load
	ask(g, screen, loading ? "[olive]Load Game From...[/]" : "[olive]Save Game To...[/]")
	offer(g, {text = NEVER_MIND, action = .To_Menu})
	for i in 0 ..< SLOTS {
		text := fmt.tprintf("Slot %d", i + 1)
		if _, stamp, ok := parse_slot(get_text(&g.slots[i])); ok {
			text = fmt.tprintf("%s (Last Written To %s)", text, stamp)
		} else if loading {
			continue
		}
		offer(g, {text = text, action = loading ? .Load : .Save, index = u8(i)})
	}
}

@(private)
ask :: proc(g: ^Game, screen: Screen, title_text: string) {
	g.screen = screen
	g.view.title = title_text
}

@(private)
offer :: proc(g: ^Game, c: Choice) {
	g.view.choices[g.view.options] = c
	g.view.options += 1
}

@(private)
add_line :: proc(g: ^Game, style: Style, text: string) {
	g.view.lines[g.view.count] = {style, text}
	g.view.count += 1
}
