# quirc

- Upstream: https://github.com/dlbeer/quirc, tag v1.2 (tarball sha256 73c12ea33d337ec38fb81218c7674f57dba7ec0570bddd5c7f7a977c0deb64c5)
- Licence: ISC (LICENSE)
- Changes: corrections of upstream made after v1.2 (commits 8df5642aa8, 081d754b9c, b1d371fc48, bdb3b3595c, 8e0a95eb30, up to 92ebeb5430 of 8 Dec 2026): the search for the alignment pattern ends at the size of the
  picture (CVE-2026-110596), numbers of pixels are size_t, the last alignment pattern of version 21. The other changes of upstream since v1.2 only concern builds with float. Test: tests/quirc.c. Only lib/ is kept; it is compiled as part of Lua/compat/image_cv_feat.c (through image_cv_qr.h, with its public names prefixed moc_), not as files of their own.

| file | sha256 (as stored here) |
| --- | --- |
| lib/decode.c | d4468c55ecd0d2f905a6813513708005e6d609ef0a3d32a17673313c7552a7c1 |
| lib/identify.c | 0abccdf4fc22a9c6e42dc21cedbf615fb39085b5be9f27d386d9712d03f5b7ee |
| lib/quirc.c | d89bc3ec2c6550a9797127af60417b245e9d9430e626658de8fe3813321dec0a |
| lib/quirc.h | 49660ea710add2d6f304a1323f53190f5a2bf34db4dd160d633db0c3f22bfba5 |
| lib/quirc_internal.h | 75bfd30b544fc94f63fbc36ac968db528b861586dac9dc6d0250886935082272 |
| lib/version_db.c | ee2655eb87c698b61c70111a7d69150abb4c607907d5cbc9602ca918ead03df8 |
