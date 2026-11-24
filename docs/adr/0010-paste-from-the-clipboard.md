# Paste from the clipboard

ADR 0004 left clipboard images out. In practice something worth sharing is often already on the clipboard: a screenshot taken with ⌃⇧⌘4 never exists as a file, so it couldn't reach CloudDrop at all, and a file copied in Finder had to be found again to be dragged. So the popover's fixed footer gains **Upload from Clipboard**, also bound to ⌘V while the popover is open, and the popover closes once the Paste is queued, as after a Drop. File references (Finder ⌘C, the only way videos usually reach the clipboard) win over image data when both are present, so the original file is uploaded. Otherwise image data is written to a PNG named `Clipboard Image <date> at <time>.png`, using the clipboard's PNG if it offers one and converting TIFF otherwise, so every browser can show it. Pasted image data is a Capture: the next successful Upload's Share Link replaces it on the clipboard, so CloudDrop holds the only copy and saves it to Downloads if it isn't uploaded. With only text on the clipboard the command is disabled and ⌘V beeps; copied non-media files are refused as in a Drop.

## Considered Options

- **A global hotkey**: works from any app, but can clash with other apps' shortcuts and is the feature creep ADR 0004 warns against; opening the menu and pressing ⌘V is nearly as fast.
- **⌥-clicking the menu bar icon**: undiscoverable.
- **File references only, or image data only**: either one would make Paste do nothing half the time (no videos, or no screenshots).
- **Uploading TIFF as-is**: browsers can't show it.
- **Treating pasted image data as an ordinary file**: a failed or unfinished Upload would lose the screenshot once a later Share Link overwrote the clipboard.
- **Uploading a copied image address**: that's a browser drag in another form, still out of scope.
