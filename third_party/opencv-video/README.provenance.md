# OpenCV 3.4.20, module video (ported, not compiled from here)

- Upstream: https://github.com/opencv/opencv, tag 3.4.20 (tarball https://github.com/opencv/opencv/archive/refs/tags/3.4.20.tar.gz, sha256 b9eda448a08ba7b10bfd5bd45697056569ebdf7a02070947e1c1f3e8e69280cd)
- Licence: BSD 3-clause (LICENSE, the file of that tag)
- What is used: no file of OpenCV is stored or compiled. `Lua/compat/image_cv_video.c` is a port to C of the algorithms of the files below (the CPU paths only), written to give the numbers the original
  XXTouch 1.3.8-20261225 gives, which links this version: calcOpticalFlowPyrLK with buildOpticalFlowPyramid, findTransformECC, calcOpticalFlowFarneback, BackgroundSubtractorMOG2,
  BackgroundSubtractorKNN, and the pieces of imgproc and core they call (pyrDown, getGaussianKernel and the separable filter, resize INTER_LINEAR, warpAffine / warpPerspective with the fixed point map,
  invert, Mat::dot, randu for bytes).
- Check: `tests/cvvideo/run.sh` builds a small program against a real OpenCV 3.4.20 (`MOC_OPENCV3_PREFIX`) and compares it with the port on the same frames.

| file of the tag the port follows | sha256 |
| --- | --- |
| modules/video/src/lkpyramid.cpp | dd3ef872a055de24e3821c1019be7decde466375ecf84b226b3a47e78f326780 |
| modules/video/src/ecc.cpp | a0f36ae6677368e6632c18f58c222130b726822b4287e40762dc1d4a328ab0f2 |
| modules/video/src/optflowgf.cpp | 4bb54d922b51ec4bf767bf46b1e12c663d24e16887efff69c0a9df15bbac0275 |
| modules/video/src/bgfg_gaussmix2.cpp | dda6843744ceddf313054fdb6fd90e5a1fd7f116ef28370fba18ea0e45d98c2d |
| modules/video/src/bgfg_KNN.cpp | 5082638f42a0d4373735d488fa08bd77a918a25798e581761a18b7572813f630 |
| modules/imgproc/src/pyramids.cpp | 28d186a5632e99794ebe5393c7b5f798e2e2d8dcfa9c9ad472b4de97d81e6f8e |
| modules/imgproc/src/smooth.dispatch.cpp | 1c3949ef083b7ddd4b7144b2066768210ef308fedc1af9824d82351e228d3c40 |
| modules/imgproc/src/resize.cpp | 35011face43155641c5107093ee7e740f9d7b444a2a2aa96e88242b4d989bfac |
| modules/imgproc/src/imgwarp.cpp | ff0263a742fb54b0aff9c9aba124129b3db46c8a41dc979efe784c417fffe4e6 |
| modules/core/src/lapack.cpp | 333ce45658cb4267c74e8edbf8e65c898a080e42212f5b01691830c9e7df2a63 |
| modules/core/src/matrix_decomp.cpp | 887deb3905e1f4fbcab426be4346b4ada863051579f19e3011721704dd2ac596 |
| modules/core/src/matmul.simd.hpp | 12d9c00e1bcb817d15cfe650122d917cf875cd7e7f5155f38bf972c0996f4765 |
| modules/core/src/rand.cpp | 3eff1c438062a20929ba821a31f190d84d1182ad465629bc781ab01bc0e326d9 |
