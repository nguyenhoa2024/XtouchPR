# Image and OpenCV replacement audit

I&U for native behavior, device-tested=0. Static scan of bundled *.lua in the local Moc
reference tree for direct cv.NAME( and image.NAME( calls, allowing whitespace before
the parenthesis, compared with AutoBridge.c registrations and PRELUDE.
**20/20 unique cv names (100%)** resolve through 19 C entries and put_text.
The 20th C entry is bitwise_xor, giving 21 exports. Dynamic calls, comments and aliases
require separate review. Name coverage does not establish executable script parity.

| Reference name(s) | Moc contract or adaptation |
|---|---|
| image.new, image.load_data, image.is | Construct Img, decode bytes via host, check type. All 3 direct names present. |
| cv.from_image, cv.to_image | Copy Img, identity respectively. No general Mat type. |
| cv.cvt_color, cv.threshold, cv.in_range | Selected mode conversion, image plus used threshold, RGBA mask respectively |
| cv.bitwise_or, cv.bitwise_and, cv.bitwise_not, cv.absdiff | Image operations on channels. Check alpha and mask behavior per fixture. |
| cv.get_structuring_element, cv.morphology_ex | Shape/size descriptor and operation with size, shape and iterations. No arbitrary kernel matrix. |
| cv.canny, cv.find_contours | Edge image and contour list respectively |
| cv.contour_area, cv.bounding_rect | Polygon area and 1-based x,y,w,h table |
| cv.set_to, cv.rectangle | Masked color assignment and corner-based drawing |
| cv.put_text | PRELUDE uses image.new_text_image and merge. Font metrics and baseline equivalence EV? |
| cv.match_template, cv.min_max_loc | Best x,y,score directly versus four brightness extrema results on an Img |

**Concrete break.** Bundled Lua assigns match_template to response, passes it to
min_max_loc and reads stats.max_loc.x, stats.max_loc.y and stats.max_val.
Moc's first return is a number. The second call expects Img and cannot consume it.
For the original high-level cv_find_image_old use case, the substitute is the
matching and extrema functionality. For ccoeff_normed use
`local x,y,score = cv.match_template(source,target,"ccoeff_normed")` directly
(1-based). There is no response map to pass on. Check coordinate conversion before reuse.

The reference cv.so provides a broad OpenCV binding. Moc exposes a selected OpenCV-backed
surface only. Calls outside it such as blur, resize, warp and Hough transforms fail
with missing functions (M). Exact original export count EV?. Other Moc image entries
are load_file, compare, merge and new_text_image. Full image method parity EV?.
Measure native throughput separately from host tests per [plan](BENCHMARK-PLAN.md).
