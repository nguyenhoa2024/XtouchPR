# PaddleOCR: character dictionary

- `ppocrv5_dict.txt`: https://github.com/PaddlePaddle/PaddleOCR, branch `main`, `ppocr/utils/dict/ppocrv5_dict.txt`, fetched 2026-12-26, unmodified. SHA-256 `d1979e9f794c464c0d2e0b70a7fe14dd978e9dc644c0e71f14158cdf8342af1b`.
- Licence: Apache-2.0 (`LICENSE`).
- Used by `paddleocr_ncnn` (`Lua/compat/image_yolo_backends.lua`) when no `dict_path` is given, and returned as a list by `require('paddleocr_ncnn_dict')`. Embedded by `tests/compat_embed.sh` as `Lua/compat/image_ppdict_embed.c`.
