# Comparison with the original, 23 December 2026

The same scripts ran in the original (1.3.8) and in XtouchPR on one iPhone 6s (iOS 15.8.8); about 10,000 results in 80 scripts. The original was observed only through its script interface.
The recorded answers are kept as tests: `tests/compat/observed_1223.lua`, `observed_cbase.lua`, `observed_cy.lua`, `system_cy.lua`, `observed_cs.lua`, `observed_files.lua`, `observed_cx.lua`, `observed_cvn.lua`, `std_more.lua`.

# Basic libraries

## Fixed (original's answer on the right)
- The original is Lua 5.3.0-5.3.2. Core in `Lua/*.c`:
  - gsub/gmatch: an empty match right after a match counts: `("ab,c"):gmatch("[^,]*")` 4 pieces (we had 2)
  - `#t` of tables with holes, `pairs` order of number keys (up to 256 keys), constructor sizes
  - math.random: the same numbers for the same seed (system random()); math.random(0) is an error
  - string.format `%05s`, `%+x`, `%5.2s` with NUL; os.time(t) does not change t, nil for impossible times; os.date nil
  - error(404) -> "file:1: 404"; pairs/ipairs/table.unpack(nil) "table expected"; `__ipairs`; f:getfd/getpid/setnonblock
- string: base64(s, true) decodes; AES key 17-24 bytes = AES-192, 25+ = AES-256; decryption never fails; trim/from_hex stop at NUL; inflate of wrong data nil, "inflate failed"
- table.load_string gives globals (`{a = print}`), several values, takes numbers and a BOM; deep_dump numbers, 1/0, json.null, bytes; deep_copy argument error
- plist: text layout and DOCTYPE; dates "Date<|:|>…" and data as strings (they were dropped on reading); mixed and sparse tables, functions, 3.0; `a = b;` files
- utils: date_to_format in English by default (we used the phone's language), reasons for wrong dates; hotp_next counts from 1 per link and keeps the counter between runs; wrong digits/period/algorithm fall back; UUID in capitals
- cjson.new() keeps `[]` an array; lcurl.multi with iperform, cURL.easy_init/multi_init
- file.path.normalize/resolve_symlinks and /private
- error texts: "bad argument #1(src) to field 'starts_with' …" with the line of the script

## Stays different
- `%s` with a NUL keeps the whole string, tonumber of 2^63 and more is a float, string.random with an odd pool works, `for` up to math.maxinteger ends: the original loses data, fails or hangs
- unpack, coroutine.close, warn, crypto exist here only
- the original runs the script inside a coroutine (coroutine.isyieldable() is true in the main chunk)
- ev constants are integers (floats there); errors inside bundled modules show other paths


# Language, scripts, threads, applications, network

## Fixed
Language (Lua/*.c)
- names in Chinese and Vietnamese (`变量 = 1`, `biến = 1`, fields, methods, labels): a syntax error before, the whole script failed
- empty match right after a match in gsub/gmatch (`("a,b"):gmatch("[^,]*")` gives a, "", b, ""); parts of XtouchPR written in Lua keep the 5.4 rule (decided by the calling chunk)
- `#t` of tables with holes and the order of pairs() with integer keys: 40,000 random steps identical to 5.3.1; `t[k]=nil` takes a slot as there
- math.random/randomseed: same numbers for the same seed as the original
- decimal integers wrap (14695981039346656037 is an integer; FNV hashes failed before), string arithmetic in the VM (messages, own `__add` for strings), `error(404)` gives "file:1: 404", pairs/ipairs(nil) raise in the call, `__ipairs`
- string.format: any flag with any conversion ("%05s" raised an error before), "%5q"; string.unpack("z") without a final zero; os.time leaves the table alone; tostring ignores `__name`; error words of 5.3; a label may be used again in a nested block, nearest one wins
- string.dump text can be saved and loaded from a file, in later runs too (checksum); load modes and messages by Lua itself
Run environment and thread
- coroutine.isyieldable() true and running() "not main" at the top level, coroutine.yield() there runs the other tasks and returns nothing
- sys.msleep/thread.wait/http inside a coroutine of the script give a 0 to whoever resumed it (home-made schedulers); before they blocked everything
- thread.timer_start takes SECONDS, once, third argument = error callback (was ms, repeat); kill()/exit()/timer_stop() without id end the running task; exit() in the script itself lets the tasks finish; kill of itself stops at once; wait for itself is an error; argument messages
app, sys, http, others
- app.bundles without the 90 hidden services, app.localized_name English ("Calculator"), png_data_for_bid by the system (120 px, also for Assets.car icons: was nil), used_memory 0.0 when not running, group_info {} for Settings (returned Mail's groups), openURL returns the result
- http: English error words and Accept-Language en-US on every phone; headers that are no table are ignored; http.download: complete file with resume = success, stopped by callback = false + message, whole numbers, errno text
- writing into a folder that does not exist: ENOENT/ENOTDIR instead of EROFS (30); sys.mkdir_p and file.unzip texts; argument errors of file.zip/unzip, sys.net_time, jbroot
- sys.alert(text, "5") waited for ever; input_box after a timeout gives ""; sys.dismiss_alerts() from another task closes the script's own box; webview error text and number types; wifi_info dates as text
- clear.keychain() without a name emptied XtouchPR's own items; now an argument error as in the original

## Stays different
- Chunks: what string.dump gives here cannot be loaded by the original. The other way works since 24 Dec 2026, see "Chunks compiled by Lua 5.3" below.
- A float loop starts with the first value itself; the original starts with first - step + step (`for i = 0.1, 1, 0.7` begins with 0.099999999999999978 there). A step or limit of nan or inf can give another number of turns.
- The jailbreak (RootHide) hides TrollStore, Filza, Sileo, RootHide and VietSpoof from XtouchPR. Since the second round they are listed, named and located through the home screen; data_path, group_info, idfv and files inside them stay out of reach.
- Uncaught error in a script or task: the original stays "running" with the error until it is recycled; ours ends with the error.
- used_memory is about 0 in the original for running applications (ours real MB); alert timeouts below 1 s never end in the original; bids_for_pid is {} there: ours gives the useful answer.
- coroutine.yield() costs 300-1000 ms in the original, 10 ms here. device.volume(category) of the original is not offered (ours ignores the argument).
- 5.4 extras stay: `<const>`, `<close>`, coroutine.close, `%p`, utf8.char above 0x10FFFF. for loops up to math.maxinteger end here (endless there). Error lines of calls written over several lines name the line of the call (original: first line of the expression).

## (c) fixed in work/csys, engine part checked on the PC, native calls tried on the phone from Lua (module objc/ffi), NOT yet as an installed build
- app.bundles still gave 144 names with 90 services (95 lines, cy4/cy4c): the filter asked the class of LSApplicationProxy for "appTags"; only the object answers. The same mistake left the version of installed
  applications empty, so app.install without `force` never compared versions; now it does and refuses the same or an older one, as documented.
- TrollStore, Filza, Sileo, RootHide, VietSpoof: added from the home screen's own list. 54 of the original's 55 names; the last is com.apple.AuthenticationServicesUI, a service.
- `if x==1then`, `return 5or 6`, `x=5y=6`: a syntax error in ours, valid in the original (minified scripts). Found by comparing number spellings, not in the recorded lines.
- group_info {} for applications outside /Applications without a container (my first rule was too wide); icon for unknown identifiers (chained image.load_data failed); app.open_url(number)
- thread.notify woke a sleeping task, in the original it has no visible effect; set_daemon, register_event, unregister_event, wait, dispatch, timer_start, sys.sleep: argument messages; "input.lua:280:", "system.lua:394:" in front of messages
- device.volume("Ringtone"), sys.zeversion (gave 0.12), sys.permstr_to_mode(number), io.lines gave four results, module json2, require of a file with a syntax error, numbers as module names
- sys.mkdir_p on an existing file or a read-only volume, file.zip/unzip, ftp.cmd, os.restart, sys.alert, sys.toast: words of the original; C functions called through pcall are named ("sys.realpath", not "?")

## (b) stays different
- cy3b/cy3: thread.timer_start with a third argument that is no function stops the script in the original too (there already at `true`, which ours keeps for scripts of XtouchPR 0.11: milliseconds, repeat).
- unregister_event, close of webviews, set_brightness, reset_idle... answer true where the original answers nothing; reasons as a second result.
- waits and events: the original looks every 300 ms, ours at once. thread.wait(id, 0.05) takes 50 ms.
- find_image with an almost flat picture (fn5, fn6): 54 against 56, equal scores up to float noise; measured by cscr. OCR engine tesseract: since work/tess the same engine as the original (last part of this file); paddle: from 0.26 on the same models (last part of this file).
- been_require is true from the first line in the original (sent through /spawn); ours follows the handbook, whose guard `if been_require then return end` would end every script otherwise.
- string.format("%s", text with a zero byte) is cut at the zero in the original when shorter than 100 bytes; ours keeps it. `%q` takes nil and booleans.
- deviceIsLock() 1 while unlocked, used_memory about 0, bids_for_pid {}, PATH of the jailbreak, UserInfo of errors shorter, header values that are numbers are sent, chunk size of http.download is kept.
- Chunks compiled by Lua 5.3 run since 24 Dec 2026 (Lua/lmoc53.c), also those written by the original. Module secureview: see the last part.

## (a) not comparable
Clock and dates, front application, order of hashes in json and in request bodies, addresses, free text of OCR, answer of is_running, coroutine timing, files that the test itself had made (/private/var/no/x in cy11).

## Chunks compiled by Lua 5.3
`Lua/lmoc53.c` checks and translates them when they are loaded (load, loadfile, dofile, require, and as the script itself): luac 5.3 of a 64-bit system, stripped or not, and what string.dump of the original writes.
- The recorded string.dump of the original (`tests/compat/lua53_chunks.lua`) is byte for byte what luac 5.3.1 writes, except for the opcode numbers: the block ADD..VARARG (13-45) stands before the block LOADK..SELF
  (1-12). 18 of 47 opcodes occur in the recordings, all fit; the others are assumed to keep their order inside the two blocks (not yet seen on the phone). The last instruction, always RETURN, tells which numbers a chunk uses.
- Checked with the test suite of Lua 5.3.2 and random programs (`tests/luac53.sh`, `MOC_LUAC53=<luac 5.3>`): source, chunk, chunk with the other numbers, stripped chunk and dump of the chunk give the same results and error messages;
  error lines and names are those of the chunk, so also for calls over several lines as in the original. Speed is that of the source.
- 32-bit chunks (size_t 4) and other formats: "size_t size mismatch in precompiled chunk" and the other words of 5.3. A damaged chunk: "truncated" or "corrupted precompiled chunk", nothing of it runs.
- Refused although 5.3 would run them: functions that need the 254 registers of the limit and in the same place two more for constants (`up["key of more than forty characters"] = v` on an upvalue): "function or expression needs too many registers in".

## New checks on the PC against Lua 5.3.1
30,000 random expressions: 13 kinds of difference, all `%q` with nil/boolean or `%s` with a zero byte. 40,000 random patterns with find, match, gmatch, gsub: none.


# Pictures, screen, input

## The four open points
1. **Apple OCR.** Not the picture, the request: the original switches language correction off. Its boxes run from the top left corner to the bottom right corner of the (turned) text, cut to whole numbers. Confidences are the
   real ones times 100 in single precision (0.11 always said 100 for engine apple). Options found: `level = "fast"`, `correction = true`; third argument `true` = automatic binarization; a Vision language without an
   engine ("en-US") counts as Apple (tabs between pieces). A region outside the screen gives "" and {text=""}.
2. **find_image.** The original does not use correlation but 100 * (1 - 2 * D / sqrt(Et * Ei)) over red, green, blue AND alpha (squared difference, never below -100); with a mask 100 * C / sqrt(Et * Ei), any mask pixel
   other than 0 counts. That explains all the flat-colour cases and also moves the score of ordinary templates (85.2 against 65.3). find_all: best first, places overlapping more than 10 % (IoU) merge. A match may
   reach one pixel over the right and lower side of the region. (The newest original, 1.3.8-20261225, no longer allows that pixel; XtouchPR follows it since 26 Dec 2026.) cv_find_image has the same score, always answers the best place.
3. **Field names of touch/key objects**: nothing a script can notice (tostring, chaining, errors are equal). touchDown/Move/Up return the finger number.
4. **Numbers of results**: equal, apart from our extra `true` / `nil, reason` where the original returns nothing (save_to_*, tap, send_text).

## Other differences fixed
- image.cv: order blue green red alpha (ours was red first); tostring, type, shape; results as tables (min_max_loc, mean/sum with b g r a, connected components, flood fill, fit_line, phase_correlate, get_text_size …); every
  function is also a method; line/rectangle/circle take numbers and return a new matrix; sobel/scharr/laplacian int16 by default; bytes resized with OpenCV's rounding; resize of a picture changes the picture.
- matrix_dict: ink is exact white (was: dark); similarity = min(1 - missing/points, 1 - (missing+surplus)/cells); add_with_dict, add_with_file, copy, dump, remove, size; wrong and repeated lines are passed over;
  dm_find_str(dictionary, text[, similarity]) searches in what dm_ocr reads.
- detect_rectangles, apple_register_translation: result tables of the original. ddddocr.slide_match / slide_comparison: middle of the piece, confidence.
- coreml/onnxruntime: tensor_from_cv_mat takes matrices (failed before), to_cv_mat gives a matrix, region without size, centre crop, whole-array softmax/normalize (coreml), tostring of onnxruntime tensors.
- rotate_xy/unrotate_xy clamp the orientation; get_color(nan/inf) is an error; element places are fractions; getmetatable(img) is the method table, so scripts can add methods; pos:touch_move_to(x, y);
  `objc`: methods with undeclared C structures (CGImageRef) can be called.

## Stays different, and why
- (ocr_text with "eng", {} or engine tesseract: solved, last part of this file.) `downscale` of find_image: ours gives the exact pixel, the original the reduced one.
- Order among equal scores: the original depends on float noise, ours takes the first from the top. draw_image(img, x, y) with numbers works in ours, is ignored there. Threshold above 100 finds nothing, as there (since 0.29).
- Off by one or two levels: image:resize (Core Graphics), Lab back to colours, circles; fit_ellipse of a degenerate set.
- Wrong types raise an error in the original's coreml/onnxruntime, ours returns nil, reason.
- The original dies on screen.capture2 (capture3 not tried on its own), cv.reduce(m, 0, "sum") and min_max_loc of a colour matrix; ours answers.

## Speed (PC, 750 x 1334, against 0.11's search)
Templates found at 95: mostly 20-45 ms (was 37-270), a nearly white noisy one 180 (was 160). Absent text: about equal (85-230). find_all in photographs or on an even colour: up to 1.6 times slower, a one-colour template with find_all 23 -> 90 ms.

## Added after the merge: tests/cvmat against the real OpenCV
191 cases, all compared, 0 differences except Lab -> colours (1 level in 3 of 100 bytes). Bytes now use OpenCV's own arithmetic in every colour conversion, resize (linear, cubic, lanczos4), warp, get_rect_sub_pix,
gaussian_blur, pyr_up/down, add_weighted, equalize_hist; 31 of 33 tolerances of the suite are gone. All matrices recorded on the phone (cs17 to cs20) come out equal as well.

# Second round (0.12 on the phone against the recorded answers; branch work/cscr)

486 lines of the original (36 scripts cs*, ocrs, ocrt) were not given by 0.12. Counted by program and by reading; the split between (a) and (b) is approximate.
- **(a) not comparable, about 50**: clock in the status bar (cs10), addresses (cs13), order of a hash (cs28, cs24 det), times (ocrs), screen that has changed (cs14 isc, cs33), order of JSON keys (ocrt).
- **(c) real, about 135**: 129 lines now equal in the host engine, the rest (rectangles, translation) only on the phone.
- **(b) accepted, about 300**: reasons below.

About 30 more scripts (cs35 to cs66) were written for this round, because the second look found functions whose results had never been compared.

## OCR, find_image on the real device
Apple's engine: text, boxes and confidences equal to the last digit. find_image: places and scores equal except in the 6th to 8th digit; places of EQUAL score come in another order. image.cv matrices equal except float noise.
With engine apple the original pays no attention to white_list and black_list ("Hello 123" with a list of digits stays "Hello 123"); ours does the same.

## Errors of ours found in this round
- **Regression of 0.12**: tostring() of a coreml array gave another text than 0.11 and the original.
- min_area_rect gave the angle in RADIANS while box_points takes degrees: box_points(min_area_rect(c)) was wrong. min_enclosing_circle gave (centre, radius), the original one table { center =, radius = }.
- dm_ocr(dict, { sim = 80 }): the table was ignored, only exact matches were found. nms, nms_threshold added; overlap up to a fifth is allowed. remove(line with its line end) is false.
- cv_to_shapes, cv_find_shapes, cv_find_polygon, cv_compare_image worked by rules of our own; now by the measured ones (all recorded coordinates equal). cv_find_polygon takes { min_side_length, max_side_length, min_area, max_area }.
- image.cv: gray with 14 bits as in OpenCV 3.4 (one of 400 pixels was off by one, which moved borders); order of contours and hulls; thick lines and circles pixel by pixel; colours are { red, green, blue }; draw_contours takes one contour.
- detect_rectangles: default minimum ratio and the cropped area; translation of pictures of two sizes.
- coreml / onnxruntime: decoders, masks, db_postprocess, trackers, tokenizers had never been compared and did not match: class numbers from 0, masks as sparse tables, option names, words of raised errors.

## Speed on the phone, original | 0.12, ms
full OCR 1418 | 1345, OCR of a row 529 | 525, find_color absent 37 | 8.5, found 7.5 | 8.3, find_image 40x40 found 229 | 57, 120x40 found 414 | 44, 120x40 absent 415 | 148, 40x20 absent 233 | 57, get_color 4.86 | 4.78, screen.image 10.3 | 7.4.
Slower than the original: OCR level fast 47 | 75, find_image with downscale 0.5 86 | 108, binaryzation 5.2 | 9.0, png_data 19 | 27.

## Stays different, and why
- (ocr_text without an engine: solved, last part of this file.) downscale: ours gives the exact pixel. Order of equal scores: the original's depends on float noise.
- More lenient: arguments that the original refuses are taken (tables for sizes and points, missing kernel, numbers as colour, find_image(picture, 90)). Extra results, extra fields (line, sim), reasons after nil.
- Words of some argument errors: is_colors, find_color, image(x), rotate_xy, touch ids, destroyed pictures, tostring of a dictionary ("matrix_dict (n ...)").
- draw_image(img, x, y) works in ours. resize_copy with 0 is an error in ours. image:resize is off by one level (Core Graphics). put_text and get_text_size use a system font, not OpenCV's stroke fonts.
- dm_ocr with a similarity below about 20, or nms = false with a similarity around 50: more places than the original. Its way to pick them could not be found out; 80 and above is equal.
- intersect_convex_convex of two shapes that do not touch: the original answers one point at 3.4e38, ours nothing. fit_ellipse of a degenerate set.
- apple_register_translation of two pictures of DIFFERENT size: 7 of 17 trials equal, most others off by one pixel; the exact rule is open. Same size: equal.
- coreml: negative axes, -1 in reshape, tables as tensors are taken; seeds of sample_logits; 7th digit of db_postprocess.

## Never compared, not checked
- Running a CoreML or ONNX model: there is no model file on the phone or here; copy_from_bytes.
- The fixes of this round are NOT on the phone (0.12 is). Only the options for detect_rectangles were tried there by hand. After the next build: image_check.lua (its checks detect_rectangles, shapes, dm_ocr options fail on 0.12 and should pass), then recmp.sh for cs*.

## Checks
hb.sh, tc.sh OK after the last merge (ac99850), darwin.sh OK before it (that merge changed no C file); tests/cvmat with the real OpenCV 4.5.4: 209 cases OK (points, order, drawing); dictionary, imgops and mdlua C suites OK. 455 answers of the original added to tests/compat/observed_cs.lua.

# Programs of the built-in shell

## Complete for normal use
All text, checksum, encoding, file and system programs of the list; zcat family, .Z both ways; xz and lzma both ways (the app already uses the system's liblzma, whose decoder reads .xz: no decoder of our own was needed);
openssl dgst/enc/base64/rand/version; getopt of util-linux; umask (one command line, one subshell).
Extended attributes, BSD flags, priorities and kernel messages of what belongs to root go through the root helper (new requests MR_MARK, MR_PRIORITY).

## Partial
- pr: with several columns and tabs in the text the blanks differ from GNU in some lines. ptx: no -G -O -T -W -S -b. sdiff: no -o (needs a terminal). diff3, sdiff: among equal lines another line than GNU's is chosen in rare cases.
- openssl: AES (cbc ecb ctr cfb ofb), md5, sha1, sha2 only; no des, sha3, passwd, keys, certificates. "openssl version" says "OpenSSL 3.0.8 compatible subset (XtouchPR)".
- mknod b/c and chroot are refused. shutdown: only "now". w: no idle time and no program. last: only the present sessions. locate needs updatedb first. dircolors -p prints a short list.
- stty accepts settings and answers "size" with 24 80, as TASK.md asks; the original answers "Inappropriate ioctl for device", exit code 1.
- csplit --suppress-matched with a pattern removes the line, as documented; coreutils 8.32 keeps it.
- tput and clear without TERM fail like the original.

## Seen, not touched (other files)
- printf turns the byte \001 into a backslash. `cat /dev/urandom` gives nothing. mkdir makes 0775 instead of 0777 before the umask. PWD keeps the value of the process after cd. `time ( … )` is a syntax error. uname -p prints nothing (the original: arm).
- diff prints one hunk from the first to the last difference; `hunks` in std_more.lua finds the changes as GNU diff does and could serve it.


# Shell language

## Files
- `Lua/compat/std_lang.lua` tokenizer, recursive descent parser, expansion, arithmetic, patterns, redirections, tree executor, pipelines, jobs. Replaces the text based parser.
- `Lua/compat/std_builtins.lua` echo printf test read cd set export local declare getopts trap kill wait alias type command ..., and the lookup of commands (`which`, `/usr/bin/<name>`).
- `Lua/compat/std_sed.lua`, `std_grep.lua` rewritten; `std_regex.c` own matcher (GNU BRE/ERE, a part of Perl's), needed because Apple's regcomp has no `\+ \| \w` in basic expressions.
- `Lua/compat/std_shell.lua` keeps the programs. New parts are listed in `std.c` ("lang", "builtins", "grep"); everything else is globbed.
- `tests/shell_compare.py` (harness), `tests/shell_cases.txt` (2167 fixed cases), `tests/shell_random.py` (generators), `tests/compat/std_shell.lua` (engine suite, extended).

## Works (compared with dash 0.5.11, bash 5.1, GNU sed 4.8, GNU grep 3.7)
Everything in the task list for dash, sed and grep. The five points of the coordinator (which/command -v/type, full paths, `[ -x ]`, exit code 127, names of std_more).

## Partial or different on purpose
- bash: about 0.5 % of random bash scripts differ: the prefix `environment:` in messages inside functions, side effects of here-strings of external commands, `[)` in `arr=( )`.
  Not there: coproc, fc, complete, declare -n, body in `type f`, job control. `>( )` runs its commands after the command has ended.
- With `sh`, `[[ ]]`, `(( ))`, `let`, `source`, `<<<`, `&>`, `set -o pipefail` work although dash refuses them (the released version had that, the suite asks for it).
- One process: background jobs take turns with the shell (run until they sleep); at the end they get 10 s. `$!` starts at 100001. `ulimit` only shows. `set -v` prints nothing.
- sed: no `e`; `--posix` only partly. grep: `--color` never colours, `-T` widths simplified, `-r` in alphabetical order.
- Known rest: in GNU `^`/`$` in the middle of an expression also match at a newline inside the text; ours only with M.
- Not tried on a phone.

# Tesseract (work/tess)

The original answers `image:ocr_text` / `screen.ocr_text` with a language ("eng"), with {} or with `engine = "tesseract"` through Tesseract 3.02 (its handbook names the version, `image.tess_ocr._TESSERACT_VERSION` is "3.02.02").
XtouchPR now has the same version from its public source, with the English data that the Tesseract project published for 3.01.

**Result: 171 recorded calls, 171 equal** - text, every box, every confidence to nine digits: 157 answers in tests/tess/observed.lua (43 pictures drawn by scripts: sizes from 8 to 140 points, colours, noise, gradients, a table, turned
and slanted text, a whole screen; lists, languages, engines, data_path, binarization, messages) and 14 with other language files (English of 3.02, simplified Chinese, two languages at once), compared by hand because those files are
22 and 40 MB. The same calls give the same answers again on a recognizer that was used before.

## Observed
- Vision reads without options, with engine "apple" or "vision" (any case), and without an engine when `lang` is exactly one of `image.vision_supported_recognition_languages()` or a table that has one. Everything else is Tesseract, also
  engine names that do not exist, `engine = 5`, "en-us", "en-US+eng".
- Options read: engine, lang, white_list, black_list, data_path. No psm, no tessedit_*. Lists and data_path that are no text are ignored; `lang` must be text. The page is always read as one block (the default of the library).
- The picture goes in as it is, four bytes a pixel, colours multiplied by alpha: no scaling, no gray. Tesseract finds the threshold by itself (Otsu for each channel). The third argument (number, table, text, true) binarizes before.
- Results: the text with line ends and an empty line after each paragraph ("Hello 123\n\n"), one row for each letter { text, x, y, w, h (integers), confidence (float, that of its word) }, `rows.text` = the letters without blanks.
- `data_path` is the folder that HOLDS tessdata. Messages: "':ocr_text' load `/var/mobile/Media/1ferver/tessdata/xx.traineddata` failed." (always with the normal folder, also with data_path), "screen.ocr_text load ...", "load ..." for
  tess_ocr; "string as `XXXXXX-XXXXXX,...` expected". `img:tess_ocr(language or options)` has no third argument.
- "eng+xx" reads with what is there. A damaged or wrong language file ends the script service of the original.

## Ours besides
- A damaged file, or one made only for the neural network of version 4, raises the message for a missing file; the log says why. Files of version 4 that still have the old data work.
- A language without a file is read by Vision when Vision knows it and the script did not name the engine; Vietnamese always. The original raises an error.
- Corners of the region in any order: the original reads the right part but counts the places from the wrong corner. Ours counts them from the corner of the screen.
- `ddddocr` keeps Vision; TouchSprite's ocrText and localOcrText are Tesseract since 27 Dec 2026, as in the original; the list of characters of `ddddocr` works again.


# What had never been compared (24 December 2026)

26 scripts, about 2,000 answers; 1399 are kept in `tests/compat/observed_cx.lua`. The interface of every function is in `docs/COMPAT-STD.md`.

## Errors of ours that a script would have met
- `sys.lchmod(path, "0644")` read the text as the decimal number 644 and set other rights; "rwxr-xr-x" was refused. Both forms are documented.
- `print(table)` wrote "table: 0x…", the original writes the table out; `print.out()` ended with a line break the original does not add.
- `sys.task`: `:stdout():read()` right after `launch()` gave "" instead of waiting; `launch()` raised for a missing program instead of `false, reason`; `termination_reason()` said "uncaughtSignal", not "signal"; ten methods were missing.
- `os.run(command, seconds)` ran to its end in the built-in shell; with a shell it said "signal" instead of "killed". The third argument (input) and a table as command were not known.
- `file(path):reads()`: `file` could not be called. `dpopen.open` gave nil without a shell, and its objects were no file handles.
- `thread.set_block(id)` stopped all other tasks, and the sleeps of tasks ran one after the other from then on.
- `minirsa.private_sign` hashed the digest a second time and used SHA-256; `public_verify` took its arguments in another order.
- `argchecker`, `functor.bind`: argument order and rules guessed wrongly.
- `ftp.cmd()` failed with an error of our own code; `proc_queue_push(name)` without a value, `rootfs(table)`, `debug.upvalueid(f, wrong index)` raised nothing.
- 172 of 267 argument errors named the function in another way than the original.

## A script seen through the interface
| | original | here |
|---|---|---|
| uncaught error, also in a task or `error({1})` | `is_running` answers code 3 with `data.runtime_error` until `recycle` | the script has ended: code 0, and `data.runtime_error` keeps the error until the next one starts |
| while it runs | code 3, `data.runtime_error` "", `data.is_script_paused` | the same |
| tasks still running after the last line | running until they end; daemon tasks do not count | the same |
| wrong syntax (`spawn`, `check_syntax`) | code 2, "1: unexpected symbol near '='" | the same (there was `[string "Moc"]:` in front) |
| `get_last_error` | 404 | 404 |
`thread.wait` comes back up to 300 ms late there, at once here.

## Constants
All 1,065 numbers and texts of the modules and the 25 of the global table are equal, except 30 version texts ("for Lua 5.4").

## Calls that ended or changed something in the original
`secureview.add_subview` and `set_secure` with real views ended its process, twice; XtouchPR was closed with it. `start_daemon()` and `root_start()` without arguments each started a process that was gone right after. Do not repeat them.

# Network, large data, remote commands (24 Dec 2026, 0.16 against the original; a server on the PC)

- `http`, `socket.http`, `ssl.https`, raw TCP/TLS/UDP, `copas`, websocket: about 330 answers. Fixed: uploads over TLS above the send buffer (waited until the timeout), relative redirections over https, `getsockname` as a number,
  websocket `connect` answers `true` alone, empty frames, reasons of TLS errors.
- `http.download` (105 cases): own connections as curl there. Stays different on purpose: redirections are followed, an answer without a length or with a gzip label is taken as it is, spaces in an address are escaped (all of these fail
  or save the wrong thing there); a file that is longer than the remote one starts again, as there.
- Everyday functions with 1 to 20 MB of data (62): results equal. Slower than there after the change: file.exists and lfs.attributes (about 40 against 25 microseconds a call), plist with thousands of entries (430 against 265 ms).
- Remote commands: 59 read-only questions. Fixed: every method is taken (GET as well), the sentences of the original for programs, pages 404/415 of /download_file, the host name with .local. Commands that write or delete were not
  asked: what an empty name does there is not known.
- `sys.input_box(text, 1)` without an answer never came back in the original; ours gives "" after a second. An abnormal end of the original's script process closes XtouchPR when the original had opened it.

# lcurl, cURL (24 December)

The modules are the real ones now: Lua-cURLv3 0.3.13, as in the original, on libcurl 8.24.0 with mbedTLS (the original: libcurl 7.85.0 with OpenSSL 1.1.1q). Compared: the recorded answers of the original (39 results of the network comparison, 102 of two more
scripts), 700 names and constants, and 354 cases against curl 7.85.0 with OpenSSL built on the PC, which had given the same 141 answers as the original (tests/compat_net/lcurl.lua; bytes of the requests included).

## Fixed
- `ssl_verifypeer = false`, redirections only when asked for, mime, proxies (HTTP, CONNECT, SOCKS4/5), cookie files, `maxredirs`, resumed transfers, digest, transfers of a multi at the same time, share, url; every getinfo value
- request headers byte for byte, answers in their own pieces, the status line and header lines as sent, a broken connection leaves what has arrived and its own error
- `version_info`, floats as constants, `cURL.easy` objects, error objects with `==`
- HTTPS without a CA of the script: works for servers iOS trusts. The original has no store and refuses all of them, with the words we use for bad certificates

## Stays different
- no TLS-SRP; TLS 1.0/1.1 by OpenSSL 1.1.1w after mbedTLS was refused, on a second connection (Lua/oldtls.h) (SFTP, SCP by libssh2, SMB and NTLM are there since 27 December); `version()` tells our versions; INFO_TEXT lines of the debug function have other words; `getinfo_certinfo` has no "X509v3 …" lines
- `cookie = "…"` goes along with a redirection to the same host and its subdomains, not to strangers (the original sends it everywhere)
- an upload that ends before `infilesize` is READ_ERROR at once (there: waits for the time limit); a chain of more than 30 redirections ends (there: never, unless `maxredirs` is set); cookies last 400 days at most
- closing a handle inside its own callback, a closed multi and similar mistakes are errors of the script (there the script process crashes)
- (module `path` is in both: 242 names a script may `require` were tried on 24 December, the same 242 answers)

# Files, archives, shell, answers of setters (24 December, 0.19 and 0.20 against the original on the same phone)

How it was compared: the same script in both, then the folder is listed (name, kind, rights, owner, size, date, link target) and the NUMBER of returned values is compared, not only the first one.

## Fixed in 0.20 (checked on the phone)
- `file.unzip`, `file.zip`: no limit on sizes and entries (one entry above 64 MB or 256 MB together failed and left half an archive); dates, links, `a\b` names, `__MACOSX`, damaged entries, rights 0755 and owner 501 of the whole target; ZipCrypto.
- Shell: `/rootfs/...` is the real disk. RootHide's shell has that name, our own shell did not, so `rm -rf '/rootfs/...'` did nothing. `unzip`, `zip`, `ls`, `mkdir`, `rmdir`, `rm`, `cp`, `mv`, `ln`, `touch`, `chmod`, `chown` rewritten.
- Functions that set something return nothing; `touch.tap` nil; `touch.show_pose` the state before; `deviceIsLock()` 1 = open, 0 = locked; `device.unlock_screen()` whether it was open already.
- Notification functions, `dispatch_*`, `objc_try_catch`, message centers: arguments and answers.
- 24 ways to delete with the shell and every deleting function: equal. 208 shell commands on the phone: 165 equal, the rest mostly quotation marks in messages.

## Fixed in 0.21 and 0.22 (checked on the phone)
- `tar`, `find`, `date`, `sort`, `head`, `tail`, `od`, `hexdump`, `gzip`, `diff -r`, `fold`, `rev`, `mktemp` rewritten: 430 commands against GNU programs on the PC; on the phone 198 commands against the original, 190 equal, the others differ in a word or in the order of a listing.
- Texts of 150 MB, `file.reads` of 150 MB, `proc_put` of 2 MB, 60 MB through `io.popen`: as there.
- Number of returned values of about 250 more calls (pictures, colours, files, JSON, network, web views, dialogs, settings, rights, processes). Changed: `webview.show/hide/destroy`, `save_to_png_file`, `save_to_jpeg_file`, `sys.killall` (nothing), `sys.kill/chmod/lchmod/chown/lchown` (0 or -1), `sys.dlopen` (0), `sys.clear_dir`, `sys.rm_rf`, `plist.write`, `os.execute()`.

## Stays different
- New files belong to `mobile` (501), in the original to root: the app itself has to be able to change them.
- A link that exists is replaced by `file.unzip`; the original stops there with an error and leaves the rest out.
- Archives of `file.zip` carry one more date field. `accelerometer.*` and `app.set_badge` have no effect on iOS 15 in either.
- `cp -r d d` copies nothing here; GNU leaves a partial copy.

# Dialogs, tasks, xui, touch objects, helpers (24 December, 0.22 against the original)

About 1,800 answers in 28 scripts, with the number and the type of all results; kept in `tests/compat/observed_uin.lua`.

## Fixed (in the source, on the phone with the next release)
- Items of a dialog (`local dlg, item = d:add_input(…)`) had no methods: `item:get(key)`, `item:set(key, value)`, `item:remove_from_dialog()`. A default given as a table, checks of `add_*`, `set_timeout(s, submit)`, `add_datetime`.
- `thread.wait(thread.timer_start(…))` came back at once and `thread.kill(timer)` did not stop it: a timer is a task there, with the same number inside its function; `timer_stop` ends a function that is running.
- The error callback of `thread.dispatch` ran as another task after `thread.wait` had returned; it is the same task. The second argument has to be a function, the function gets no arguments.
- `thread.disable()` followed by `thread.dispatch` and `thread.wait` never came back; now the error "`thread` is disabled.".
- `sys.alert(text, "x")` and `dialog(text, {})` waited for ever, now errors of the argument.
- `xui.set` and `xui.write`: bytes that are no UTF-8, tables with numbers and names as keys, a list as the whole store were refused; whole floats come back as integers, text ends at a NUL.
- `table.load_string("return {…}")` is refused; `hid_start_record` while it records answers false; `register_record_notification` returns nothing; `tap` one nil; web views take ids as text, words of WebKit in English, a date as "".

## Stays different
- `thread.disable()` starts the script again from its first line there. Here it goes on: no difference for a script that calls it first.
- Extra here: the module `ui_element` (`require` fails there), more functions in `dialog` and `thread`, the fields inside dialog, touch and key objects, `app.input_text` and `setDeviceOrient` (the original answers "removed for policy reasons"), `item:insert_to_dialog` (refuses every dialog there).
- `webview.eval`: a NUL ends the text here. `findImageInRegion` without the sixth argument and pictures larger than the region are errors there.
- `xui_dialog_dismiss()` without an argument ends the script process of the original: do not call it.

# image.cv in depth, 24 December 2026

1472 calls in 15 scripts, side by side on the phone (original 1.3.8, ours 0.22); 1190 answers are kept in `tests/compat/observed_cvn.lua`. Our answers after the fixes were compared in the host engine, not yet on the phone.

## What the original's functions take (found by looking which fields they ask for)
- The last argument is a table of options. Nearly all functions that give a matrix know `return_image = true` (a picture instead of a matrix); blur, gaussian_blur, median_blur, threshold, resize, rotate, flip, transpose, erode, dilate,
  morphology_ex, warp_*, cvt_color and flood_fill also `inplace = true` (the given matrix changes; a picture never does). pyr_down, pyr_up, remap, repeat raise "... does not support opts.inplace=true". A number there: "attempt to index a number value".
- threshold: `return_threshold` (the value comes first). find_contours: `return_hierarchy` (second result: next, prev, first_child, parent; places from 1, 0 none). flood_fill: `mask return_mask connectivity fixed_range mask_only new_mask_val`.
  sobel, scharr, laplacian: `ddepth ksize scale delta border_type`. normalize: `alpha beta norm_type dtype` (0 to 255 without). add, multiply ...: `dtype`. resize: `fx fy interpolation width height`. remap: `interpolation border_type border_value`.
  calc_hist: `channel hist_size ranges mask`. pyr_*: `width height`.
- blur and median_blur take one size, gaussian_blur two; even sizes become the next odd number. erode, dilate, morphology_ex want a matrix as kernel.
- Words without prefixes, any case, or OpenCV's number: "invalid cvt_color code: 6", "invalid border type: BORDER_CONSTANT". cvt_color knows 40 names and no numbers.
- Nothing that is given changes: set_to, line, rectangle, circle, put_text, flood_fill, copy_to, insert_channel return a changed copy (a picture for a picture; set_to a matrix). Only resize(picture, w, h) changes the picture.
- Numbers in place of a second matrix are colours for matrices in colour (0xRRGGBB, { r, g, b }, { red =, green =, blue = }; 5 is blue 5), alpha 255, rounded to the type of the matrix first. absdiff and bitwise_* want matrices.
- Points become whole numbers, others count as 0. arc_length and approx_poly_dp are open unless told otherwise.

## Fixed besides
getmetatable(matrix) and getmetatable(dictionary) give the table of methods (scripts can add their own); cv.is(picture) is true; to_image is opaque; HSV back to colours (cut, not rounded, in groups of 16 pixels: whole screens were off by one);
phase (OpenCV's polynomial); distance with mask 5; moments and hu_moments of matrices; ends of rows in filled polygons; get_text_size (widths of the letters); normalize and float pictures in single precision; oper_merge (pictures as
parts, codes 0, 3, 4, argument errors); detect_templates passes over what is no picture; find_image wants a table of options; load_pixels_data gives a second result (seconds); names, numbers and lines in argument errors.

## Stays different, and why
- Matrices have more methods in ours (width, height, rows, cols, at, get, set, crop, to_table ...).
- Lab: single bytes off by one. match_template, fit_line, transform: the sixth digit. hough_circles in noise finds circles where the original finds none. put_text draws with a system font.
- What ends the original's process (wrong number of channels, norm "minmax", match_template method 6, resize without height, flood_fill of a picture) raises an error or answers in ours.
- matrix_dict takes lines only when they are well formed; the original also "a$C3C$1.1.4$6". load_pixels_data of the original shows garbage colours. A reason as second value after nil or false.

# Queues, shared values, deep copies (24 Dec 2026, installed 0.23 against the original)
About 150 recorded scripts ran again in the installed application; none got worse than in 0.22. What was still wrong and is right from 0.24 on (tests/compat/observed_dc.lua):
- proc_queue_push, _front, _back: empty text is not added, the answer is the number of values there are. The third argument limits the queue only when it is an integer above 0; "2", 0, -1, 1.5 are no limit.
- Any text is a name of a value or queue (empty: nothing is kept; with a NUL; longer than 256 bytes). proc_dict_run names its code [string "proc_dict_run"].
- table.deep_copy copies metatables, with __gc (runs for the copy too) and __mode, and asks __pairs. A copy of json.array_mt is no array any more. Libraries that XtouchPR opens at the first access and tagged values of `plist` keep theirs.
- clear.keychain(name) answers "ok".
- ui_element_builtin.text_element_at_position wants whole numbers: centerPoint often ends in .5, so round it first.

# onnxruntime and coreml against the original (24 Dec 2026, about 560 calls; tests/compat/observed_ort.lua, tests/ort/observed.lua)
- The original contains ONNX Runtime 1.24.4 with the providers CoreML and CPU. Ours is the same version from Microsoft's package; XNNPACK, which that package knows too, is not listed.
- Quads: the picture is warped (OpenCV, corner to corner) to round(longer side) in both directions, turned left when auto_rotate_tall and height >= 1.5 width, resized to width x height or to content_width x content_height inside it (both must be given). The rest is 0, or the border when border_type names one. letterbox centres, top_left_letterbox does not. pad_color is not asked.
- mask_iou with compare_size n (or width and height): each mask is cut to its bounds and drawn n x n with floor(i * size / n). Sizes that differ without it are an error.
- proto_masks counts sums above 0. decode_dense_detection: rows must match the grid; boxes are cut to the picture unless clip_boxes is false.
- tensor_from_image: center_crop divides towards 0; add_batch = false gives chw/hwc (onnxruntime); coreml knows only the layouts nchw and nhwc.
- Values: numbers, texts and booleans become tensors without dimensions, whole numbers int64, others double.

Stays different: tables are taken where the original wants a tensor (nms, ctc_greedy_decode, box_points); run_into fills tensors given by place too; tensor_from_image without options works (the original reads a region of size 0); a missing input of a binding is named before the run. The original's process ended while a sparse tensor was read: not compared.

# image.cv masks (24 Dec 2026, tests/compat/observed_mask.lua)
A mask is an argument, never an option: bitwise_and/or/xor(a, b, mask), bitwise_not(a, mask), set_to(m, value, mask), norm(a, kind, mask), mean(a, mask), mean_std_dev(a, mask), min_max_loc(a, mask). add, subtract, absdiff,
add_weighted and copy_to pay no attention to one; multiply and divide want a number there. calc_hist takes it as the option `mask`. reduce with "avg" gives the type of the source.

# Paddle (24 Dec 2026, about 330 lines of text and boxes; tests/compat/observed_paddle.lua, tests/paddle/run.sh)
- What the original does with a picture: scaled with alpha (bilinear) to downscale x size, each side up to a multiple of 32, blue first; the text model sees that picture, corners are whole pixels of it, and the lines are cut out of it as well (perspective, black outside, turned left when height >= 1.5 width), turned by 180 degrees when the direction model says so with more than 0.9, 32 rows high and int(32 * w / h) wide. Boxes: whole part of corner * size / reduced size.
- yolov3: the picture in its own proportions, sides up to multiples of 32, its size given as { width, height }. The model takes them as height and width, so boxes end at the height on the right side; x = X / w * W, y = Y / w * H, width = (|X2 - X1| + 1) / w * W, height = (|Y2 - Y1| / w + 1 / h) * H.
- config.txt: every line counts except that det_db_box_thresh and det_use_polygon_score changed nothing in the pictures tried.

Stays different: a reduced picture with a side above max_side_len (960: pictures above 1920 with the default downscale) is scaled once more by the original, which then forgets that for the boxes and cuts at the wrong places, so that it reads rubbish; ours goes back to the right places. Damaged model files end the original.

# Gestures of the TouchSprite names (24 Dec 2026)
Recorded on the iPhone with `hid_start_record(1)` around each call, in both apps, above a web view that covers the screen. Tests: `tests/compat/ts_actions.lua`.
- `tap` is `touch.tap` (15 ms). `randomTap(x, y[, r = 5])` too; what follows is ignored. `touchDown/Move/Up` are `touch.down/move/up`: the finger number is the script's, one event, no way in between.
- `moveTo(x1, y1, x2, y2[, step = 1])` = `touch.on(x1, y1):step_len(step):move(x2, y2):off()`: no pause, further arguments ignored, a table is an error. Steps are 1 to 30 pixels, with fractions.
- `moveTowards(x, y, angle, length[, step = 5])`: the same with the angle in radians, although the handbook speaks of degrees.
- `moveZoomIn(x1, y1, x2, y2[, step = 5])`: both fingers start in the middle and take a step every 10 ms until they are further apart than the two points; the first finger goes to the side only in its first step. `moveZoomOut`: from the two points together until less than two steps are left. With one point given twice the original never ends; ours takes one step.
- `pos:click([ms = 30])`, `pos:dbclick([ms = 30[, pause = 100]])`, `pos:touch_move_to(pos | x, y[, step = 1[, rest = 500[, pause = 0]]])`: steps while more than 5 pixels are left, then from (-4, -4) to the target with 100 ms before each of five places, `rest`, off.
- Not the same: the original rounds the places in between and is one pixel higher there; the ends are equal.

# Colour and offset, capture3, ocr_text (24 Dec 2026)
- `find_color({ colour, offset }[, left[, top[, right[, bottom]]]])`, for `screen` and pictures: the first pixel, row by row, whose channels are each within the offset's. Further numbers, `find_all`, `find_order` and `max_miss` do nothing. Tests: `tests/compat/observed_pairs.lua`.
- `screen.capture3()` -> PNG data of the upright screen, whatever the arguments and `screen.init`. `screen.capture2()` ends the original.
- `screen.ocr_text` takes four numbers first; a table or nothing is an error.
- `screen.find_color` in turned coordinates (`screen.init` 1, 2, 3): the original goes through the upright picture row by row and turns only the answer. That decides which of several places is returned and the order of `find_all`. Pictures (`screen.image():find_color`) and `screen.find_image` go through the turned picture. Test: `tests/screenorig.c`, brute force over every region.
- `sys.available_memory()` = free pages, without inactive ones. `getVPNStatus()` = `device.is_vpn_on()`.
- Read-only functions, wrong arguments of `string`, `table`, `json`, `plist`, `color`, `clipboard`, `utils`, `screen`, `image`, `touch`, `http`: about 900 answers compared this evening, equal except for the words of some messages. `json.encode_indent({})` ends the original.

# Remote control over HTTP (24 Dec 2026, night)
Fixed (what 0.27 answered / what the original answers and ours does now):
- /proc_get of a missing key: code 1 / code 0, value "", message "operation completed". Numbers as value: taken / refused. Words "operation completed", "Operation failed" (were Vietnamese).
- /spawn, /check_syntax: 413 above 256 KB, code 1 for bytes that are no UTF-8, zero bytes and compiled chunks / all accepted. An empty /spawn runs. spawn_args may be any text (proc_get('spawn_args')).
- /launch_script_file of a long file with a syntax error: code 0 / code 2 with the line. While a script runs: code 3 before anything else is looked at.
- /is_running after a stop: error "Đã dừng" / no data; the error begins with "::1: ", not "[string \"\"]:1: "; /recycle clears it. /pause_script and /resume_script without a script: code 1 / code 0. /api/script/pause|resume: 409 / 204.
- /mkdir: made whole paths and accepted folders that exist / one folder, code 1 with "File exists", "No such file or directory". /remove_file: refused empty folders / removes them, a full one is "path: Directory not empty". /rmdir: code 4 for a missing folder or a file / code 0.
- /write_file with wrong base64 ("***", line breaks, no padding): replaced the file by an empty or other one, code 0 / code 2 "Content encoding incorrect", file untouched. detail = path.
- PUT /write_file into a folder that is missing: 404 / 204, folders are made. Errors of /read_file, /write_file, /api/file are the HTML page of the original (404, 415), GET /read_file without a name is code 8.
- GET /read_file, /download_file, /api/file: Content-Disposition with both names, types without charset (text/lua, text/plain), 304 for If-None-Match; /download_file, /snapshot and the pages with any method; "/" answers 200 with a page, not 302; %-encoded command names.
- /applist: 145 entries with services and Vietnamese names / the 55 of app.bundles(), names of app.localized_name(), /var/mobile for those without a container.
- /snapshot: jpg quality 0.8 / 1.0, compress=x is the least quality, an incomplete or reversed region is the whole screen, RGB for the whole screen and RGBA for parts, turned and scaled pictures.
- /deviceinfo: remote_addr with port, bonjour_name = device name, expireDate 2099. Fields of a reply in the order code, message, detail, data.
- /api/system/log and /api/app/state: lines without dates from memory / the last lines of log/sys.log, "\r\n" between them; DELETE removes the file. PUT ?directory of an existing folder 404 / 204. Wrong method on /api/file 400. "Target exists".

Stays different, with the reason:
- After an uncaught error the original says code 3 (running) with runtime_error until /recycle; ours code 0 with runtime_error (known, the script has ended). The same for a script that only yields.
- PUT of a file onto a folder: the original puts the file in the place of the whole folder; ours 404.
- Range gives 206 (original: the whole file). GET /check_syntax, PUT/GET /spawn, POST /read_file of a folder: 500 with an internal error there, a proper answer here. "#!" line accepted. Absolute paths under 1ferver accepted. /api/script/ stays inside lua/scripts ("../" works in the original). /api/file/copy copies folders and makes the target's folder (error there).
- OPTIONS without CORS: 405 (the original runs the command). Lists are sorted, more fields in /applist, /device_auth_info, /get_user_conf.
- A request with a Host name that is neither a number nor *.local gets 401 (protection of the use without password; unchanged). The original does not look at Host.

# Files by what is on the disk (24 Dec 2026, night)
The same script in both, then every entry of the folder is listed: kind, rights, size, links, date changed, date read, target of a link, order.
- Fixed: dates and rights of copies; `file.list(d, true)` (a folder after its content, the folder itself last; a path that does not exist: its name alone); `file.find` (hidden files, `[^…]`, one "/", the order of the folder, a backslash makes plain); `sys.chmod` through links and with `s`, `t`, `511.0`; devices are "Not a file"; names longer than 255 bytes: code 514; `sys.getpgid`, `sys.rnd`, `os.setenv(k, nil)`, `join_wifi('')`, `app.lsof('5')`, `app.*_for_pid(1.5)`; `path` of every process.
- `file.unzip`, names: written on DOS without the UTF-8 mark = code page 437, other bytes as Foundation guesses them (GBK, Shift-JIS, Windows-1252); checked on the phone with the same call. A link of the archive replaces a file, a link or a folder.
- `file.zip`: the extra field was a SHA-256 of each file (minizip-ng), not a date; gone. The bytes of the headers are equal now.
- What the original does with a link that exists: it is replaced when it leads somewhere; when it is broken the original stops with "Failed to create symbolic link … error code: 17" and leaves the rest out. Here it is replaced in both cases.
- `diff`: 400 random pairs of files and options against GNU diff 3.8, 5 differ in the choice between equally short answers or in a heading.

Stays different, on purpose:
- `file.copy(d, d .. '/in/new')`: the original copies into itself until the name is too long (about 480 folders) and then fails; here it is refused.
- `sys.chmod(p)` and `sys.chown(p)` without a value: the original sets 0; here an error of the argument. `sys.ctlbyname` of a name that does not exist: "not enough memory" there, nil and the reason here. `file.touch(p, 2.5)` is an error there.
- `app.bundle_path()`, `data_path()`, `localized_name()`, `used_memory()` without an argument: this application here, an error there.
- Names made by `mkdir_p` and `file.unzip` are stored decomposed there (e + accent), as given here; both find both forms.
- After copying a link, the original gives the file it leads to the rights 0755 (it follows the link by mistake).
- A plist written over one name of a file with two names (hard link) changes both here; the original replaces only that name.
- `kill -9 $$` in `os.execute`: "exit", 137 here, "signal", 9 there. `mkdir_p` on a broken link: another error number.
- A file that cannot be written because a file stands where its folder should be: usually true in both; one archive of ten entries answered "crc check failed" there, not understood.
- Speed: one path costs 25 to 40 microseconds here, 7 to 25 there. It is the system's check of the application for every path; nothing of ours is left in it.

# Life of a script
- Raw descriptors (posix.open, pipe, socket, dup, and those of `unix`) end with the script, as with the process of the original.
- Volume buttons open the menu above every application, also with XtouchPR closed (0.38). The original offers Launch, Record, Cancel, and Pause, Stop, Cancel while a script runs; ours has no Record there. With both installed both menus appear.
- The engine, the web server and the schedule are processes beside the application, as the daemon of the original: closing the application ends nothing (0.38, docs/SERVICE.md).
- A client that sends "Connection: close" and reads to the end of the connection gets that end after 0.1 s (2 s before 0.38, at once in the original).
- iOS drops connections whose source port is the port of the server (one in about 28,000): the same with both.

# Touches and keys, event by event (24 Dec 2026)
- Recorder: the original cuts coordinates, and the event keeps places as 1/65536 of the screen, so 200 reads 199 (375 stays 375). Ours does the same now. Times count from hid_start_record. RA lines of one event with several fingers stand between `touch.hand_begin` and `touch.hand_end`; device buttons have names (`key.down,"HOMEBUTTON"`). Pressure is written for moves only.
- Places: `floor(x * scale)`, then turned, then limited to 0..w-1, 0..h-1. `screen.set_scale(kx, ky)` with init 1 and 2: x * ky, y * kx.
- `:move(x, y)`: start and target cut to whole (scaled) pixels, n = ceil(distance / step_len) steps when n > 1; step i is at (x0 + c * (len * i + 1), y0 + s * len * i - c), c and s = cosine and sine of the way; then the target. Pressure and angle are checked and not used; `:off(x, y, pressure, twist)` uses them.
- `:press(p[, speed])`: 1, 2, ... p and p once more (ours: at most 100 events or one every 4 ms). Below 1: one move with the natural pressure. The original leaves the finger down after `o:off() o:press(3) o:off()`, ours lifts it.
- Natural pressure 1 to 17 and an angle of 0 to 360 degrees at random with every event; `set_mode(1)`: angle 0. In move, less than 1 means natural.
- `send_multi{ {what, finger, x, y[, pressure[, twist]]}, ... }`: 'on', 'off', anything else = move; a move of a finger that is up and 'on' of one that is down do nothing.
- `setScreenScale(on, w, h)` = `screen.set_scale(750 / w, 1334 / h)`: all three values are needed (integers); pos and its lists stay unscaled.
- `multiColTap(list[, degree = 95[, wait = 500]])` looks again until the time is over. `snapshot` writes PNG also as .jpg, a missing coordinate = whole screen. `snapshotRegion(..., percent)`. `findImageInRegion` needs a sixth number. Only `findImageInRegionFuzzy` uses its degree. `randomTap(x, y, 0)` is a radius of 1. `rotateScreen`: 90, 180, 270, -90, everything else upright. `init(1, 2)` is 1. `pressHomeKey()` without a number is an error; `doublePressHomeKey` has no pauses.
- `key.press('!')` = Shift, 1; `key.down('!')`, `key('!')` = 1. `key.press(name, anything)` ignores the rest. `sys.input_text`: Cmd, 300 ms, V, 300 ms; ours Cmd + V in 50 ms and 300 ms afterwards. Both leave the text in the pasteboard.
- Listeners of the device (recorder, xxtouch.hid_event, pages of a script) miss events that follow each other without a pause, in both apps; applications get all of them (Calculator, 8 digits, 5 times, both apps). Ours keeps 0.2 ms between two events.

## Stays different, with the reason
- tostring(touch object) after :off(): the original raises an error, ours says "touchevent: released".
- touch.on(1.5, 2, 3) and degrees with a fraction: internal errors in the original, ours cuts. `snapshotScreen` always fails in the original, ours writes the picture. findImageInRegionFuzzy kind 3 (several names) finds nothing in the original. setScreenScale(false) without the size is accepted.
- `inputText` takes 9.4 s in the original and typed nothing in the one text field it was tried on; ours pastes at once.
- require 'unix' is the same library (lunix) in both. Different on purpose: symbolic modes start from the rights the file has (the original from none: chmod(f, "u+x") leaves mode 0100), chroot is refused, exit and signals end the script and not a process (docs/EXTLIBS.md, 3.6). Seen with the unchanged library on a computer, not yet compared on the phone.
- app.input_text: "removed for policy reasons" in the original, types in ours. More key names (ENTER, LEFT, UP, NEXT, VOLUME_UP ...).
- hid_start_record goes on after the end of a script in the original (the next script reads it); ours ends with the script.
- Several fingers on a page of webview.show: the page of the original sees one finger at a time, ours all of them.
- sys.input_box, sys.alert: the RETURN key of key.press answers the dialog in the original, not in ours (drawn by our helper process). Belongs to the dialogs, not worked on here.

# Screen, pictures, dictionaries (24 Dec 2026, night)
What is said above about places of find_color with points before the first one, the font of put_text, Lab and thresholds above 100 is out of date.
## Fixed: results of a normal script were different
1. find_color with points left of or above the first one: another place was returned (44 of 480 random searches). The original looks from max(left, -smallest dx) to right - largest dx, so points before the region count; every second
   row and column is counted from there.
2. screen.set_scale / set_dev_size: find_color answers in pixels, not in script coordinates; distances from a first point 0, 0 are pixels; scaled places are cut, not rounded; get_color, is_colors and touches swap the two scales when turned (init 1, 2);
   find_image and ocr_text scale their region and answer pixels; set_dev_size always means the upright screen; a scale of 0 or below is 1.
3. screen.is_colors pays no attention to a fourth number; with xy_tolerance a point outside is no hit, and in turned coordinates nothing beyond the width of the upright screen is found.
4. find_color: a point's own similarity is one signed byte (200 = -56); findColorInRegionFuzzy, findColorFuzzy and ...ByTable(number) go row by row.
5. OCR boxes of text on its side have a width or height below 0 in the original; ours said 0.
6. matrix_dict: lines are kept as they are, in the order of the original's hashed set (all recorded orders come out, also after removal); of two equal glyphs the first in that order is the answer; left and right move the box;
   what counts as a line (260 cases); load_file(-1).
7. screen.compile: a matcher object: match([picture]) -> number of the group, destroy, is_destroyed, #, tostring (26 lists).
8. image.cv: hough_circles and put_text (all 8 faces, Cyrillic in "complex") as OpenCV, pixel by pixel; Lab back to colours without the last level; cv_to_mat / from_image(picture, "rgb", "rgba", "bgr", "gray"): the name was ignored.
9. get_color(-1, y) and set_color with negative places of pictures: the distance counts. Which types count for max_miss, xy_tolerance, max_results, find_order, csim_algorithm. find_image above 100 finds nothing; screen.find_image does not look one pixel over its region.
10. screen.image with both corners before the first pixel is the whole side. Messages and order of the checks: is_colors, find_color, find_image, binarize*, cv_resize*, resize*, jpeg_data, dictionaries, rotate_xy, also after "return im:f(...)".

## Speed on the phone, original | 0.27, and gain measured on the PC
binaryzation(number), cv_binarize 4 | 8 ms (no division any more), resize to a half 0.5 | 7 (0.3 on the PC), enlarge 5 | 29 (1.8 x), gray matrix 3.6 | 33 (one pass), replace_color 4 | 6.5, find_image downscale 0.5 56 | 88 (reducing 38 -> 4), turn_* 0 | 4.5 (blocks).
Everything else measured (43 calls) is as fast or faster; find_color 9 times, find_image 5 times, is_colors 20 times. Still slower: screen.keep 7.3 | 9, with init(1) 7.3 | 11.3.
Memory: loops of 60 to 2000 dropped pictures, matrices, dictionaries: nothing stays.

## Stays different
- find_image: a corner given in the wrong order or outside gives wrong places in the original, ours the right ones; downscale: exact pixel; places of equal score and flat templates with find_all (float noise); at exactly 100 the original often misses an exact copy.
- dm_ocr below 20 % and nms = false: more places. resize_copy(0, h) is an error in ours. #dictionary works in ours. findImageInRegion without the 6th argument works in ours.
- mask + downscale raises in the original. turn_right is done at once (only time shows it).
- Our red stop button lies over our own app's windows and is in every screenshot while our app is in front (OCR of the whole page read it as "9"). Not my area; scripts that show a full web view see it.

# Models and helpers (24 Dec 2026, night)
- Small Core ML models were written by hand (protobuf) and run in both. Requests are userdata; `results()` also holds the last plain run; a second call while one runs: nil, "predicting"; options that are no table count as none; inputs must have the exact type and size (integers: 3.0 is refused, booleans count, text takes numbers); metadata under Apple's names; class labels keep their type; `uses_cpu_only()` is only the flag; `close()` returns nothing; every other word in tests/handbook/coremlmodel.lua. Vision: boxes are whole pixels (cut), confidence = that of the best class, other models give a list without names.
- "Error in declaring network." comes from the GPU while the application is in the background (same models open in front with `all`). Falls back to the CPU; onnxruntime's Core ML provider the same way.
- sample_logits: mt19937_64(seed) / 2^64 over the choices sorted by probability; top_k, then min_p, then top_p, each on what is left.
- db_postprocess drops places whose side on the picture is below 4. scale_* and decoders: one of width/height given, the other counts as 0. border_value: a number is the blue part. Fractions as column indices count as 0.
- ddddocr: grey / 255 without mean, 64 high; places 416 x 416 blue first, left top rounded down, right bottom up. set_ranges(text or table) filters characters.
- utils.qr_encode: level L, mask as Core Image, floor(size / count) pixels a cell, centred, shadow moved by round(size / 64), Gauss sigma 2 cut at 4.
- ffi: 211 answers, equal. xpp, profile, gps, vpnconf, accelerometer, ui_element_builtin, utils: 192 answers, 14 differed, fixed where a script can notice.

## Stays different, with the reason
- coreml.where with a number as x or y gives a wrong size in the original; ours broadcasts. set_ranges(0..7) of ddddocr always gives "" there; ours filters. Models with whole-number class labels end the original in predict(). Image outputs of vision:predict give {} there; ours gives the picture.
- int64 sums stay exact in ours (the original goes through double). tensor_from_image without options works in ours.
- `async`: the work is done when the request is made, is_done() is true at once (the original really goes on in the background).
- Sparse tensors with places outside the size are refused when made (the original makes them). Masks functions take tensors too. Name of the function in a few messages (onnxruntime.clamp, matmul).
- A picture of another size given to a MODEL request (not Vision) is scaled by a slightly different filter for ratios above 2 (first pixels differ by up to 40 levels in a 4 x 2 picture). Core Graphics, vImage-like averages and Core Image were tried; the rule was not found.
- intersect_convex_convex without contact, fit_ellipse of degenerate sets, dm_ocr below 20, register_translation of two sizes: not worked on tonight.

## Calls that ended the original's process (avoid)
coreml model request predict() with whole-number class labels or a dictionary with whole-number keys as output; io_binding:get_outputs() after a run that failed; tensor_from_quad with a wrong `interpolation`; coreml.image_from_tensor of a 1x1x2x2 tensor; ffi enums (ffi.C.NAME of an enum).

# Network, JSON, tasks, message boxes, pages (24 to 25 Dec 2026, night)
### Fixed
- A `Cookie` header of the script (any case, also empty, table or option) removes the cookies kept for that address, then it is sent. Streams and httpGet/httpPost have no cookies at all.
- Header names and values: texts only, without line breaks and broken UTF-8; other than ASCII goes out as `\u1ebf`; blanks stay. `headers` may be the JSON text of a table. A Content-Type of the script counts for texts and upload_file only, not with `json`, `multipart` or a table as `data`.
- `json =` is the text of NSJSONSerialization ("{\n  "a" : 1\n}"), `params` are added with "&" or "?", `'` is %27. Wrong options raise "bad argument #1 to field 'post' (field `data` must be a string or table)" and the like; a wrong timeout means the default.
- `progress` is called by the clock (100 ms, or progress_interval_ms), errors in it are ignored, true gives -1, nil, nil. No connection or half an answer within the limit: -1, nil, nil; asked, but no answer at all: -1, "", text of the error.
- `listen`: on_error also after `close` inside a callback, on_close for a stream that is closed already, reasons keep their type, errors in English. Events: only LF ends a line, `retry`, empty `event`, "event_too_large", "invalid_content_type:nil", "invalid_status:-1".
- httpGet, httpPost, ftp.*: curl, with the same bytes: no redirections, nothing unpacked, certificates not checked, what has come so far when a transfer ends early. ftp: names count from the login folder, folders are made for uploads, APPE when resuming, a longer local file starts again, functions for every full piece, http addresses work too.
- Forms: lists count from 0 as far as # goes, tables with other keys keep all their keys, null is `<null>`, functions are left out, floats with 16 digits.
- json2.decode: rules, words and places of NSJSONSerialization (2^63 to 2^64-1 turn negative, first of equal keys, a comma may come last, 512 levels); texts that are no UTF-8 are written as data:…;base64.
- An error in a task without an error callback ends the script; no pcall of the script itself catches it. register_atexit runs first.
- table.sort is that of 5.3.1 (6,000 random sorts, half of them with functions that are no order). `require`: any name, './' first, lua before lua/scripts, BOM and '#' line; errors get the place of the call. Tracebacks in xpcall start at `error`.
- webview.show: upright pixels whatever screen.init says; corner_radius in points; pages find jQuery 2.2.3 and its JSON plugin (official files, MIT).
- Message boxes and the keys of key.press (another task presses while the box is open): RETURN is button 0, with two fields only the second time; ESCAPE is the second of exactly two buttons, otherwise nothing; closed by sys.dismiss_alerts: 3.0, empty texts. The key is answered inside the engine (P.box_key, handbook.lua), as no keyboard reaches the process that draws the windows.
### Stays different
- Letters typed by key.send_text and key.press go to the end of its first field, after RETURN to the second; key.input_text and sys.input_text still do not.
- User-Agent (our name), text of UserInfo in errors, boundaries, order of keys. Spaces and `|` in addresses are escaped (they fail there); numbers as multipart values work (they end the original's process); http.download asks once instead of HEAD and GET and follows redirections.
- `thread.disable()` goes on instead of starting the script again: decided, as the lines before it would only run twice there.
- plist and forms keep a text behind a NUL and a BOM in front; string.pack('c4', 'abc') fills up; json2 numbers with 16 digits and more differ in the last digits. curl does not say QUIT when ftp is done.
- httpGet with 0.5 s works (the original answers "" to every fraction).
- Pages of webview.show without an address of their own always have a server: the web server while it runs without TLS, else iOS/PageServer.swift on 127.0.0.1 (port of the system's choice, from the first page to the end of the script; /js/… and /proc_get, /proc_put, /proc_queue_push, /proc_queue_pop, /proc_queue_clear, everything else 404).
- Stays different: a page that hides its address (referrer policy "no-referrer", history.pushState to another path, srcdoc frames) gets 404 for /proc_* from the small server; location.pathname is "/<secret>/" there instead of "/"; /api/proc-value and /api/proc-queue only with remote access on.

# openssl (25 Dec 2026)
The module is the real one now: lua-openssl 0.11.1 on OpenSSL 1.1.1w (the original: 1.1.1q). Its table has the 191 functions of the original, no more and no less (tests/ossl/names.txt); `engine` is missing in both. The results recorded on the
phone before (ciphers, digests, texts and numbers of errors: tests/extlibs/openssl.lua) come out the same. Not compared with the original yet: everything that was not there before.
### Changed against our own module of before
- Objects are userdata; `cipher.get(a) == cipher.get(a)` is false; `cipher.get`, `digest.get` raise an error for an unknown name instead of nil, text, "unknown"; `cipher(…)`, `digest(…)` cannot be called.
- ctx:init(key, iv) of cipher.new without the third argument decrypts; a second digest_ctx:final() gives another value; encrypt_new takes the engine, not the padding, as argument 4; `openssl.error()` is empty when the call has handed out the error.
- `pkey:parse().type` is "RSA", "EC"; numbers given as text to pkey.new are decimal, or hexadecimal after X, not bytes, and a key with p and q needs dmp1, dmq1, iqmp too; rsa:sign takes a value of any length; x509:serial() is hexadecimal text;
  asn1_time:tostring() is the raw text, toprint() the readable one; no subject_alt_name in x509:parse(); bn.div(1, 0) and bn.number('abc') are 0, no shifts.
- hex('0g', false) and hex('123', false) decode what they can, random(0) is an error, base64('') has no result. Gone: version_ge, features, mac, param, provider, cipher.fetch, digest.fetch (names of other versions).
### Stays different
- Better than there: integers for asn1.new_integer, x509:serial, pkey.new (lua-openssl itself always reads argument 3), cipher.decrypt(''), GCM with an IV of more than 16 bytes, bio:close() of a TLS connection, `openssl.base64` of a file. Mistakes that end
  the original's process are errors (closed objects, contexts without a key, …). Stop ends waits and searches for primes.
- OpenSSL 1.1.1w against 1.1.1q: only holes closed.
