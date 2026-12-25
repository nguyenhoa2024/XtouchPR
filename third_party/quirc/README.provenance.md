# quirc

- Upstream: https://github.com/dlbeer/quirc, tag v1.2 (tarball sha256 73c12ea33d337ec38fb81218c7674f57dba7ec0570bddd5c7f7a977c0deb64c5)
- Licence: ISC (LICENSE)
- Changes: none. Only lib/ is kept; it is compiled as part of Lua/compat/image_cv_feat.c (through image_cv_qr.h, with its public names prefixed moc_), not as files of their own.

| file | sha256 (as stored here) |
| --- | --- |
| lib/decode.c | d4468c55ecd0d2f905a6813513708005e6d609ef0a3d32a17673313c7552a7c1 |
| lib/identify.c | c36e93edfbc92a795f3edc9ec42d9e89e4d00aa376a88d48cc2e8118542a5372 |
| lib/quirc.c | 7206a3eccd18d3cac5357588918a9a599bfee257e1b18af6fb0672022f2c09d7 | (one line changed here: no memcpy from NULL at the first resize) 
| lib/quirc.h | 49660ea710add2d6f304a1323f53190f5a2bf34db4dd160d633db0c3f22bfba5 |
| lib/quirc_internal.h | e383ed1a0ca70c07b0530d76bfeb6bd5525efda182589f48c978921a9e54676b |
| lib/version_db.c | 6764aa2f245085080e1e5cefd9dcd59b9727718a0d4606956e0502a57f5dff30 |
