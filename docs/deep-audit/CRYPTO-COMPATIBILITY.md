# Crypto compatibility · device-tested=0

The OpenSSL column describes API families. Exact original binding signatures remain EV? without the reference tree.

|OpenSSL family|Moc implementation and losses|
|---|---|
|EVP digest|AutoBridge.c PRELUDE dispatches md5, sha1 and sha256 to utils, hex or raw. No EVP provider selection or streaming context.|
|HMAC|CryptoKit offers typed HMAC. Lua HMAC belongs to the parallel C patch, EV? pending integration.|
|EVP cipher|I&U AES-GCM via HostExtras.h and CryptoHost.swift. CBC host I&U pending Lua registration. Raw ECB, custom ciphers, AAD and streaming controls M.|
|Key generation|I&U crypto.keygen([bits]) returns raw symmetric bytes, default 256, accepts 128/192/256. RSA, generic PKEY, PEM and certificate operations M.|
|RAND|CryptoKit supplies key and automatic nonce generation. Standalone crypto.random pending parallel C integration EV?.|
|Encoding|Lua strings preserve binary data. utils.hex_encode/decode and base64 are separate engine helpers. No OpenSSL BIO pipeline.|

Use crypto.encrypt("aes-gcm",key,data[,iv]) and crypto.decrypt with the same argument order.
Without iv the envelope contains 12 nonce bytes, ciphertext and 16 tag bytes.
With explicit 12-byte iv only ciphertext and tag travel together. Use a unique nonce per key.
Invalid arguments and authentication failure raise Lua errors. Linux has no encryption fallback.
XtouchPRTests.testGCMEnvelope checks the AES-128 empty vector, rejected tag and binary round trips. Native run pending.

## Pending C registration · iOS I&U

```c
extern int moc_host_cbc(int,const void*,size_t,const void*,size_t,const void*,size_t,void*,size_t,size_t*);
extern int moc_host_p256(int,const void*,size_t,const void*,size_t,const void*,size_t,void*,size_t);
```

Arguments in order are op, key, keyBytes, message, messageBytes, extra,
extraBytes, output, capacity and (CBC only) written size_t pointer. Caller
owns distinct, valid buffers. Null message only for empty input. Status 0
means success, 1 means generic error (Linux macros also 1, wrapper must call
luaL_error). Never expose padding details. Check lengths before allocation.

* CBC op 1 uses a fresh random 16-byte IV as extra, raw AES key 16/24/32,
  PKCS7, output IV || ciphertext, capacity 16*(floor(n/16)+2). Op 2 takes
  that envelope, NULL/0 extra, capacity n-16. Use written bytes only, zero
  on failure. Plaintext limit 64 MiB on input. CBC has no authentication.
  Authenticate before decryption or prefer existing GCM.
* P256 op 1 signs message bytes with SHA256 and 32-byte private scalar,
  NULL/0 extra, returns 64 raw bytes r||s. Op 2 takes uncompressed 65-byte
  X9.63 public key and raw signature as extra, writes one byte 1 valid or
  0 mismatch. Malformed input may return status 1. Message limit 64 MiB.
* On Mac use NativeTests (CryptoHostTests) via the runbook in a development build to compare CBC
  roundtrips at 0, 15, 16, 17 bytes for each key length, reject short buffers
  and IVs, then sign/verify using a disposable CryptoKit keypair and verify a
  changed message returns false. Existing GCM XCTest does not exercise these.
  CryptoKit does not supply raw RSA, OpenSSL EVP/ENGINE, arbitrary curves,
  or AES-CBC. No general OpenSSL compatibility or Lua parity claimed.
