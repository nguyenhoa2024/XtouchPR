# XtouchPR brand

The mark is an original monogram: P and R joined by one sweep, drawn as plain geometry without fonts. One set of files serves the app, the web console and the licence site:

| File in `docs/brand/` | Use |
| --- | --- |
| `icon.svg` | app icon, favicon and header picture of the web console |
| `mark.svg` | the letters alone: launch screen, pages |
| `mono.svg` | one colour |
| `lockup.svg`, `lockup-dark.svg` | letters and name, for light and dark pages |

Colours: icon ground #138894 → #064E62 → #03192E, letters #FFFFE4 → #75FFDA → #14BBBF, mark #13BD99 → #00808B → #1465AE. Interface: tint #00757F on light, #5FE0CC on dark (`iOS/AppTheme.swift`, `iOS/WebConsolePage.swift`, `iOS/WebTheme.swift`).

Every icon PNG is an opaque RGB square; iOS cuts the corners. Regenerate the PNGs and the catalog files (Pillow, pycairo, librsvg bindings):

```sh
python3 iOS/Assets.xcassets/generate_icons.py
```
