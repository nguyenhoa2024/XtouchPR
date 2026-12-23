# Measuring launch, scrolling and script start on the phone

Everything here is done from a computer in the same network; `P=http://<phone>:46980` (address in the app: Khác > Từ xa). With "no password in the local network" switched off, add
`-H "Authorization: Bearer <token>"` (token: `POST /api/login`). Nothing below changes files of the user except `log/scroll_probe.txt`, `log/start_probe.txt`.
Close other applications first, keep the phone on the charger, let it rest a minute after a restart of the device, and take every number at least five times: use the middle one.

## 1. Launch

The web server of the app starts after the list is drawn, so pictures of the launch itself cannot come from it. The app writes down the time of each step instead.

1. Remote access must be on (it comes back by itself at the next launch). Open the app switcher on the phone and swipe XtouchPR away. Wait 5 s.
2. Tap the icon. Wait 10 s, do not touch the screen.
3. `curl -s $P/api/status | python3 -c 'import json,sys; print(json.load(sys.stdin)["launch"])'`

   All times are milliseconds after iOS has created the process:

   | step | meaning | what a bad number says |
   |---|---|---|
   | `main` | first line of our code; before it iOS loads the program and its libraries | only a smaller program helps |
   | `list` | the first screen is built (licence read from the Keychain, tabs, list) | `list - main` is the work of the main thread: the number to bring down |
   | `rows` | the rows were there at that moment. Missing: the folder was not read in time, the list came a moment later | |
   | `frame` | the screen has been drawn | far above `list`: the first drawing is heavy |
   | `rest` | everything postponed is finished: remote access, volume keys, drafts, engine compiled | |

   iOS may prepare a program long before the tap (prewarming): then `main` is large, compare only the differences.
4. First start after a restart of the device (nothing in memory) and the third start in a row are two different numbers. Note both.
5. Total as the user sees it, with a second phone: film the tap in slow motion (240 pictures a second) and count from the finger leaving the glass to the first row.

Expected on an iPhone 6s: `list - main` below 500 ms, `frame - list` below 100 ms, `rows` present, `rest` about 1 to 2 s after `frame`.

## 2. Scrolling

1. Open the tab "Script của tôi" (at least 15 entries, otherwise the list only bounces).
2. Send `tests/device/scroll_probe.lua`:

       python3 -c 'import json,sys; print(json.dumps({"script": open("tests/device/scroll_probe.lua").read()}))' | curl -s -X POST -H 'Content-Type: application/json' -d @- $P/api/run
3. After 15 s: `curl -s "$P/download_file?filename=log/scroll_probe.txt"`. Three lines: at rest, while the finger moves, while the list glides. The answer time of the main thread is what one frame of
   16 ms has to share: `over 16 ms` counts lost pictures. Good: middle 0 to 4 ms, 95 % below 12 ms, nothing over 50 ms.
4. Same again while a script of the user logs a lot: not possible at the same time (one script at a time); use the live screen of the web page for that and watch it by eye.

Close browser pages of the app while measuring: the live screen takes pictures all the time.

## 3. Pictures while scrolling (empty rows, flashing)

    mkdir -p shots; t() { curl -s -X POST -H 'Content-Type: application/json' -d "{\"phase\":\"$1\",\"x\":300,\"y\":$2}" $P/touch >/dev/null; }
    t down 1050; for i in $(seq 1 20); do t move $((1050 - i * 40)); curl -s "$P/snapshot?ext=jpg&zoom=0.4&compress=0.6" -o shots/$(printf %02d $i).jpg; done; t up 250
    for i in $(seq 21 40); do curl -s "$P/snapshot?ext=jpg&zoom=0.4&compress=0.6" -o shots/$i.jpg; done

Look at the pictures side by side (`montage shots/*.jpg -tile 10x -geometry +4+4 sheet.jpg`): every row must have its badge, name and date in every picture, the bar at the top must not move.
Taking a picture costs the phone 50 to 100 ms, so this shows what is drawn, not how smooth it is. x and y are pixels (750 x 1334), the finger moves at once and so taps nothing.

The same loop without touches, started within the first second after the tap on the icon, shows whether the list appears without the licence page flashing up before it: the server answers from
about half a second after the first picture, so use the slow motion film for the moments before.

## 4. Script start

1. Send `tests/device/start_probe.lua` the same way as above, wait 10 s, read `log/start_probe.txt`: eight times from "restart" to the first line, without the fixed wait. Good: below 60 ms.
2. Once with remote access on (silence is already playing) and once started from the phone with remote access off: the second includes opening the audio session, which no longer holds the script up.

## 5. Editor

Open a script of about 50 KB and one of about 250 KB (copy one of your own under a new name, delete it afterwards), tap into the middle and type fast. By eye: the keyboard follows, the line being
typed keeps its colours, the numbers on the left do not lag behind the text. With `scroll_probe.lua` adapted (same answer function) the longest answer while typing should stay below 50 ms.
