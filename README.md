<p align="center">
  <img src="docs/images/banner.svg" alt="bloodmark: your notes, in plain files, in black and red" width="100%">
</p>

bloodmark is a notes app for the Mac. Point it at a folder of Markdown files and it gives you links, search, a graph, canvases and tables. The files stay yours, readable in any text editor.

It's a native app written in [Blood](https://github.com/anomalyco/blood), and it weighs less than a song.

<p align="center">
  <img src="docs/images/dark.png" alt="A note called Red ink in the dark look: white text on black, tags and the open file stamped in red" width="49%">
  <img src="docs/images/light.png" alt="The same note in the light look: black text on paper white, with the same red stamps" width="49%">
</p>

## Less than a song

<p align="center">
  <img src="docs/images/size.svg" alt="bloodmark, the whole app: 6.7 MB. One 4-minute MP3: 9.6 MB. One minute of CD audio: 10.6 MB. One uncompressed 4K picture: 33.2 MB." width="720">
</p>

Fonts, icons and a world map are included.

| | bloodmark | which is about | Obsidian |
|---|---|---|---|
| App on disk | **6.7 MB** | 2 min 47 s of MP3 | 504 MB |
| Window on screen | **0.3 s** | a blink | 0.5 to 1 s |
| Memory with 1,000 notes | **59 MB** | two uncompressed 4K pictures | 270 to 280 MB |
| Memory with 10,000 notes | **159 MB** | five of them | 430 to 440 MB |
| Power while idle, 10,000 notes | 5 mW | an eighth of one small red LED | 4 mW |

You could keep 76 copies of bloodmark in the space of one Obsidian. Obsidian does more, though: it also runs on Windows, Linux and phones, and has a large library of plugins.

<details>
<summary>How this was measured</summary>

On an M1 Pro with 16 GB and macOS 27, with made-up vaults of short notes, one note open and a window of 1280 × 820. The launch time is for an app that was opened before; the first launch after a restart wasn't measured. Power is what macOS counts for bloodmark's own process, so it leaves out the display and the drawing macOS does for it.

Obsidian is version 1.16.2 without plugins, with the same vaults, note and window size. Its app carries code for both Intel and Apple chips; the Apple half alone would be about 290 MB.

The MP3 is at 320 kbit/s, the CD audio is 16-bit stereo at 44.1 kHz, the picture is 3840 × 2160 at 4 bytes a pixel, and the LED runs on 20 mA at 2 V.

</details>

## What's inside

![The graph of a small vault about ink and printing, white dots joined by thin lines on black](docs/images/graph.png)

- **Writing** with live preview, math, callouts, footnotes, Mermaid diagrams, and notes embedded in notes.
- **Links** that update when you rename or move a note, with backlinks and mentions you haven't linked yet.
- **Search** for words, phrases, patterns, tags, tasks and properties.
- **Canvases, tables and maps.** The maps are drawn from outlines in the app, so they work on a plane.
- **Panes and tabs** you can split and drag, and that come back the next time you open the vault.
- **PDF export**, pictures, sound and video.
- **Plugins in Lua** that work with your notes and can't reach the network or other programs.

Every feature is described in the [manual](docs/manual.md).

## It looks after your notes

If a save fails, the text comes back the next time you open the vault. If another program changed the file first, edits to different lines are merged, and for the same lines you pick from both versions side by side. Earlier versions stay for a week, and deleted notes go to `.trash` in the vault.

bloodmark stays offline unless you let canvases show web pages or have it check for updates.

Already have an Obsidian vault? Open it as it is. bloodmark reads its theme, hotkeys, bookmarks, canvases and bases, and never writes to `.obsidian`. Obsidian's own plugins don't run here.

## Install

You need a Mac with Apple silicon and macOS 15 or later.

1. Download the zip from the [latest release](../../releases/latest) and unzip it.
2. Move `bloodmark.app` to your Applications folder and open it.
3. The app isn't notarized by Apple, so macOS blocks it the first time. Go to System Settings, then Privacy & Security, and click Open Anyway.

bloodmark then asks for a vault: a new one, or any folder you have.

## Build it yourself

Install [Blood](https://github.com/anomalyco/blood) 0.0.28, then:

```sh
./bundle.sh && open build/bloodmark.app
```

Before you send a change, run `blood check && blood test && blood lint`. The [manual](docs/manual.md#work-on-it) says where things are and how to take screenshots from a script.

To release, raise `version` in `package.blood` and push to `main`. GitHub Actions tests it, builds it and publishes the zip.

## Made with

[OpenMono](https://github.com/anomalyco/openmono) Kinky and [Anton](https://github.com/googlefonts/AntonFont) for the letters, [Lucide](https://lucide.dev) for the icons, and [Natural Earth](https://www.naturalearthdata.com) for the maps. Their licences are in [`licenses`](licenses). bloodmark itself is under the [MIT license](LICENSE).

<p align="center">
  <img src="icon/bloodmark.svg" alt="The bloodmark icon: a red bookmark on a black tile" width="96">
</p>
