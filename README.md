# CloudDrop

A tiny macOS menu bar app: **drop an image or video on the cloud icon and get a public Cloudinary link.** The link is copied to your clipboard and opens in your browser (you can turn that off).

It's built for one person, one Cloudinary account and two Macs. It isn't distributed or notarized, and it will never be on the App Store.

- Native Swift + AppKit, about 2 MB installed (nearly half of it the app icon), about 16 MB of memory when idle ([resource use](#resource-use))
- No Dock icon; a menu bar popover and a one-time settings field
- Uploads go straight from your Mac to Cloudinary, with no server in between

---

## Contents

- [Requirements](#requirements)
- [Install](#install)
- [First-time setup](#first-time-setup)
- [Using it](#using-it)
- [Limits and naming](#limits-and-naming)
- [Updating and uninstalling](#updating-and-uninstalling)
- [Troubleshooting](#troubleshooting)
- [Resource use](#resource-use)
- [Development](#development)
- [Manual test checklist](#manual-test-checklist)

---

## Requirements

| | |
|---|---|
| Mac | Apple silicon (tested on M1 and M4) |
| macOS | 26 or later |
| Tools | Command Line Tools (`xcode-select --install`). Full Xcode is **not** needed |
| Cloudinary | An account and an API key **that is allowed to upload** (see [below](#first-time-setup)) |
| ffmpeg | Optional, to compress videos: `brew install ffmpeg`. Without it, videos upload as they are |

## Install

Do this on each Mac:

```sh
xcode-select --install        # once per Mac, skip if already installed
git clone git@github.com:HurayraIIT/cloudinary-drop.git
cd cloudinary-drop
make install
```

`make install` builds `CloudDrop.app`, signs it for local use, copies it to `/Applications` and launches it. A cloud icon appears in the menu bar.

## First-time setup

### 1. Get a Cloudinary URL with upload permission

In the Cloudinary console, open **Settings → API Keys** and pick a key. You need the **Cloudinary URL**, which looks like this:

```
cloudinary://<api_key>:<api_secret>@<cloud_name>
```

> **The key must be allowed to upload.** Cloudinary can restrict what each API key may do. A read-only key is a valid key, but every upload fails with *"missing permissions (actions=["create"])"*. CloudDrop checks for this when you save, and refuses a key that can't upload.
>
> It also checks that the key may **list** uploads (Cloudinary's Search API), which the menu's recent links need, and that it may **delete** them. A key that can upload but not list or delete is still saved, with a warning. Without listing, the menu only shows what this Mac uploaded; without deleting, the trash button fails.

### 2. Paste it into CloudDrop

1. Click the cloud icon and choose **Set Cloudinary URL…** (⌘,).
2. Paste the URL. A whole shell line such as `export CLOUDINARY_URL="cloudinary://…"` is fine too.
3. Press **Save**. CloudDrop checks the URL with Cloudinary (without creating anything) and stores it in your login Keychain.

You only do this once per Mac.

### 3. Launch at Login

It's on by default. Toggle it from the menu's **Settings** submenu.

## Using it

**Drag image or video files onto the cloud icon.** Files from Finder, file promises (Photos, Mail), and floating screenshot or screen recording thumbnails ([Captures](#limits-and-naming)) all work.

**Or Paste from the clipboard:** click the icon, then choose **Upload from Clipboard** or press **⌘V**. Files copied in Finder (⌘C) upload just like a Drop, which is the way to Paste a video. Otherwise image data on the clipboard, such as a ⌃⇧⌘4 screenshot or an image copied with "Copy Image", is uploaded as `Clipboard Image <date> at <time>.png`. Copied files win when the clipboard holds both. Text, including a copied image address, is never uploaded: the command is greyed out and ⌘V beeps.

For each file:
1. The icon shows upload progress: `↑ 42%`.
2. The **Share Link** is copied to the clipboard and opens in your default browser. Turn off **Settings ▸ Open Share Links in Browser** to only copy it.
3. The icon shows ✓ for 2 seconds, or ✗ if something went wrong.

Drop several files and they upload **one at a time, in order**. Each one opens its own browser tab (unless you've turned that off), and the clipboard ends up holding the **last** link. Dropping or Pasting more files while an upload is running adds them to the end of the queue. Files from Photos or Mail keep their place even if they take a while to arrive, and anything dropped after them waits its turn. If one file fails, the rest still upload.

### The menu

The popover has an opaque background in light and dark appearances. Upload from Clipboard, Set Cloudinary URL…, Settings and Quit highlight on hover; Usage stays unhighlighted.

Click the icon to see:

| Item | What it does |
|---|---|
| ⚠︎ *error* | The full Last Error from your most recent Drop, Paste or Delete, or Captures saved to Downloads at launch. Long messages wrap and expand the popover; an error taller than the available screen scrolls without being cut off. There is no tooltip. It clears when you drop, paste or delete something new |
| Link History | The 50 newest Uploads in your Cloudinary account's `clouddrop` folder, **from either Mac**, newest first. The 420 pt popover shows seven rows at a time; scroll to see older entries while Usage and commands stay visible. Each row shows a thumbnail (a film icon for videos), the filename, then the file size and time beneath it, and **Copy**, **Open in Browser** and **Delete** buttons. Long filenames shorten in the middle. Clicking the row or pressing Return copies its Share Link and flashes ✓. Open opens without copying; Delete asks first. Every row action closes the popover. Hover for the Share Link, full date and size. Refreshes run in the background when you open it, at most every 30 seconds. Your own Uploads appear immediately. Updates preserve your position while open; reopening starts at the newest entry |
| Couldn't refresh Link History | The last refresh failed, for example because you're offline, and the list may be out of date. Hover for the reason |
| Link History paused until 03:00 PM | Cloudinary's hourly API limit (500 calls, shared by both Macs) was reached. Refreshes resume at that time; uploads aren't affected |
| `1,210 images · 26 videos · 636 MB · 12% of credits` | A bar chart icon precedes your **whole account's** Usage, not just CloudDrop's uploads: how many images and videos it holds, how much storage they use (`1.3 GB` from 1000 MB up), and the percentage of your credit allowance used, reported directly by Cloudinary. Changes to the allowance are reflected automatically. The Free plan has no storage limit of its own; storage, bandwidth and transformations all spend the same credits. Cloudinary updates storage and credits once a day; CloudDrop checks for an update when the menu opens, at most hourly. Hidden until the first fetch works, or if the key can't read it |
| Upload from Clipboard ⌘V | Paste: uploads the files copied in Finder, or else the image on the clipboard. Greyed out when the clipboard holds only text. The popover closes and the icon shows progress |
| Set Cloudinary URL… | Paste or replace the Cloudinary URL |
| Settings ▸ | A gear icon precedes **Settings**. Holds **Open Share Links in Browser**, **Compress Videos** with its Quality Levels, and **Launch at Login**, each saved on this Mac. See below |
| Quit CloudDrop | Quits immediately. Any running uploads stop, and unfinished Captures are saved to Downloads |

Use arrow keys to select a Link History entry, Return to copy, Tab to reach buttons and commands, and Escape or an outside click to close. **⌘V** Pastes from the clipboard, and **⌘,** opens the Cloudinary URL field. Image thumbnails load only for visible rows and two following rows, with at most two requests at once. The list and thumbnails stay in memory only.

The **Settings** submenu:

| Item | What it does |
|---|---|
| Open Share Links in Browser | On by default: each successful upload opens its link in your browser. Off, uploads only copy the link. Turning it off while files are still uploading stops the rest from opening |
| Compress Videos | On by default: each video is compressed on your Mac before it's uploaded (see [Video compression](#video-compression)). While it's on, choose a Quality Level below it: **CRF 22 · Best quality** (default), **CRF 24**, or **CRF 26 · Smallest files**. Without ffmpeg it's greyed out, with "Please install ffmpeg" below it. Saved on each Mac separately |
| Launch at Login | Start CloudDrop when you log in |

### Icon states

| Icon | Meaning |
|---|---|
| ☁︎ (cloud with arrow) | Idle, ready for a Drop |
| Highlighted | You're dragging at least one image or video over it |
| ↘↖ `42%` | Compressing a video; the percentage is for the current file |
| ↑ `42%` | Uploading; the percentage is for the current file |
| ✓ | An upload finished and its link is on the clipboard, a link was copied, or a Delete finished |
| ✗ | Something was refused or failed, or unfinished Captures were saved to Downloads at launch; open the menu to see why |

## Limits and naming

**What gets uploaded:**

| | |
|---|---|
| Accepted | Images (PNG, JPEG, HEIC, GIF, WebP, …) and videos (MOV, MP4, …) |
| Refused | Everything else (PDFs, zips, folders), and files whose size can't be read |
| Not supported | Dragging from a browser, or Pasting a copied image address. Dragging may work when the browser hands over a real file, but it isn't guaranteed; "Copy Image" and then a Paste does work |
| Size limits | Images up to **10 MB**, videos up to **100 MB** (Cloudinary Free plan). Larger files are refused before uploading, with the size shown. The size is checked again when a file's turn comes, so one that grew while it waited is refused too. While Compress Videos is on, a video's limit applies to its compressed file |
| Captures | A screenshot or recording dropped straight from its floating thumbnail exists nowhere else, and neither does pasted image data once the next Share Link replaces it on the clipboard. If it isn't uploaded (refused, failed, no Cloudinary URL yet, or CloudDrop quit first), it's saved to your **Downloads** folder as `cd-<name>`, and the menu says so. If it can't be saved there (no permission for Downloads, or a full disk), the menu says "Couldn't save it to Downloads", and CloudDrop keeps it and tries again when it quits and at the next launch. Other files are never moved or deleted |

Files dragged from apps such as Photos or Mail arrive as file promises into their own temporary folders and are deleted after uploading; because the original still exists in the source app, they are not saved to Downloads if refused or failed. Files dragged from Finder or other folders are never moved or deleted.

### Video compression

Screen recordings are often bigger than the Free plan's 100 MB video limit, and Cloudinary can't shrink them. So while **Compress Videos** is on, CloudDrop compresses each video on your Mac first, using your Homebrew ffmpeg (`brew install ffmpeg`; CloudDrop never installs it). The result is an H.264 MP4 that plays in any browser:

- Recordings bigger than 1920×1920 are scaled down, keeping their shape: a 2880×1800 Retina recording becomes 1920×1200. Smaller ones keep their size.
- At most 30 frames a second, with 96 kbps audio.
- A phone video recorded sideways or upside down comes out upright.
- On an M1 Air it takes about 20–30% of the recording's length and uses about one core. A 5-minute Retina recording goes from about 230 MB to about 15 MB.
- The link ends in `.mp4`, and the recent links show the file as `<name>.mp4` with its compressed size. The original file is never changed.
- Every video is compressed, even a small one, so every link plays in a browser.

If it doesn't work out:

| What happened | Result |
|---|---|
| Still over 100 MB after compressing | Refused with the compressed size ("Try CRF 26." if you're on a higher-quality level). The compressed file is saved to Downloads as `cd-<name> (compressed).mp4`. A Capture's original is saved too, as `cd-<name> (original).<ext>`; a file from Finder stays where it is |
| ffmpeg failed (e.g. a format the Mac can't decode in hardware) | The original is uploaded if it's 100 MB or less, and the menu says "Couldn't compress <name>, uploaded it as is". If it's bigger, it's refused, and a Capture is saved as `cd-<name> (original).<ext>` |
| Compress Videos is off, or ffmpeg isn't installed | Videos upload as they are. One over 100 MB is refused with a hint to turn compression on or install ffmpeg |

Quitting while a video is compressing stops ffmpeg; a Capture is saved to Downloads as usual. `make install` and `make uninstall` quit CloudDrop the same way.

**Where files end up:** each file gets a random 8-character name in the `d/` folder, so links are short and never reveal the original filename:

```
Screenshot 2026-09-29 at 12.31.45.png
→ https://res.cloudinary.com/<cloud>/d/k3f9x2ab.png

Screen Recording 2026-09-28 at 14.15.03.mov
→ https://res.cloudinary.com/<cloud>/video/upload/d/k3f9x2ab.mov
```

- Video links keep `/video/upload/`, because Cloudinary only allows the shorter form for images.
- In the Cloudinary console, the files sit in the `clouddrop` folder and show their original filename.
- The random name makes links hard to guess. CloudDrop never replaces an existing file. If a name is somehow already taken, that Upload fails with "Its random name was already taken, drop it again", and the old link keeps its file.
- Links made before this change (`…/clouddrop/260928_…`) keep working.

**What the link points to:** exactly the file that was uploaded. That's the original file, byte for byte, with two exceptions. A **compressed video** links to its compressed `.mp4`. **HEIC photos** get a `.jpg` link so they display in every browser; Cloudinary converts them when the link is first opened.

### Deleting an upload

Uploaded the wrong file? Click the **trash** button on its row in the menu. An alert names the file; choose **Delete** to remove it from Cloudinary for good. Its Share Link stops working within a minute or so, and the row disappears. Cancel is the default button, so Return never deletes.

- Any of the 10 recent links can be deleted, whichever Mac uploaded it.
- There's no undo: the Free plan keeps no backups.
- The clipboard is left alone, even if it still holds the deleted link.
- If the file was already deleted (on the other Mac, or in the console), it counts as done.

To rename files, or delete older ones, use the Cloudinary console.

## Updating and uninstalling

**Update:**

```sh
cd cloudinary-drop
git pull
make install
```

`make install` asks the running CloudDrop to quit normally first, so a video being compressed stops and unfinished Captures are saved to Downloads. Only if it hasn't quit after 10 seconds is it killed (the next launch then saves the Captures).

After each rebuild, macOS asks whether CloudDrop may use its Keychain item as soon as the new build launches, because it loads the recent links straight away. Choose **Always Allow**. This happens because local builds are signed ad-hoc, so each build looks like a new app to macOS (see [ADR 0002](docs/adr/0002-cloudinary-url-in-keychain.md)).

**Uninstall:**

1. Turn off **Launch at Login** in the menu's **Settings** submenu.
2. Remove the app:
   ```sh
   make uninstall
   ```
3. Optionally, remove the saved Cloudinary URL:
   ```sh
   security delete-generic-password -s com.hurayraiit.clouddrop
   ```

## Troubleshooting

**Every upload fails with "isn't allowed to upload" or "missing permissions (actions=["create"])".**
The API key can't create assets. Use a key with upload permission ([step 1](#1-get-a-cloudinary-url-with-upload-permission)).

**Saving the URL fails with "rejected the API key or secret".**
The key or secret is wrong, or it has been revoked. Copy the Cloudinary URL again from the console.

**Nothing happens when I drop, or the icon doesn't highlight.**
- Only images and videos highlight the icon.
- Browser drags aren't supported. Save the image first, then drop the file.
- If the icon isn't visible at all, it may be hidden behind the notch on a MacBook Pro. ⌘-drag it further left, or free up space in the menu bar.

**A file was refused as too large.**
Images must be 10 MB or less and videos 100 MB or less. For videos, install ffmpeg (`brew install ffmpeg`) and keep **Compress Videos** on. If a compressed video is still too big, choose **CRF 26** and drop the original again (a Capture's is in Downloads as `cd-<name> (original)…`), or trim it.

**Compress Videos is greyed out.**
ffmpeg isn't installed at `/opt/homebrew/bin/ffmpeg`. Run `brew install ffmpeg`; the Settings submenu notices the next time it opens.

**An upload from the other Mac isn't in the menu yet.**
The list refreshes when you open the menu, but not more than once every 30 seconds, and Cloudinary can take a few seconds to list a new upload. Close the menu and open it again a little later. If the menu says "Couldn't refresh Link History", hover over that line to see why.

**The menu says "Couldn't read the Cloudinary URL from the Keychain".**
You chose **Deny** on the Keychain prompt, or it was dismissed. Your URL is still saved. Drop a file to be asked again, and choose **Always Allow**.

**No Keychain prompt appeared.**
That's expected. The prompt only appears after a rebuild.

**See exactly what happened:**

```sh
log stream --predicate 'subsystem == "com.hurayraiit.clouddrop"'
```

This logs every upload, refusal and failure, including Cloudinary's error message. Secrets are never logged.

## Resource use

Measured on an M4 MacBook Pro running macOS 26.6.2 (2026-09-30), before the scrollable popover in ADR 0009. These are historical measurements; the new UI still needs measurement on the M1 Air:

| | |
|---|---|
| App size | 544 KB (a 546 KB binary; the Swift runtime ships with macOS). The app icon, added later, is another 940 KB |
| Memory, idle | about 16 MB after launch, including the first Link History fetch; about 30 MB after some use (opening the menu with its thumbnails, an upload) |
| CPU, idle | 0.0%, with about 5 threads and no timers or polling; about 0.03 s of CPU a minute and 10–16 idle wakeups a minute |
| Energy, idle | 0.0 in `top`'s power column, so it doesn't keep the Mac awake |
| Network, idle | none. At launch, one search for the Link History and three calls for the Usage line. After that, only when you open the menu: at most one Link History search every 30 seconds, the two Usage counts at most every 5 minutes (sooner after an upload or Delete), and the Usage storage and credits at most hourly. Each 44 px thumbnail was about 1 KB; the popover requests them as rows become visible, with at most two requests at once. A Delete is one request, and doesn't count toward the hourly limit |
| Upload of a 75 MB video | about 1 second of CPU in total, peak memory about 17 MB (measured 2026-09-28) |

A scratch AppKit view comparison on an Apple M4 (2026-10-25), without network requests or image thumbnails, retained 10 versus 50 sample entries. Both created seven visible row views and used about 15.6 MiB peak memory footprint (median of three fresh processes per count). This checks the cost of retaining more entries; it does not measure the complete running app or replace measurements on the M1 Air.

The file is streamed from disk in 1 MB pieces, so memory doesn't grow with file size. Upload time depends on your connection: 75 MB took about 70 seconds over Wi-Fi.

## Development

```sh
make test       # unit tests (Swift Testing); fails if the tests fail or if none ran
make app        # build build/CloudDrop.app without installing
make install    # build, quit the running app, copy to /Applications, relaunch
make quit       # quit the running app the normal way (killed after 10 s)
make clean
```

**Testing without Xcode:**
- XCTest isn't available with only Command Line Tools, so the tests use Swift Testing.
- SwiftPM needs extra flags to find Swift Testing, and without them `swift test` quietly runs **zero** tests and still reports success. `make test` passes the flags and checks that tests actually ran. Always use it instead of plain `swift test`.

**Layout:**

```
Sources/
  CloudDropCore/   Pure logic, unit-tested: Cloudinary URL parsing, naming,
                   signing, size limits, Share Links, the upload request,
                   the Link History search, Deletes, Usage, temporary file and Capture handling,
                   what a Paste takes from the clipboard,
                   video Compression (ffmpeg arguments, progress, messages)
  CloudDrop/       The AppKit app: menu bar icon and drops, Upload Queue,
                   Link History, Usage line, menu, settings window, Keychain, Launch at Login,
                   the Settings submenu (Open Share Links in Browser, Compress Videos)
Tests/             Swift Testing unit tests for CloudDropCore
Resources/         Info.plist (menu-bar-only, bundle id com.hurayraiit.clouddrop),
                   AppIcon.svg and the AppIcon.icns built from it by `make icon`
scripts/           render-svg.swift: renders the icon SVG with WebKit for `make icon`
CONTEXT.md         Glossary: Drop, Paste, Media File, Capture, Size Limit, Upload, Share Link, …
docs/adr/          Architecture decisions and what's deliberately out of scope
```

**Working on it with an AI agent?** Point it at [AGENTS.md](AGENTS.md), which covers invariants, gotchas, Cloudinary API details and testing rules.

**Design docs:**
- The words used in the code and UI are defined in [CONTEXT.md](CONTEXT.md).
- Why things are the way they are is recorded in [docs/adr/](docs/adr/):
  - 0001: native AppKit over SwiftUI, Tauri or Xcode
  - 0002: Cloudinary URL in the Keychain
  - 0003: direct signed uploads
  - 0004: what's out of scope
  - 0005: short Share Links
  - 0006: recent links fetched from Cloudinary
  - 0007: deleting from the recent links
  - 0008: compressing videos before uploading
  - 0009: a scrollable Link History in an AppKit popover
  - 0010: Paste from the clipboard

  Read these before adding features.

## Manual test checklist

Drag-and-drop, the Keychain and the menu aren't covered by `make test`. After changing them, check:

- [ ] Before any URL is saved, a Drop shows "Set Cloudinary URL first", flashes ✗ and opens the settings window.
- [ ] Before any URL is saved, dropping a Capture preserves it to Downloads as `cd-<name>`.
- [ ] A wrong secret in settings shows "Cloudinary rejected the API key or secret" and saves nothing.
- [ ] A read-only API key is refused at Save with "isn't allowed to upload".
- [ ] ⌘V pastes into the settings field.
- [ ] Dragging a PNG over the icon highlights it. Dragging only a PDF does not.
- [ ] Dropping a PNG shows `↑ n%`, then ✓. The link opens in the browser and is on the clipboard.
- [ ] An image link looks like `…/<cloud>/d/k3f9x2ab.png` and a video link like `…/<cloud>/video/upload/d/k3f9x2ab.mov`, with no `v…` version.
- [ ] In the Cloudinary console, a new upload is in the `clouddrop` folder and shows its original filename.
- [ ] Dropping the floating screenshot thumbnail works like a PNG.
- [ ] After ⌃⇧⌘4, opening the menu and pressing ⌘V uploads `Clipboard Image <date> at <time>.png`, closes the popover, flashes ✓, and leaves the Share Link on the clipboard.
- [ ] Copying a MOV in Finder (⌘C), then Upload from Clipboard, compresses and uploads it under its own filename, not its icon.
- [ ] Copying 3 images in Finder and Pasting uploads them in order, and the clipboard holds the last link.
- [ ] "Copy Image" in Safari and in Chrome, then ⌘V in the menu, uploads a PNG that displays in the browser. So does ⌘C on an image open in Preview (TIFF on the clipboard).
- [ ] With only text on the clipboard (or a copied image address), Upload from Clipboard is greyed out, doesn't highlight on hover, and ⌘V beeps without closing the menu or clearing the Last Error.
- [ ] Copying a PDF in Finder and Pasting refuses it with "isn't an image or video".
- [ ] Before any URL is saved, Pasting a screenshot saves it to Downloads as `cd-Clipboard Image …png` and opens the settings window.
- [ ] Pasting a screenshot behind a long video, then quitting before its turn, saves it to Downloads (the next launch reports it if the quit didn't).
- [ ] A HEIC photo's link ends in `.jpg` and displays in Chrome.
- [ ] A screen recording (`.mov`, 10–100 MB) uploads and plays in the browser.
- [ ] With Compress Videos on, a Retina screen recording over 100 MB shows ↘↖ `n%`, then ↑ `n%`, then ✓. Its link ends in `.mp4`, plays at 1920 wide, and the recent links show `<name>.mp4` with the compressed size. The original in Finder is unchanged.
- [ ] The menu's top level is the recent links, then (after a separator) the Usage line, Set Cloudinary URL… and Settings ▸, then Quit. **Settings ▸** shows Open Share Links in Browser (checked), then Compress Videos (checked) with three indented Quality Levels, then Launch at Login, with separators between the three groups. Unchecking Compress Videos hides the levels; choosing CRF 26 sticks after a relaunch.
- [ ] A gear icon appears before Settings ▸, and a bar chart icon before the Usage line. Their icons and text line up, and Set Cloudinary URL… has no icon.
- [ ] With Open Share Links in Browser off, dropping a PNG copies its link and flashes ✓ but opens no tab. It stays off after a relaunch, and the recent links' Open button still opens.
- [ ] Dropping 5 images and turning Open Share Links in Browser off after the first tab opens: no more tabs open, and the clipboard holds the last link.
- [ ] With the Settings submenu open while the recent links or the Usage line refresh (open the menu and go straight to Settings), the submenu stays open; the top level updates after it closes.
- [ ] Changing the Quality Level while a video is compressing doesn't affect that video or others already dropped.
- [ ] With Compress Videos off, a 150 MB video is refused with "… Turn on Compress Videos to fit it."
- [ ] With ffmpeg moved away (`brew unlink ffmpeg`), Compress Videos in Settings ▸ is greyed out and unchecked with "Please install ffmpeg" below it; a small video uploads as `.mov`, and a 150 MB one ends with "Install ffmpeg to compress it." `brew link ffmpeg` brings it back without relaunching.
- [ ] A recording still over 100 MB after compressing (e.g. a long busy one) is refused with "is still … compressed … Try CRF 26." A Capture leaves `cd-<name> (original).mov` and `cd-<name> (compressed).mp4` in Downloads; a Finder file leaves only the compressed one.
- [ ] Quitting while a video compresses leaves no `ffmpeg` process running (`pgrep ffmpeg`), and a Capture is saved to Downloads.
- [ ] `make install` while a Capture is compressing leaves no `ffmpeg` running, and the relaunched app shows "Saved 1 unfinished Capture to Downloads".
- [ ] A portrait iPhone video, and one recorded upside down, upload compressed and play upright in the browser, at 1080 wide for a 1080p portrait one.
- [ ] Dropping 3 images uploads them in order, opens 3 tabs, and the clipboard holds the last link.
- [ ] Dragging 3 photos from Photos (a large one first) uploads them in the order they were in the drag. A Finder file dropped straight after uploads after them.
- [ ] A file that grows past its limit while it waits (e.g. append to a queued image behind a long upload: `head -c 12000000 /dev/zero >> big.png`) is refused with its new size, and the next file still uploads.
- [ ] Dropping a PDF together with a PNG uploads the PNG. The menu still shows the PDF's error until the next Drop.
- [ ] A long Last Error wraps beside a warning icon within the 420 pt popover, increasing its height without a tooltip or highlight. An error taller than the screen scrolls without truncation, and commands remain reachable. The next Drop or Delete still clears it.
- [ ] Open and close the popover without an error, then Drop a Media File over its Size Limit. Reopen several times: the full refusal stays visible above Link History. Repeat with an error before the first opening, a longer error, and after the next Drop clears it. The actual popover window must resize with its content, without clipping the error above the visible area.
- [ ] A 12 MB image or a 150 MB video is refused with its size and the limit.
- [ ] A recording dropped from its floating thumbnail uploads, and nothing is left in Downloads.
- [ ] A refused one (e.g. over 100 MB) is saved as `~/Downloads/cd-<name>`, and the ⚠︎ line ends with "Saved to Downloads."
- [ ] With Downloads not writable (`chmod u-w ~/Downloads`; undo with `chmod u+w ~/Downloads`), a refused Capture ends with "Couldn't save it to Downloads." After quitting, the next launch shows "Couldn't save 1 unfinished Capture to Downloads, will try again at next launch". Once Downloads is writable again, the launch after that saves it.
- [ ] Quitting while a recording dropped from its floating thumbnail is uploading saves it to Downloads, and the next launch flashes ✗ and shows "Saved 1 unfinished Capture to Downloads".
- [ ] After a rebuild, choosing **Deny** on the Keychain prompt shows "Couldn't read the Cloudinary URL from the Keychain" without opening settings. Clicking the icon again doesn't bring the prompt back. The next Drop asks again, and **Always Allow** uploads it and fills in the recent links.
- [ ] Pressing Return twice quickly in the settings window checks the URL only once.
- [ ] Closing and reopening the settings window while it's still "Checking with Cloudinary…" shows that check with Save disabled. When it finishes, the window stays open, and anything typed since is kept.
- [ ] Replacing a saved Cloudinary URL works, even right after a rebuild (the Keychain may ask once). With a URL for another cloud saved while an upload is running, that upload still opens and copies its link, but it doesn't appear in the new cloud's recent links.
- [ ] An image dragged from `/tmp` in Finder uploads and is still in `/tmp` afterwards.
- [ ] Link History retains up to 50 entries, newest first. Seven 40 pt rows fit the normal viewport; scrolling reaches the oldest retained entry while Usage and commands stay fixed. Ten versus fifty entries does not change the normal height. Hovering shows the Share Link, full date and size.
- [ ] Each row shows the filename above grey monospaced size and time, separated by `·`. Unknown sizes leave no misleading zero or separator. Long filenames shorten in the middle. Light and dark appearances keep text, focus and buttons legible, with an opaque background across the popover and its arrow. Windows behind the popover never show through.
- [ ] Right after launch, the first click shows the account's recent links, including ones older than this launch, with `Yesterday`/weekday/date labels.
- [ ] A file uploaded on the **other Mac** appears here the next time the menu is opened (after at most 30 seconds), with a thumbnail if it's an image.
- [ ] Your own new upload appears at the top immediately and doesn't disappear and reappear a few seconds later.
- [ ] Scroll to an older entry, select it, then Upload or wait for a refresh from the other Mac. The visible entry and selection stay stable. Delete an entry above the viewport and verify the same behavior. Close and reopen: the list starts at the newest entry.
- [ ] With Wi-Fi off, opening the menu keeps the old list and shows "Couldn't refresh Link History", with the reason on hover. Turning Wi-Fi back on clears it at the next refresh.
- [ ] Saving a key that can upload but not list or delete shows the warning and keeps the window open.
- [ ] Each image row has a 28 pt rounded square thumbnail, and each video row a film icon. Scroll quickly through 50 entries: reused rows never show another entry's filename, thumbnail or actions. At most two thumbnails load concurrently; closing the popover starts no further thumbnail requests.
- [ ] Hover Set Cloudinary URL…, Settings and Quit: each command gets a rounded accent highlight and white text/icons/shortcut, and the previous Link History highlight clears. Moving away clears the command highlight. Usage and Last Error never highlight.
- [ ] Hovering a row or moving with arrow keys highlights it. Return copies the selected row. Tab reaches Copy, Open, Delete and footer commands; VoiceOver names the selected entry and buttons. Escape and an outside click close the popover. ⌘, opens the Cloudinary URL field; ⌘Q quits.
- [ ] Clicking a row or its Copy button copies without opening, closes the menu and flashes ✓. The Open button opens the link and closes the menu.
- [ ] Each row has a trash button after Open, with a slightly wider gap. It's grey normally and white on the highlighted row, and the filename shortens to make room.
- [ ] Clicking trash closes the menu and shows an alert naming the file, with its thumbnail (or a film icon), a red **Delete** and a default **Cancel**. Return cancels. Esc cancels or does nothing, but never deletes.
- [ ] Cancel leaves everything as it was.
- [ ] Delete flashes ✓, the row is gone from the menu straight away and stays gone across the next few menu opens, and the Share Link 404s within a minute or so. The clipboard is unchanged.
- [ ] Deleting a video row works the same way.
- [ ] Deleting a row the other Mac already deleted still flashes ✓ and removes the row.
- [ ] With Wi-Fi off, Delete flashes ✗ and the menu shows "Couldn't delete <file>: …", and the row stays. The next Drop or Delete clears that line.
- [ ] Right after launch, the first click shows a line like `1,210 images · 26 videos · 636 MB · 12% of credits` under a separator below the recent links, matching the Cloudinary console's totals. It's as bright and as large as the filenames, lines up with "Set Cloudinary URL…", has no separator between it and "Set Cloudinary URL…", never highlights, and has no tooltip.
- [ ] After an upload, the image or video count goes up by one at the next menu open after about 15 seconds. After a Delete, it goes down.
- [ ] With the popover open when Usage first arrives, the line appears below the list without moving its visible entry or selection. Usage and commands remain visible after scrolling to the bottom.
- [ ] With Wi-Fi off, the Usage line keeps its last values and shows no error.
- [ ] Deleting while a queue of uploads is running doesn't stop or reorder the uploads.
- [ ] Turning Wi-Fi off mid-upload ends with ✗ and a network error, and the next queued file is still tried.
- [ ] Launch at Login (in Settings ▸) toggles and survives a restart.
