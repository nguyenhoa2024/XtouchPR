# ddddocr

- Upstream: https://github.com/sml2h3/ddddocr, version 1.5.6 (PyPI package ddddocr-1.5.6)
- Licence: MIT (LICENSE)
- Used: the two lists of characters that its text models answer with (`ddddocr/__init__.py`), as data in Lua/compat/ddddocr_chars.lua, and its description of how a picture is prepared and an answer read,
  written anew in Lua/compat/image_models.lua. The models themselves (common_old.onnx, common.onnx, common_det.onnx) are not part of this repository or of the application; the user supplies them.
