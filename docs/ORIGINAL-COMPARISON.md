# Comparison with the original, 23 December 2026

The same scripts ran in the original (1.3.8) and in XtouchPR on one iPhone 6s (iOS 15.8.8); about 10,000 results in 80 scripts. The original was observed only through its script interface.
The recorded answers are kept as tests: `tests/compat/observed_1223.lua`, `observed_cbase.lua`, `observed_cy.lua`, `system_cy.lua`, `observed_cs.lua`, `std_more.lua`.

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
- deep_copy shares metatables (the original copies them); unpack, coroutine.close, warn, crypto exist here only
- the original runs the script inside a coroutine (coroutine.isyieldable() is true in the main chunk)
- openssl: no DES, no engine-specific calls; RSA keys under 1024 bits; objects are tables. lcurl.multi runs transfers one after the other; share/url missing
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
- Chunks compiled by Lua 5.3 (luac, string.dump of the original): refused, "version mismatch". A converter of 5.3 bytecode would be needed (some 300 lines).
- The jailbreak (RootHide) hides TrollStore, Filza, Sileo, RootHide and VietSpoof from XtouchPR, in LaunchServices and in the file system: app.bundles() lacks them, bundle_path is nil.
- Uncaught error in a script or task: the original stays "running" with the error until it is recycled; ours ends with the error.
- deviceIsLock() is 1 in the original while the phone is unlocked (ours 0); used_memory is about 0 in the original for running applications (ours real MB); alert timeouts below 1 s never end in the original; bids_for_pid is {} there: ours gives the useful answer.
- coroutine.yield() costs 300-1000 ms in the original, 10 ms here. device.volume(category) of the original is not offered (ours ignores the argument).
- 5.4 extras stay: `<const>`, `<close>`, coroutine.close, `%p`, utf8.char above 0x10FFFF. for loops up to math.maxinteger end here (endless there). Error lines of calls written over several lines name the line of the call (original: first line of the expression).


# Pictures, screen, input

## The four open points
1. **Apple OCR.** Not the picture, the request: the original switches language correction off. Its boxes run from the top left corner to the bottom right corner of the (turned) text, cut to whole numbers. Confidences are the
   real ones times 100 in single precision (0.11 always said 100 for engine apple). Options found: `level = "fast"`, `correction = true`; third argument `true` = automatic binarization; a Vision language without an
   engine ("en-US") counts as Apple (tabs between pieces). A region outside the screen gives "" and {text=""}.
2. **find_image.** The original does not use correlation but 100 * (1 - 2 * D / sqrt(Et * Ei)) over red, green, blue AND alpha (squared difference, never below -100); with a mask 100 * C / sqrt(Et * Ei), any mask pixel
   other than 0 counts. That explains all the flat-colour cases and also moves the score of ordinary templates (85.2 against 65.3). find_all: best first, places overlapping more than 10 % (IoU) merge. A match may
   reach one pixel over the right and lower side of the region. cv_find_image has the same score, always answers the best place.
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
- ocr_text with "eng", {} or engine tesseract: the original runs Tesseract (garbage on Vietnamese), ours Vision. `downscale` of find_image: ours gives the exact pixel, the original the reduced one.
- Order among equal scores: the original depends on float noise, ours takes the first from the top. draw_image(img, x, y) with numbers works in ours, is ignored there. threshold > 100 keeps XtouchPR's older meaning.
- Off by one or two levels: Lab, lanczos4, image:resize (Core Graphics), circles; fit_ellipse of a degenerate set; Tesseract's per-letter boxes.
- Wrong types raise an error in the original's coreml/onnxruntime, ours returns nil, reason.
- The original dies on screen.capture2 (capture3 not tried on its own), cv.reduce(m, 0, "sum") and min_max_loc of a colour matrix; ours answers.

## Speed (PC, 750 x 1334, against 0.11's search)
Templates found at 95: mostly 20-45 ms (was 37-270), a nearly white noisy one 180 (was 160). Absent text: about equal (85-230). find_all in photographs or on an even colour: up to 1.6 times slower, a one-colour template with find_all 23 -> 90 ms.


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

