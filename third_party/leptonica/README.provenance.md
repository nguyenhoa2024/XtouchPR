# Leptonica

- Upstream: http://www.leptonica.org, archive http://www.leptonica.org/source/leptonica-1.85.0.tar.gz
- SHA-256 of the archive: 3745ae3bf271a6801a2292eead83ac926e3a9bc1bf622e9cd4dd0f3786e17205
- Licence: BSD-2-Clause (LICENSE = leptonica-license.txt)
- Used by third_party/tesseract only.

The archive has 182 files with 7 MB; Tesseract 3.02 reaches about 370 functions in 44 of them. `trim.py <src folder of the archive>` writes these 44 files: a function is copied word for word or left out, everything else of a file
stays. `functions.txt` lists the functions. It was found by linking Tesseract with the whole library without optimization and `--gc-sections`, then adding what a link without that option still missed. Headers are unchanged;
`endianness.h` is what the configure script writes on a little endian machine. No file formats, no messages: the settings are in third_party/tesseract/port/port.h.
