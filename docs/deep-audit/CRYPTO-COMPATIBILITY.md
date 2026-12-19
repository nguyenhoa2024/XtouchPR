# Crypto compatibility · device-tested=0

The OpenSSL column describes API families. Exact original binding signatures remain EV? without the reference tree.

|OpenSSL family|Moc implementation and losses|
|---|---|
|EVP digest|AutoBridge.c PRELUDE dispatches md5, sha1 and sha256 to utils, hex or raw. No EVP provider selection or streaming context.|
|HMAC|CryptoKit offers typed HMAC. Lua HMAC belongs to the parallel C patch, EV? pending integration.|
|EVP cipher|I&U AES-GCM via HostExtras.h and CryptoHost.swift. CBC, raw ECB, custom ciphers, AAD and streaming controls M.|
|Key generation|I&U crypto.keygen([bits]) returns raw symmetric bytes, default 256, accepts 128/192/256. RSA, generic PKEY, PEM and certificate operations M.|
|RAND|CryptoKit supplies key and automatic nonce generation. Standalone crypto.random pending parallel C integration EV?.|
|Encoding|Lua strings preserve binary data. utils.hex_encode/decode and base64 are separate engine helpers. No OpenSSL BIO pipeline.|

Use crypto.encrypt("aes-gcm",key,data[,iv]) and crypto.decrypt with the same argument order.
Without iv the envelope contains 12 nonce bytes, ciphertext and 16 tag bytes.
With explicit 12-byte iv only ciphertext and tag travel together. Use a unique nonce per key.
Invalid arguments and authentication failure raise Lua errors. Linux has no encryption fallback.
XtouchPRTests.testGCMEnvelope checks the AES-128 empty vector, rejected tag and binary round trips. Native run pending.
