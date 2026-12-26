# SURF of opencv_contrib 3.4.20, ported to C

- Upstream: https://github.com/opencv/opencv_contrib, tag 3.4.20 (tarball sha256 b0bb3fa7ae4ac00926b83d4d95c6500c2f7af542f8ec78d0f01b2961a690d5dc), file `modules/xfeatures2d/src/surf.cpp`
  (sha256 d7ef5dc545fffa4a7d9a30d831791dfd49369f606d8959728d39020f686aca68). Written by Liu Liu, changed by Ian Mahon and the OpenCV authors.
- Licence of the code: BSD-3-Clause: `LICENSE` (the file of that tag) and `LICENSE.surf` (Liu Liu's own notice at the head of `surf.cpp`). Both are shown in the app (`iOS/LibraryCredits.swift`).
- No upstream file is stored or compiled here. `Lua/compat/image_cv_surf.h` is a port to C, written for this project, of the CPU path of `surf.cpp` (not of its OpenCL path). From the main
  repository (tag 3.4.20, see `third_party/opencv-features2d`) it follows `integral`, `getGaussianKernel` (also for an even number of weights, which only SURF asks for) and `resize` INTER_AREA of
  bytes, shrinking and enlarging. The sigma of the descriptor window is 3.3 as a single precision number, as upstream has it.
- Why: `cv.xfeatures2d.surf` of the original answers with this code; compared on 2026-12-26 with the original on a phone and with this tag built on the PC (docs/ORIGINAL-20261225.md).

## Patent note (for the owner)

- The method is described in US patent 8,165,401 B2, "Robust interest point detector and descriptor" (KU Leuven, ETH Zurich, Toyota Motor Europe; filed 2007-04-30, granted 2012-04-24). Upstream
  keeps SURF in its "nonfree" part (switch `OPENCV_ENABLE_NONFREE`, off by default) because of it. The BSD licence gives rights to the code; it does not give rights to the patent.
- Google Patents, read on 2026-12-26, lists the US patent as active with an adjusted expiration of 2029-04-13, and the European patent EP 1850270 B1 as expired. Google says itself that its dates are
  no legal conclusion; whether a licence is needed where the app is offered is a question for a lawyer, not answered here.
- The owner decided on 2026-12-26 to include SURF and to deal with the patent question later.
- To take SURF out again: delete `Lua/compat/image_cv_surf.h`, its `#include` and the entry `{"surf",f_surf}` in `Lua/compat/image_cv_feat2.c`, the SURF part at the end of
  `Lua/compat/image_cv_feat2.lua` and `tests/compat/observed_cv_surf.lua`, then run `bash tests/compat_embed.sh`; `cv.xfeatures2d` is then nil, as it was up to 0.44 (`tests/compat/observed_cv_feat.lua`
  checks which groups exist). The credits: `sbom/app-sbom.cdx.json`, `iOS/LibraryCredits.swift`, `iOS/WebControlPage.swift`. Nothing else uses SURF.
