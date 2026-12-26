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
- Why: `cv.features2d.orb` and `cv.features2d.flann_matcher` of the original answer with OpenCV 3.4.20 (docs/ORIGINAL-20261225.md).
- `Lua/compat/image_cv_sift.h` is a port to C, written for this project, of SIFT as it is in the main features2d module of this tag: `modules/features2d/src/sift.dispatch.cpp`, `sift.simd.hpp`,
  `keypoint.cpp` (removeDuplicatedSorted, retainBest), with `modules/imgproc/src/resize.cpp` (INTER_LINEAR of single precision pictures to twice the size, INTER_NEAREST), `smooth.dispatch.cpp`
  (GaussianBlur, getGaussianKernel), `filter.simd.hpp` (the single precision row and column filters), `modules/core/src/softfloat.cpp` (exp of softdouble), `mathfuncs_core.simd.hpp` (exp32f,
  fastAtan32f, magnitude32f) and `include/opencv2/core/operations.hpp` (the 3 x 3 solver of Matx). The SIFT patent (US 6,711,293) expired in March 2020.
- `Lua/compat/image_cv_sift_tab.h` is a copy of data, generated from the upstream files: `expTab` of `modules/core/src/softfloat.cpp` and `expTab` of `modules/core/src/mathfuncs.cpp`
  (times EXPPOLY_32F_A0, as single precision).
- `cv.features2d.sift`: compared on 2026-12-26 with the original on a phone (keypoints digit by digit, descriptors by hash) and with this tag built on the PC (docs/ORIGINAL-20261225.md).
- `Lua/compat/image_cv_akaze.h` is a port to C, written for this project, of AKAZE: `modules/features2d/src/akaze.cpp`, `kaze/AKAZEFeatures.cpp`, `kaze/fed.cpp`, `kaze/nldiffusion_functions.cpp`,
  `kaze/utils.h` (authors Pablo F. Alcantarilla, Jesus Nuevo; BSD-3-Clause as part of OpenCV), with the single precision paths it uses of `modules/imgproc/src/filter.simd.hpp` (sepFilter2D: row and
  column filters), `smooth.dispatch.cpp` (GaussianBlur), `deriv.cpp` (Scharr), `resize.cpp` (INTER_AREA), `modules/core/src/mathfuncs_core.simd.hpp` (exp, the array form of fastAtan2),
  `convert_scale.simd.hpp`, `lapack.cpp` (solve, 2 x 2), `rand.cpp` (RNG) and the error texts of `system.cpp`. No upstream file is stored or compiled.
- `Lua/compat/image_cv_akaze_tab.h` is a copy of data: the table `expTab` of `modules/core/src/mathfuncs.cpp` as single precision numbers, generated from the upstream file. The Gaussian kernels
  (9 taps, sigma 1.6; 5 taps, sigma 1) and the table `gauss25` in `image_cv_akaze.h` are the library's numbers.
- Why: `cv.features2d.akaze` of the original answers with OpenCV 3.4.20; its output on the phone was compared digit for digit (docs/ORIGINAL-20261225.md).
