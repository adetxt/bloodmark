# The bloodmark manual

What the app does in detail, one part at a time. For what it is and how to install it, see the [README](../README.md).

## Your files

- Edits save about two seconds after you stop typing, and the file keeps its creation date.
- Before it writes a note, bloodmark puts the new text in `~/Library/Application Support/bloodmark/recovery`,
  and removes it once the note is saved. If a save fails or is cut off, the text goes back into the note the
  next time you open the vault. If the note was edited since, you pick between the two as described below.
- Before a save replaces a note's text, that text is kept as an earlier version, at most one every five minutes,
  for 7 days and up to 50 per note. "Open version history" in a note's menu or the command list shows them, and can restore
  or copy one. They are in `~/Library/Application Support/bloodmark/history`, not in the vault; settings can turn this off.
  Versions kept by Obsidian's own File recovery aren't read.
- Changes other programs make in the vault show up within a few seconds, because the system (FSEvents on a Mac) tells bloodmark about them.
  The whole vault is also checked once a minute, for changes the system doesn't tell of, such as another computer's on a network drive.
- If a note changed on disk while you were writing in it, edits to different lines are merged when it is saved.
  If both changed the same lines, the note keeps what is on disk and your version goes to `.bloodmark/conflicts` in the vault,
  a hidden folder that the search and the file list leave out. A strip over the note then opens both side by side:
  keep yours, keep theirs, or edit a text made of both. The copy is removed once you have picked, and the version
  you didn't keep becomes an earlier version of the note.
- An open note without unsaved edits just follows the file.

![Two versions of a note side by side, with buttons to keep mine, keep theirs or edit the result](images/conflict-compare.png)

- Deleted notes and folders move to `.trash` in the vault.
- Renaming or moving a note, folder or attachment updates the links and canvas cards that would otherwise break, or lead to another
  file of the same name. Only the address in a link changes, and bloodmark uses the shortest path by default, or the vault's "New link format" setting if it has one from Obsidian.
- bloodmark has its own look, after blood-lang.org: black, red ink stamps and one fixed-width typeface, with a light side.
  "Colors" in the settings can use the vault's Obsidian theme
  instead, with the CSS snippets switched on there and the accent color.
  Fonts, spacing, a theme's options and rules for single parts of the window aren't read. For Minimal, its standard colors
  and heading sizes are built in. `Change theme` in the command list picks another installed theme, for bloodmark only.
- Start with a new vault or any folder of Markdown files. If the vault has a `.obsidian` folder, bloodmark reads that for the theme, daily notes, templates, homepage, graph settings, hotkeys, bookmarks, slash commands, and where attachments go. It never writes there.
- "Notes" in the settings has the daily notes folder, name and template, the templates folder and the first note to open.
  One you haven't changed follows `.obsidian`.
- What you set in bloodmark, the open tabs and panes, and bookmarks made here are kept in `~/Library/Application Support/bloodmark/vaults`,
  one file per vault, so Obsidian doesn't see them. These files are also the list of your vaults.

## Going online

bloodmark doesn't go online unless you ask it to, in one of three ways. Agents you chat with go online themselves.

"Web pages on a canvas" in the settings loads the pages that the link
cards on an open canvas lead to, with their styles and pictures. Those sites see your internet address, as they do when you
open them in a browser. No cookies are sent or kept, and no scripts of the page run. Links you click open in your browser.

`Check for Updates…` in the bloodmark menu, or `Check for updates` in the command palette, asks GitHub for the newest release. "Check for updates" in the settings does that once a day while
the vault is open; it is off until you turn it on. GitHub sees your internet address, but not your version or anything about your notes. A newer version shows in the
bar at the bottom and in `About bloodmark`. `download` there gets it from GitHub; nothing is downloaded until you ask. bloodmark checks the file against the
checksum published with it, and `restart to update` saves your notes, replaces the app and opens the vault again. If the app can't be replaced, the old one stays.
Windows of other vaults keep running the old version until you close them.
`About bloodmark` in the same menu shows the version you have.

Opening **Settings → Agents → Chat agents** asks for [what is left of your plans](#chat-in-the-right-sidebar). If Command Code is installed and signed in, bloodmark asks its server itself, with your Command Code key.

## Tabs and panes

- Run `Split right` or `Split down`, or drag a tab to the edge of a pane. Drag the line between panes to resize them.
- ⌘-click opens a link in a new tab and ⌘⌥-click opens it to the right. ⌘⇧T brings back a closed tab.
- The tabs, panes and sidebars come back the next time you open the vault.

## Writing

- Tags, note names and the headings of a linked note (after `[[Note#`) are suggested as you type. Settings can turn on `/` for commands.
- Math between `$` or `$$` is drawn, and so are footnotes, callouts and embedded notes, headings and pictures. A formula bloodmark can't draw stays as text.
- Point at a heading, list or callout for the arrow that folds it. Folds last until you quit.
- Hold ⌘ over a link to see the note it leads to.
- `Extract current selection` moves the selected text to another note and leaves a link.

## Pictures, PDFs, sound and video

- Paste a picture or files copied in Finder into a note, or run `Insert attachment` to pick some. They are copied to the top folder of the vault by default, or to the folder set in
  the vault's Obsidian settings under "Default location for new attachments", and linked the way its settings for links say. Files can't be dragged in from Finder.
- PDFs open in a tab, and `![[File.pdf#page=3]]` shows a page in a note. Pinch or ⌘-scroll to zoom. Text in a PDF can't be selected or searched.
- Sounds play in a tab, in a note and on a canvas card. Click the line to move to another place.
- Videos show a still. Click it to play the video in your Mac's own player.

macOS draws the pages and stills and plays the sound, so a format it doesn't know can't be shown.

## Export to PDF

`Export to PDF`, in a note's menu or the command list, asks for the paper size and where to save. Text can be selected and web
links work. The fonts used are put into the file: OpenMono Kinky, Anton, and STIX Two Math, Arial Unicode or Apple Color Emoji
where a note needs them.

## Search

`Search everything` looks in one box for names of files, headings, words in notes, tags and commands, and makes a note
when no note has that name. ↑ and ↓ pick, return opens, and escape puts it away. With nothing typed it lists what changed last.
It opens with the keys the vault gives the Omnisearch or Vault search plugin in Obsidian, or with keys chosen in settings.

Search takes words, `"a phrase"`, `/a pattern/`, `OR`, `-` and brackets, and the fields `file:`, `path:`, `content:`, `tag:`,
`line:`, `block:`, `section:`, `task:`, `task-todo:`, `task-done:`, `match-case:` and `ignore-case:`. `[status]` finds notes with that property,
`[status:open]` those with that value. The graph's filter and groups read the same searches.

## The window

- The dock along the bottom goes to a note, runs a command, and opens today's note, the graph and templates. At its right end is how the open note is.
- The left column has the vault: its files, search, tags and bookmarks.
- The rail at the right edge picks what the margin shows: backlinks, outgoing links, the outline, properties, a calendar or the local graph. Click the lit one to put the margin away.
- The open note is stamped red in the file list. A red square in a tab marks a note that isn't saved yet.
- An empty tab lists the files changed last.

## Sidebars

- Files can be sorted by name, or by when they were changed or made.
- Right-click a file or folder to bookmark it. Obsidian's bookmarks are listed too. Taking one off here leaves it in Obsidian.
- Under a note's backlinks, "Unlinked mentions" lists notes that name it without a link. The button beside each one makes the link.
- Outgoing links lists what a note links to, and the links to notes that don't exist yet.

## Settings

⌘, opens the settings. They are kept for each vault, in six sections:

- General: checking for updates, web pages on a canvas and version history.
- Appearance: colors, light or dark, zoom, text size, pinching and line length.
- Editor: the name and properties in the page, and slash commands.
- Notes: daily notes, templates and the first note to open. Folders and notes are picked from a list. Daily notes can also go to a new folder: type its name there.
- Hotkeys: the keys for every command. Find one by its name or its keys. Giving a command keys that another one has takes them from it, and says so.
- Agents: the [chat agents](#chat-in-the-right-sidebar) on this Mac with what is left of their plans, the AI agents connected to the vault, and [how to connect one](#ai-agents).

A setting you changed has an arrow beside it that undoes that: it goes back to what the vault has in Obsidian, or to what bloodmark comes with.
If bloodmark can't save the settings, it says so and keeps trying. If it can't read the file they are in, it keeps that file, with `.damaged` after its name, and uses the settings it can still make out.

Going from dark to light and back, ink runs down the window. With "Reduce motion" on in macOS the colors change at once.
Keys start from bloodmark's defaults, with any hotkeys saved in the vault's Obsidian settings taking their place. A key given to the search of the Omnisearch or Vault search plugin opens the box that searches everything.

A pinch on a note changes its text size if Obsidian's "Quick font size adjustment" is on. "Pinch to size text" in the settings turns this on or
off for bloodmark only.

## Name and properties

A note starts with its name and its properties. Source mode shows the properties as they are written in the file.

- Click the name to rename the note. Links to it are updated.
- Click a value to write it. Enter or a click elsewhere saves, Tab saves and goes to the next property, Escape cancels. × removes an item from a list.
  The quotes, brackets, order and comments in the file stay as they were.
- Click a property's name to rename it, or its icon to change its type, or cut, copy, paste or remove it.
- "Add property" or ⌘; adds one, and so does typing `---` twice at the top of a note.
- Click "Properties" to fold them away until you quit.
- Properties that hold other properties are listed but can only be changed in source mode. If the properties can't be read at all, the note shows them as text.

A property's type comes from Obsidian, or from the values other notes give it. A type picked here is used only in bloodmark.
A text value can have several lines: Shift-Return starts a new one, and Return saves.
bloodmark follows Obsidian's settings for showing the name and the properties, read when it starts.

## Find, menus and diagrams

⌘F finds text in the open note and ⌥⌘F adds replace. Upper and lower case match each other for plain
English letters only. Replace all is one undo step.

Right-click a note, a folder, a tab, empty space in the file list or the text of a note for its menu.
Drag a note or folder in the file list to move it.

Mermaid code blocks are drawn as diagrams. In live preview, put the caret in the block to edit its source.

## Canvas

`.canvas` files open as a canvas and are saved in Obsidian's format. Anything in the file that bloodmark
doesn't know is kept, and a file it can't read is never written to.

- Double-click empty space to add a card, or a card to edit it. A note's text is written in its card and saved to the note. Double-click its name to open it.
- Double-click a property on a note's card to edit it there. Single clicks then work on the rest of that card: × removes an item, a checkbox ticks, a link or a date's link icon opens its note. Enter or a click elsewhere saves, Tab saves and goes to the next property, Escape cancels.
- The buttons at the bottom add a card, a note or media. To make a group, right-click.
- Drag cards to move them, edges to resize them, and the dots on a card's sides to draw arrows.
- Scroll to pan, and pinch or ⌘-scroll to zoom. Space-drag also pans. With a card selected, scrolling over it scrolls its text.
- Right-click for colors, labels, groups and adding notes. Delete, ⌘A, ⌘Z and the arrow keys work on cards.

A note's card starts with its name and properties. Dates are written the way your Mac's region writes them. Long text wraps to three lines.
The gear turns off snapping or makes canvases read-only until you quit, and ? lists the keys.

Link cards show the address, or a still picture of the top of the page if "Web pages on a canvas" is on. The page can't be used
or scrolled inside the card, and pages that need scripts can look empty. Double-click a link card to open it in your browser.

Right-click a note card to add a property, or one of its properties to rename, retype, cut, copy or remove it.

## Bases

`.base` files open as a table, cards, a list or a map, with filters, formulas, sorting, groups and summaries.

- Click a cell to edit that property in its note. Separate the values of a list with commas.
- Click a column header to sort, and drag its edge to resize. Both are saved in the `.base` file.
- + makes a note in the folder the view is filtered to.

Filters and formulas are edited as text: run `Toggle Live Preview/Source mode` from the command palette.
`![[Name.base]]`, `![[Name.base#View]]` and ```` ```base ```` blocks show a base inside a note, up to 50 rows.
Its table cells, sorting and views work there too, and + New makes a note. Column widths are changed in the base itself.
A base inside a note that is itself embedded can only be read.

Patterns work as in Obsidian: `/\d+/.matches(x)`, and in `replace` and `split`. A pattern that would take too long stops and says so.
A formula bloodmark can't work out shows ⚠ and the reason.

Maps are drawn from outlines inside the app, so they work offline. They have coasts, lakes, borders, countries and larger towns, but no
streets, and a view's own map tiles and marker icons aren't used. Drag to move and pinch to zoom. Scrolling zooms too in a map's
own tab, and + and − do in a note. Click a marker to open its note. In a map's own tab, pointing at one shows the note's properties.

## Graph

The graph uses the filters, colour groups and forces saved by Obsidian, if the vault has any. Drag a note to move it,
scroll or pinch to zoom at the pointer, drag the background to pan, and hover to see a note's links. The gear
changes the settings until you quit; Obsidian's saved settings stay as they are.

The wand above the graph plays a time-lapse: notes appear in the order their files were created.
Click it again to skip to the end. A tag appears with the first note that uses it.

The local graph, in the right sidebar, shows the open note and what it links to. Its gear has a depth
slider for links of links, and switches for incoming, outgoing and neighbor links.

## Plugins

bloodmark runs Lua plugins from `.bloodmark/plugins/NAME.lua` in the vault. Each command appears in
the command palette as `NAME: Command`. Plugins load when bloodmark starts.

Obsidian's plugins are JavaScript written for Obsidian itself, so they don't run here.

```lua
bloodmark.command("Collect open tasks", function(note, notes)
  local lines = {}
  for _, n in ipairs(notes) do
    for task in n.text:gmatch("%- %[ %] ([^\n]+)") do
      lines[#lines + 1] = "- [ ] " .. task .. " ([[" .. n.name .. "]])"
    end
  end
  bloodmark.create("Open tasks.md", table.concat(lines, "\n"))
end)
```

`note` is the open note (`path`, `title`, `text`, `selection`). `notes` is every note (`path`,
`name`, `text`). A command can call `insert`, `replace`, `create`, `open` and `notice`. Changes
apply only if the command finishes without an error. Plugins can't reach files, the network or
other programs.

## AI agents

### Chat in the right sidebar

Drag either sidebar’s inside edge to resize it. Bloodmark remembers the file list, chat and other right sidebar widths separately for each vault.

Choose the robot on the right or run **Open AI chat** from the command palette, and write. The agent starts with your first message. Sign in through the agent’s own command first.

| Agent | What bloodmark starts | How they talk |
| --- | --- | --- |
| Claude Code | `claude -p` | its own stream of JSON |
| Codex | `codex app-server` | its own app server |
| OpenCode | `opencode acp` | Agent Client Protocol (ACP) |
| Command Code | `commandcode acp` or `command-code acp` | Agent Client Protocol (ACP) |

Claude Code and Codex need no adapter. After installing an agent, click the refresh icon in **Settings → Agents → Chat agents**. For Claude Code, Codex and Command Code, bars there show how much is left of your plan’s limits, such as the 5-hour session and the week. bloodmark asks for them each time the settings open, and the refresh icon asks again. Claude Code and Codex answer through their own programs. For Command Code, bloodmark reads the key that `commandcode login` left in `~/.commandcode/auth.json`, sends it to `api.commandcode.ai` and nowhere else, and doesn’t keep it. OpenCode has no way to ask. The chat shows how full the conversation is, above the message box.

**Messages.** Return sends and Shift-Return starts a new line. A message sent while a reply is coming waits above the box and goes next, once there are no edits left to review. The stop button ends the reply but keeps the conversation, and puts messages that were waiting back in the box. If a message got no reply, **Try again** sends it once more.

**The vault.** The agent can look through the whole vault by itself: it searches, lists and reads files with the tools of bloodmark’s own [MCP server](#connect-an-external-agent-over-mcp), which the chat starts for it, for this vault and for reading only. With each message it is also told which files are open in tabs and which one is in front, so “this note” means that one.

**Steps.** While the agent works, a line above the reply says what it is doing, how many tools it used and for how long. Click it to unfold the steps, and click a step for the thought, or for what went into the tool and what came out. The line stays with the reply, folded again with another click. Not every model shares its thoughts.

**Mentions.** Type `@` to point at a note, canvas, base or folder by name. The arrow keys choose, Return or Tab takes the choice, and Escape puts the list away. **+** opens a list to search instead. A mention stands in the text and goes with that one message: a file with its current text, a folder with the list of its files, and a base with the rows of its first view, up to 200. Delete it like a letter. What is too long to come along, past 200 KB in all, the agent reads by itself.

**Chats.** A chat is one conversation with one agent, and every message in it goes to that same conversation. The clock in the header lists earlier chats to go on with or delete. The pencil starts a new one, and so does choosing another agent.

**Agent and model.** Both menus sit beside the send button. Opening the model menu starts the agent to ask what it offers. bloodmark remembers the model for each agent and the effort for each model in this vault.

The agent can suggest new text for a note, new notes, canvases, bases and folders, and new names or places for files and folders. The mode beside **+** says what happens to that:

- **Ask** answers without changing anything.
- **Review** is the default. Red lines leave the note and green lines go in. Accept or reject one change at a time, or decide on all of them together. Pending edits are held in memory until you decide or quit.
- **Auto** applies valid proposals immediately. It can change any note in the vault, and rename or move any file. Choosing another agent resets the mode to Review.

The text of any Markdown note can change through chat, mentioned or not. Canvases and bases that exist can be renamed and moved, but what is in them can’t change. Nothing is deleted, and a new file never replaces one that is there. Renaming rewrites the links in other notes, as it does by hand. A reply with one suggestion that can’t be carried out is turned down whole. If a note that wasn’t mentioned changed while the agent worked, Auto shows its edits instead of saving them. If a note changes during a turn, reject the stale edits and ask again. Other notes in the same batch may still be saved. Accepted edits use normal saves and version history when enabled. The agent has to return the requested edit format. An ordinary answer alone never changes a note.

The agent runs in a folder of its own, and the macOS sandbox denies it any direct reading or writing of the open vault. It reads only through bloodmark’s server, which runs outside the sandbox and can’t write. bloodmark turns off the agent’s other tools and MCP servers where it can, and declines every other request for permission. Only use agents you trust: their own configuration, outside services and files outside the vault are beyond these protections. An agent can send your messages, and any note it reads, to the company that runs its model.

Chats are kept on this Mac in plain text beside the vault’s settings: the latest 50, with up to 200 messages each. Going on with an old chat resumes the agent’s own conversation. If the agent no longer has it, bloodmark starts another with the last ten messages. Deleting a chat doesn’t erase the agent’s own records.

### Connect an external agent over MCP

An AI agent that speaks MCP (Model Context Protocol), such as Claude Code or Claude Desktop, can work in your vaults. bloodmark is the server itself.
**Settings → Agents → Vault access** shows how to set one up, with the paths filled in and a button to copy it. "Set up for" has two versions:

- Every vault: the agent can use any vault you have opened in bloodmark, also ones you open later. It sees them with `list_vaults`, and every answer says which one it is about.
  When it names none, it gets the one you had opened last when it started. Vaults that only Obsidian knows are left out.
- Only this one: the agent can't leave the vault, or see that there are others.

For Claude Code the setup is a command to run in a terminal:

```sh
claude mcp add --scope user bloodmark -- '/Applications/bloodmark.app/Contents/MacOS/bloodmark' --mcp
```

Other agents take it in their MCP settings:

```json
{
  "mcpServers": {
    "bloodmark": {
      "command": "/Applications/bloodmark.app/Contents/MacOS/bloodmark",
      "args": ["--mcp"]
    }
  }
}
```

For one vault, its folder comes after `--mcp`: `--mcp '/Users/you/Notes'`, or `["--mcp", "/Users/you/Notes"]`.

The agent starts this bloodmark itself, without a window, and it stops when the agent does. The app needn't be open, but can be. To keep an agent to two
vaults out of several, add an entry for each, under different names.

While agents are connected, the bar at the bottom of the window of the vault they last used shows a green dot and `MCP •` with how many there are. Click it for the agents' names and whether they can edit.

| Tool | What it does |
|---|---|
| `list_vaults` | lists the vaults it can use, if it was set up for every vault |
| `search_notes` | finds notes, with everything [search](#search) takes |
| `read_note` | reads a note, canvas or base |
| `list_files`, `list_tags` | list the vault's files and tags |
| `note_links` | lists a note's links, and the notes that link to it |
| `create_note` | makes a note, and never replaces one |
| `edit_note` | replaces one piece of a file's text |
| `append_to_note` | adds text at the end of a note |
| `move_file` | moves or renames a file, and rewrites the links to it |
| `trash_file` | moves a file to `.trash` in the vault |

To let an agent read and nothing else, add `--read-only`: at the end of the command, or as `"--read-only"` in `args`.

An agent's changes are saved like your own. They are merged with what you are writing in the window, and the text a note had before the agent first changed it is kept as
an earlier version, if version history is on. Agents can't reach files outside their vaults, or hidden folders such as `.obsidian`.

In MCP server mode, bloodmark talks only to the program that started it and opens no connection. What the agent reads, though, goes wherever the agent sends it, which for
most of them is a company's servers. Notes can also hold text from others that tries to steer an agent, so look at what it asks to do.

## Work on it

`blood check && blood test && blood lint`. `core/` is the note format, index and text editing;
`app/` is state, disk and views; `main.blood` is the window loop, `mac/menu.m` adds to the app menu, `mac/chat*.m` runs the chat agents (`mac/chat_test.m` tests that, with the command at its top), `listen.blood` the background reader, and `serve.blood` the server for AI agents.

`bloodmark VAULT --shot FILE.png [STEP...]` runs steps such as `open:Note.md`, `type:text`,
`wait:5`, `find:replace`, `seek:text`, `rclick:X,Y`, `hover:X,Y` (with ⌘ held), `drag:X,Y,X,Y`, `view:N`, `keys:WORDS`, `cam:X,Y,ZOOM`, `pinch:X,Y,PERCENT`, `print:/path/File.pdf`, `attach:/path/File.png` or `graph`, writes a screenshot and quits.
`stay:N` runs on for N seconds after the clicks and drags, so that they are saved. `run:COMMAND` runs a command by its name.
The remembered tabs and settings are left out unless one of the steps is `remember`.
Steps act on the vault for real: typing is saved and drags move files.

## Icons

The icons are [Lucide](https://lucide.dev) 1.23, the open-source set Obsidian uses, drawn from `app/icons.blood`. Their licence is in `licenses/lucide.txt` and is copied into the app.

The app's own icon is `icon/bloodmark.icns`, which `bundle.sh` copies into the app. It is made from `icon/bloodmark.svg`, and from `icon/bloodmark-small.svg`
with a bigger mark for 16 and 32 points.

## Fonts

The text is in [OpenMono](https://github.com/anomalyco/openmono) Kinky 1.002 and names are in [Anton](https://github.com/googlefonts/AntonFont), as on blood-lang.org. Both are under the SIL Open Font License. The files are in `fonts`, their licences in `licenses/openmono.txt` and `licenses/anton.txt`. The app carries them packed as `fonts.zst`, and unpacks them into `~/Library/Caches/bloodmark/fonts` the first time it runs, so it stays small. `fonts/fonts.zst` holds the same files as the folder, so change both together. The fonts here have no hinting, which macOS ignores, and no glyph names. Their outlines, characters and ligatures are as they were.

## Maps

The outlines and place names are from [Natural Earth](https://www.naturalearthdata.com), which is in the public domain. They are simplified and packed in `core/earth.blood`.
