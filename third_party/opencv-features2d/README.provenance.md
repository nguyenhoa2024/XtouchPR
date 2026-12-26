# OpenCV 3.4.20, parts of features2d and imgproc ported to C

- Upstream: https://github.com/opencv/opencv, tag 3.4.20 (tarball sha256 b9eda448a08ba7b10bfd5bd45697056569ebdf7a02070947e1c1f3e8e69280cd)
- Licence: BSD-3-Clause (LICENSE, the file of that tag)
- No upstream file is stored or compiled here. `Lua/compat/image_cv_feat2.c` and `Lua/compat/image_cv_orb.h` are ports to C, written for this project, of the algorithms in
  `modules/features2d/src/orb.cpp`, `fast.cpp`, `fast_score.cpp`, `keypoint.cpp`, `modules/imgproc/src/resize.cpp` (INTER_LINEAR_EXACT), `filter.simd.hpp` / `smooth.dispatch.cpp`
  (Gaussian blur of bytes through the single precision filter), `modules/core/src/mathfuncs_core.simd.hpp` (fastAtan2) and `modules/flann` (the L2 distance). They follow the order of the
  operations of that code so that the results are the same numbers.
- `Lua/compat/image_cv_orb_tab.h` is a copy of data: the table `bit_pattern_31_` of `modules/features2d/src/orb.cpp` (256 point pairs), generated from the upstream file.
- `Lua/compat/image_cv_brisk.h` is a port to C, written for this project, of `modules/features2d/src/brisk.cpp` (pyramid, scale space, refinement, sampling pattern, descriptor), of the table
  walk of `agast.cpp` / `agast_score.cpp` (the code path for processors that are not x86) and of `modules/imgproc/src/resize.cpp` (INTER_AREA, shrinking). No upstream file is stored.
- `Lua/compat/image_cv_brisk_tab.h` is a copy of data: the decision tables `table_9_16_struct` of `modules/features2d/src/agast.cpp` and `table_9_16_corner_struct`,
  `table_5_8_corner_struct` of `modules/features2d/src/agast_score.cpp` (688 + 686 + 110 words), generated from the upstream files.
- The partial sort in `image_cv_feat2.c` (`nth_element`, `sort3`) follows libc++ (`__algorithm/nth_element.h`, LLVM project, Apache-2.0 WITH LLVM-exception), because the order it leaves decides
  the order of the keypoints.
- Why: `cv.features2d.orb`, `cv.features2d.brisk` and `cv.features2d.flann_matcher` of the original answer with OpenCV 3.4.20 (docs/ORIGINAL-20261225.md).
