# ncnn

- Upstream: https://github.com/Tencent/ncnn, tag `20260526` (the release the original contains: `ncnn.version()` = `1.0.20260526`), tarball
  https://github.com/Tencent/ncnn/archive/refs/tags/20260526.tar.gz, sha256 `da1ade826bc22858a9fb87ae052789bbd614d042b3ec2c22e6544ca83db6bc04`
- Licence: BSD 3-Clause (`LICENSE.txt`, unchanged; of its third-party parts only `neon_mathfun.h`, zlib licence, is in this folder)
- Used by: `require('ncnn')`, `yolo_ncnn`, `paddleocr_ncnn` through `moc/NcnnBridge.cpp` (ours, not part of ncnn; C interface in `iOS/NcnnBridge.h`). Static library target `MocNcnn` in `project.yml`;
  on a PC `tests/ncnn/run.sh` compiles the same files.

## What is here

`src/` holds the files of `src/` of the release that a processor-only build for arm64 reads: 418 of them, unchanged but for `paramdict.cpp` (`xtouchpr.patch`: parameter numbers below 0, commit
5a0288f255da of upstream, and lengths that are negative or do not fit in memory, as in release 20261020). Left out: everything else of the release (tools, examples, python, Vulkan/glslang,
tests, the folders for other processors) and the sources that are empty with the options below (`c_api`, `command`, `gpu`, `mat_pixel*`, `pipeline*`, `simple*`).

`port/` holds what cmake generates for these options, so that no cmake is needed to build:

```
-DNCNN_VULKAN=OFF -DNCNN_OPENMP=OFF -DNCNN_SIMPLEOMP=OFF -DNCNN_C_API=OFF -DNCNN_PLATFORM_API=OFF -DNCNN_PIXEL=OFF -DNCNN_PIXEL_ROTATE=OFF -DNCNN_PIXEL_AFFINE=OFF -DNCNN_PIXEL_DRAWING=OFF
-DNCNN_BF16=OFF -DNCNN_RUNTIME_CPU=OFF -DNCNN_SIMPLEOCV=OFF -DNCNN_SHARED_LIB=OFF -DNCNN_DISABLE_RTTI=ON -DNCNN_DISABLE_EXCEPTION=ON
-DNCNN_ARM82=OFF -DNCNN_ARM82DOT=OFF -DNCNN_ARM82FP16FML=OFF -DNCNN_ARM84BF16=OFF -DNCNN_ARM84I8MM=OFF -DNCNN_ARM86SVE*=OFF        (target arm64, Apple)
```

All layers of ncnn's default set are registered (115 names). One thread: no OpenMP on iOS. Plain ARMv8.0 NEON, so that the library runs on every iPhone iOS 15 supports: the half-precision
(ARMv8.2) kernels are not compiled, sums are done in float32.

Changes to the generated headers, made by `vendor.py` (which also copies the files; run it to move to another release, and apply `xtouchpr.patch` again if that is older than 20261020):

- `platform.h`: `NCNN_VERSION_STRING` is `1.0.20260526` (cmake writes the day of the build when the source is not a git checkout); `NCNN_VFPV4` is 1 only for arm64.
- `layer_declaration.h`, `layer_registry.h`: the arm64 layers are inside `#if defined(__aarch64__)`; any other processor gets the plain layers (the PC tests), so `src/layer/arm` is compiled for arm64 only.

Compiler flags as upstream: `-ffast-math -fno-rtti -fno-exceptions -fvisibility=hidden`, include folders `port`, `src`, `src/layer`, `src/layer/arm`.
Size: about 1.7 MB of code in the application (arm64, `-O2`, measured with clang 20 for `aarch64-macos`; 1.3 MB with `-Os`).
