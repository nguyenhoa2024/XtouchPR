# Tesseract

- Upstream: https://github.com/tesseract-ocr/tesseract (tag 3.02.02), archive https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/tesseract-ocr/tesseract-ocr-3.02.02.tar.gz
- SHA-256 of the archive: 26cd39cb3f2a6f6f1bf4050d1cc0aae35edee49eb49a92df3cb7f9487caa013d
- Licence: Apache-2.0 (LICENSE = COPYING of the archive, AUTHORS)
- Why this old version: scripts of the original met it (its handbook says "tesseract 3.02", the module `image.tess_ocr` has `_TESSERACT_VERSION = "3.02.02"`), and it gives the recorded answers of the original to the
  last digit (docs/REPL-COMPAT-OCR.md). Tesseract 4 and 5 read other letters and other confidences, and language files made for scripts of the original are 3.x files.

## What is here
Folders api, ccmain, ccstruct, ccutil, classify, cutil, dict, image, textord, wordrec of the archive and three headers of viewer. Left out: the "cube" engine (cube, neural_networks and its files in ccmain), training, java,
the window server (viewer/*.cpp: sockets, fork), the command line and C interfaces, image/svshowim.cpp, and the files that nothing here calls: `diff -rq` against the archive lists them.

`port/` is written for XtouchPR: `port.h` is read before every file (Xcode: GCC_PREFIX_HEADER, elsewhere `-include`), `port.cpp` turns fatal errors into C++ exceptions, `assert.h` does the same for assert(), `noio.c` stands
in for the file formats of Leptonica, `bridge.cpp` is what the engine calls (iOS/TessBridge.h). `strip.py` makes the language file.

## Changes: xtouchpr.patch, 35 files, each with a notice in its first line
- exit(), abort() and the wanted crash of a fatal error: tess_fatal() / tess_refuse(), so that a damaged language file is an error of the script and not the end of the application;
- cube behind `#ifndef NO_CUBE_BUILD`;
- tess_stopped() in the loops over words, chops and paths, for Stop;
- language files: a second folder (the one inside the application), files with more entries (version 4), unknown settings are passed over, sizes, links, letters, shapes and class numbers are checked while reading (also what upstream added in 2026: unicharset, normproto, inttemp, adapted templates);
- two mistakes that a compiler of today refuses, messages longer than their buffer.

Check: `for f in $(grep '^--- a/' xtouchpr.patch | cut -c7-); do …; done` or `patch -R -p1 < xtouchpr.patch` in a copy of this folder, then `diff -r` against the archive.

## Language data: Resources/tessdata/eng.traineddata
- From https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/tesseract-ocr/tesseract-ocr-3.01.eng.tar.gz (Apache-2.0), SHA-256 89dceb9910dcfc21296645b289834269f9dd5ebeb819fe6b8d2f7fcbafd8c8b1
- `python3 -I strip.py tessdata/eng.traineddata eng.traineddata`: without the two parts of the cube engine 2,048,496 bytes instead of 3,112,137; SHA-256 cea2474420543a74ab5770a446ccb7906fde75ef622e50d14bf7c85e1d37f063
- The data of 3.02 (22 MB) and of 4.1 (23 MB) give other confidences than the original.
