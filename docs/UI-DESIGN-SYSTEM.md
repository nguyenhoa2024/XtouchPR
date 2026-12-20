# XtouchPR dashboard design system

## Color tokens

| CSS variable | Light | Dark | Purpose |
|---|---|---|---|
| --bg | #ffffff | #141518 | Canvas, panels and inputs |
| --soft | #f7f8fa | #1b1d21 | Navigation, headings and code blocks |
| --hover | #eef0f3 | #292c32 | Selected navigation and hover |
| --line | #e1e4e9 | #343840 | Dividers and outlines |
| --text | #191c22 | #f2f3f5 | Main type and primary button fill |
| --muted | #596271 | #b0b6c1 | Secondary text and focus rings |
| --good | #176445 | #83d9af | Positive states |
| --bad | #a43232 | #ffaaaa | Errors and destructive actions |

Follow system appearance until the user chooses a theme. Store only theme and language preferences locally. Vietnamese is the initial language. Translate interface labels and known event codes, preserve account data, API field names and raw audit details.

## Rhythm and hierarchy

Use system UI fonts with tabular numerals and a 1.5 line height. Use system monospace for JSON and keys. The scale in pixels is 12 for pills, 13 for supporting text and tables, 14 for body copy, 18 for sections, 20 for branding, 28 for page titles and 32 for totals. Phone titles use 24.

Use a 4 px spacing unit. Allow 8 px between related controls, 12–16 px within rows, 24 px inside panels and 36 px above desktop content. Main content spans 92% of the workspace up to 1400 px.

## Components

- Sidebar uses 232 px, a thin divider and a filled current link with increased weight. At 940 px and below, Menu opens a two-column navigation area above the workspace.
- Tables use 1 px row dividers, 13 by 16 px cell padding, a tinted header and a keyboard-focusable horizontal scroll region. Keep controls outside horizontal scrolling. Show empty results explicitly.
- Forms place visible labels 6 px above inputs. Controls use 7 px corners and at least 38 px height. At 600 px and below, filter fields stack and inputs use 16 px type.
- Buttons use text labels. The primary action inverts foreground and canvas colors. Secondary actions use thin outlines. Keyboard focus has a 2 px ring and 2 px offset.
- Pills use 2 by 9 px padding, a thin outline and a written state so interpretation never depends on color.
- Dialogs use a 560 px maximum width and scroll vertically. Confirm changes before submission. Show new keys only in the creation result and remove the content on dismissal.

Icons and emoji are excluded to keep actions explicit across languages and platforms. No decorative illustrations, gradients or motion compete with operational data. All assets are first-party. Avoiding a CDN and remote fonts removes third-party requests and keeps rendering independent of external asset availability.
