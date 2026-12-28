# OpenCV 3.4.20 (parts)

- Upstream: https://github.com/opencv/opencv tag 3.4.20 (tarball sha256 b9eda448a08ba7b10bfd5bd45697056569ebdf7a02070947e1c1f3e8e69280cd) and
  https://github.com/opencv/opencv_contrib tag 3.4.20 (tarball sha256 b0bb3fa7ae4ac00926b83d4d95c6500c2f7af542f8ec78d0f01b2961a690d5dc)
- Licence: 3-clause BSD (LICENSE: opencv; LICENSE.contrib: opencv_contrib)
- What is here: no upstream file as it is. `aruco_dictionaries.h` holds the predefined marker dictionaries of the aruco module (opencv_contrib
  `modules/aruco/src/predefined_dictionaries.hpp`, `predefined_dictionaries_apriltag.hpp`): the first of the four rotations of every marker of DICT_4X4_1000, 5X5_1000, 6X6_1000,
  7X7_1000, ARUCO_ORIGINAL, APRILTAG_16h5 and APRILTAG_36h11. It is written by `tests/cvobj/gendict.py <opencv_contrib>/modules/aruco/src`, which also checks that the other three
  rotations follow from the first. `hog_people_detector.h` holds the 3781 coefficients of `HOGDescriptor::getDefaultPeopleDetector()` (opencv
  `modules/objdetect/src/hog.cpp`), token for token; it is written by `tests/cvobj/genhog.py <opencv>`.
- Code written after upstream sources (C, in `Lua/compat/image_cv_obj.c` and `Lua/compat/image_cv_obj.lua`, compiled with the app; nothing is added to `project.yml`):
  `modules/imgproc/src/lsd.cpp` (line segments), `grabcut.cpp` and `gcgraph.hpp` (grab_cut), `modules/core/src/kmeans.cpp` (the k-means++ start of grab_cut),
  `modules/objdetect/src/cascadedetect.cpp` and `cascadedetect.hpp` (cascades, groupRectangles, partition), `haar.cpp` (cascades in the old haartraining layout),
  `hog.cpp` with `modules/core/src/mathfuncs_core.simd.hpp` (hog_descriptor: gradients, block histograms, detection, in the arithmetic order of the arm64 build), opencv_contrib `modules/aruco/src/aruco.cpp` and `dictionary.cpp`
  (candidate squares and their identification), and the small pieces these use (fastAtan2, the fixed-point Gaussian blur and INTER_LINEAR_EXACT resize of bytes, Otsu's threshold,
  getPerspectiveTransform, nearest-neighbour warpPerspective).
  In `Lua/compat/image_cv_remap.h` (part of image_cv.c): `modules/imgproc/src/imgwarp.cpp` (warpAffine, warpPerspective, remap with their tables of weights),
  `resize.cpp` and `fixedpoint.inl.hpp` (linear, cubic, Lanczos, area and INTER_LINEAR_EXACT of every kind of number that the library takes, in the arithmetic order of the arm64 build).
  In `Lua/compat/image_cv_fit.h` (part of image_cv.c): `modules/imgproc/src/shapedescr.cpp` (fitEllipse, fitEllipseAMS, fitEllipseDirect), `phasecorr.cpp` (phaseCorrelate) and
  `modules/core/src/lda.cpp` (the eigenvalue solver of general matrices, itself after JAMA, public domain).
- Checked with: `tests/cvobj/run.sh` (needs a build of OpenCV 3.4.20 with the aruco module, `MOC_OPENCV3_PREFIX`; hog_descriptor is compared with the arm64 build, `MOC_OPENCV3_ARM_PREFIX`),
  `tests/cvfeat/run.sh` (group img: morphology, resize, warps, remap; arm64 build).

| file | sha256 (as stored here) |
| --- | --- |
| aruco_dictionaries.h | fc80e38e5e30332f722dec9696ffea7ad55346dd763abd525ed07f67da138e32 |
| hog_people_detector.h | 8b2194b51003972889e3c9a9dc153dc29f7c08354a649a9cd3fa04bc2c2d3727 |
| LICENSE | 3f221dbe2ca9228d6470990ed28e55957e8506335df4620539c4db0dd27a6b4c |
| LICENSE.contrib | 752614c515f18ae84b09824e90a00d14bd03de26854b4683a64de325c76372d9 |
