# Look and motion

The owner used version 0.1 and judged it fast but without craft. This document decides how it becomes a
pleasure to look at and to use. It wins over older words about looks in the other documents.

## Principles

1. Calm first. A dark room lit by the work inside it: a serious, precise instrument, never cute. Small text, a lot of air between groups and little inside them.
2. Colour is information. Avatars of spaces and icons of agents carry their own colour, in the tree and the breadcrumb only while the agent works; levels carry theirs; the rest is ink.
3. Everything that appears comes from somewhere, and goes back there.
4. Motion never makes a person wait. Input is accepted during every movement, and a movement can be reversed halfway.
5. A detail nobody would miss is left out. A detail everybody feels is polished until it disappears.

## Scale

| Thing | Value |
|---|---|
| Interface text | 13, secondary 12, never thin; the ladder is in [Type](#type) |
| Row of a list | 24 high; compact 22 |
| Icons | 16 in rows, 14 beside secondary words |
| Spacing | 4, 8, 12, 16, 24, 32 |
| Radius | 6 rows and controls, 10 cards inside a panel, 14 panels |
| Lines | hairlines in the border colour at low strength |

## Materials

Every surface is lit from above and takes its colours from the theme, so any theme of the desktop works. `gui.theme.Material`
says how a height looks and `gui.parts` draws it; no view sets its own shadow, rim or gradient.

| Height | What stands there | How it is told |
|---|---|---|
| The room | the ground of the window and of the Crypt | the darkest tone, with the light of the space |
| Veil | the sidebar | thin: the light of the room shows through |
| Pane | terminals, pages, cells of the Crypt | solid, a brighter upper edge, a short shadow in the gap |
| Control | buttons, fields, chosen rows | a slight fall of light and a fine rim; pressed, it sinks |
| Floating | menus, the palette, dialogs, notices | the brightest rim and the only deep shadow |

On paper the same heights are told by white sheets and real shadows. The large panels are a little darker than a menu, with
the light of the room very low on their upper edge, so what they hold leads. The chosen session of the Crypt is the same pane, raised.

## The light of the room

Behind the panes stands a soft light in the strong tone of the avatar of the current space (`avatars.strong_colour_of`), from
the side of the sidebar and as high as the space stands in the list. On the wall of the Crypt it belongs to the space of the chosen session.

- It is atmosphere. Every hue has the same brightness, and none is much more colourful than another: violet and blue are held back.
- The ground stays darker than every pane, and words on the sidebar keep the contrast of the theme where the light is strongest.
- In a theme with a colour of its own, warm paper or deep wine, the light leans to that colour, so a cold space never stains it.
- Another space brings its light over 600 ms, from the colours on screen, so walking quickly through the Crypt never flashes. Then it is still and draws nothing.
- Colours of status are always stronger than the light, which passes under the rims of the Crypt.

## Type

| Role | Size | Used for |
|---|---|---|
| Display | 30 | the one figure or sentence of an empty place |
| Title | 22 | the name of a page, a panel or the Crypt |
| Heading | 17 | sections, the breadcrumb, the spaces of the Crypt |
| Question | 18 | what is typed into the palette |
| Body, Label | 13 | everything else; Label is medium |
| Caption | 12 | secondary words |

Sizes come from these roles only. The graphics library on Linux cannot ask a font for figures of one width, so columns of
figures line up by their right edge.

## Motion

| Name | Used for | Character |
|---|---|---|
| Touch | hover, press, focus | 90 ms, ease out |
| Move | selection sliding between rows, switches, disclosure | spring, 180 ms, no overshoot |
| Arrive | panels, menus | spring, 180 ms, no overshoot, at rest by 260 ms |
| Leave | the same things going away | 160 ms, always quicker than arriving |
| Tell | bars, charts and figures reaching their value | spring, 200 ms, staggered by 18 ms over the first five, once per opening |
| Shine | the light of the room going to another space | spring, 600 ms, no overshoot |
| Zoom | between the open terminal and the wall of the Crypt | spring, 280 ms, no overshoot, at rest by about 320 ms |
| Repaint | the colours of another desktop theme | 420 ms, no overshoot |

- Panels grow out of what opened them (a row, a card, a button) and return into it. The finished panel, with its
  content, is scaled evenly from the height of that row while its centre travels to the middle; the
  dimming of the rest, up to 40 % black, follows the same progress. The panel is opaque from 35 % of the way, so
  nothing reads through it. Content is laid out once, at full size.
- Depth: behind a dialog, the palette or a large panel the window recedes to 0.985 of its size and the shade falls with the same progress. The terminal and the pages keep the size they had, so no program is resized.
- While the window waits for its core at the start it stands back the same way, and steps forward once, in 160 ms. The keyboard never waits for it.
- A menu grows out of the point or the word that opened it, and holds every key from its first frame.
- Going to the next session, the content settles from below; to the one before, from above.
- A colour that follows a spring frame by frame has no transition of its own: the library starts a transition again at every change, and the colour would wait and then jump.
- Everything in a panel is at rest at most 450 ms after the key, stagger included.
- The first moving frame is on screen within one frame of the key.
- Movements start from the present position and speed, so a second key press reverses them without a jump.
- The zoom of the Crypt is one number that carries the pane, its letters, the sidebar and the other cells, nearest first. The session gone into is drawn last, so nothing passes over it, and it lands as the terminal itself. Rims are lit only at rest: a light that travels for working, a slow breath for waiting, still for finished.
- Selection is one shape that travels, not two rows that blink. Its fill is barely above the ground with a trace of the accent, and hover is quieter still. In a floating panel or menu the chosen row is 1.2 to 1 against the panel, in dark and in light, for it is what Enter takes. Selected text in pages and terminals has its own, stronger colour.
- The selection of the sidebar never falls behind the keys. A single key moves it with Touch; a repeated key, or a second one within 120 ms, finds it in its place at once; the pointer moves it with Move.
- The Agents and the Editor views stand side by side. The one that comes is there from the first frame, alone, and slides its last 12 points; nothing of the other stays to fade, so two texts never lie over each other; turned back halfway, it goes on from where it was. With reduced motion it fades in on the ground.
- A call for attention opens a ring three times, 1.2 s each, and rests. It is not repeated for an agent that already waited when it came into view.
- Figures roll digit by digit. Bars grow from where they were, never from zero again on an update.
- The meters of the sidebar are read once a second and stay out of the way: a new reading is there in one frame. Only another level, or ten points or more, rolls, and nothing rolls within a second of typing.
- Another theme of the desktop arrives as a blend of every colour, those of the terminal and of Markdown pages included, and goes on from the colours on screen when a third one comes. The first theme is simply there, and programs in terminals hear of the new one once, at the start.
- A theme tried in the gallery of Settings is there in 160 ms.
- Reduced motion turns all of it into a fade of 90 ms. It follows the desktop unless the person chooses Full or Reduced; a desktop that does not answer means Full.
- Nothing is drawn while nothing moves. A mark that turns without end is drawn 30 times a second, and 10 times while the window has no focus. A frame of a movement costs less than 4 ms on this machine.

What keeps it so: the processor pays for each piece, about 4.5 µs, and the graphics for each large area covered twice. The light
and the shadows of panes and cells are therefore a few coloured triangles in the node that is already there, never extra layers, and a
pane has one background. A deep shadow of the library belongs to small surfaces and to the one panel that is open.

## Agents

- Top of the content: a breadcrumb, space avatar and name, a chevron, agent icon and title. No strip of tabs. Each
  part opens a small menu with its siblings. The same in the editor: folder, then file.
- Top of the sidebar: the name of the view with its actions. Then the computer: processor, memory, temperature
  and disk in one row of four, each an icon and a figure over a thin bar. Then the limit that matters most, with
  its bar, a mark where an even pace would be, and one line that says where it is heading.
- A card that waits for the person is warm amber in light and keeps the tint of the theme's own yellow in dark. Its words stay at 4.5 to 1 or more, also under the pointer.
- The tree has faint guides that bend into each child and end at the last one, as the program `tree` draws them, the avatar of each space and the logo of each agent.

An avatar comes from the name alone: trimmed and in lower case it seeds a generator, which picks the hue and the parts
of the drawing, so the same name is the same avatar on every computer and a new name is a new one. Three tones of one
hue, fixed for dark and for light grounds. `packages/avatars` holds the ten families; its golden test holds what the
approved drafts gave for twenty names in each of the nine that are drawings only. A drawn avatar is kept until its name, family, size or ground changes.

Bots, the family of who never chose one, are heads of machines: one hard outline, a dark visor and one part in the
colour of the name, on a mass that is grey with a little of that colour. The visor tells what the space does, and only
its light changes, never the head. The light repeats what the marks in the rows say, and is never the only place to
read it.

| The space | The light |
|---|---|
| has a tab that waits for the person | steady, in the amber of waiting |
| else, has a tab that works | near white; a brighter beam crosses it now and then |
| else, has a tab that ended and was not seen | steady, in the green of finished |
| else | almost out |

One light fades into the next in 200 ms, also when motion is reduced. Only one visor is crossed at a time, and each one
no more often than every five seconds. A beam waits until the person has not typed for a second. There are none in a
window without the focus, with the sidebar hidden or with reduced motion, and a window where nobody works is not woken
for them. The other families stay still.

While a space is named, its avatar stands beside the field at 48 px. Every letter fades the old one out and the new one
in within 90 ms, also when motion is reduced; the last letter always wins, so typing never waits.

The mark of Vlad is drawn from the outline in `packaging/vlad.svg`, in its red `#e5383b`, which means nothing else. It
shows at 72 px when there is no space yet, and does not move.

## Panels

| Panel | Size | Comes from |
|---|---|---|
| Last file | at most 800 wide, 64 from the top and the bottom, centred over the terminal, which stays readable around it | its row in Open files, or the breadcrumb |
| Usage | at most 1280 by 1120 and 93 % of the height, never scrolls: lists shorten and blocks give way when it is smaller | the limit in the sidebar |
| Settings | 960 by 680 at most | the three dots of the sidebar |

Escape, the same shortcut and a click outside all return a panel to where it came from.

## Questions

Every question about deleting, closing or ending something appears with the answer that goes ahead already focused,
visibly. Enter goes ahead, Escape cancels, Tab and the arrows reach the other answers. The key that brought the
question up does not answer it: a held key counts only after its release. The answer keeps the look of a destructive
action. With three answers, for unsaved text, the focused one saves. How it is kept: [the window](../window.md#questions).

## Proof

A movement is checked as a film: its frames side by side in one picture, and the numbers of its curve in tests.

## Built-in themes

The built-in themes are data in `packages/themes`: a new one is one new entry. The window, the terminal app, `vlad config`
and the gallery in Settings read them from there, and one test holds every theme to the same contrast. In the gallery the
pointer or the arrows try a theme on the whole window (`Preferences.trying`), Enter or a click keeps it and Escape goes back.
Programs in terminals hear of the new colours only when it is kept.
