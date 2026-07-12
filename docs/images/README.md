# Media for the README

Drop screenshots and short clips in this folder, then reference them from the main
`README.md`. The README already has placeholder links (e.g. `docs/images/main-window.png`) —
just save your files under those names and they'll render on GitHub.

## Recommended file names

Match the names already referenced in the README, or edit the README to match yours.
Keep them lowercase with hyphens (e.g. `main-window.png`, `demo.gif`).

## Capturing screenshots

- **In-game:** press `PrtScn` in WoW to save a shot to `<WoW>\Screenshots\` (TGA/JPG).
- **Windows Snipping Tool** (`Win`+`Shift`+`S`) — quick region grabs, free, built in.
- **ShareX** (free, open-source, Windows) — the best all-rounder: region capture,
  auto-save, annotation, and it also records GIF/MP4. https://getsharex.com

## Recording short clips / GIFs (to show where to click)

- **ShareX** — record a region straight to **GIF** or **MP4**. Great for 5–15s
  "click here → this happens" clips. Free.
- **ScreenToGif** (free, open-source, Windows) — purpose-built GIF recorder with a
  frame editor to trim and add captions. https://www.screentogif.com
- **OBS Studio** (free) — if you want higher-quality MP4 video; pair with a trim in
  any editor. https://obsproject.com

## Tips for GitHub

- **GIFs** render inline automatically in a README — best for short loops. Keep them
  under ~10 MB so they load fast (trim length, reduce to ~10–15 fps, keep the region small).
- **MP4/video** does *not* embed from a plain `![](...)` link. To show a video on
  GitHub, drag-and-drop the file directly into the README while editing it **on
  github.com** (or into an issue/PR) — GitHub uploads and embeds a player. For a repo
  file, link to it instead: `[Watch the demo](docs/images/demo.mp4)`.
- Aim for a 16:9-ish crop and a readable UI scale; annotate clicks with ShareX/ScreenToGif
  arrows so viewers can follow along.
