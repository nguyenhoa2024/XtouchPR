# Lua-cURLv3

- Upstream: https://github.com/Lua-cURL/Lua-cURLv3, tag v0.3.13 (833e87c830bed05fe3910a33f573c202a48ba6d4), archive SHA-256 aba40511a7cac4422c0238d1db42b2124ea5a727b0745f7f434f3dc119cbb2db
- Licence: MIT (LICENSE)
- Version: the one the original has (`require 'cURL'._VERSION` is "0.3.13", same methods and constants).
- src/ is compiled into the static library MocCurl (project.yml), lua/ is embedded in Lua/compat/net_modules_embed.c (tests/compat_embed.sh). Registered in Lua/extlibs/extlibs.c: lcurl, lcurl.safe, curl, curl.safe; loaded by
  `require` only, like cURL, cURL.safe, cURL.utils, cURL.impl.cURL.

## Changes: xtouchpr.patch
src/lcmoc.h and .c are new. The upstream binding trusts its script; here a mistake of a script must not end the application.
- Stop ends the script after perform(), multi:perform(), multi:wait(), multi:socket_action().
- A handle closed, reset or collected while one of its callbacks runs is kept until the call into libcurl is over; a multi keeps its running handles; closed multis, freed forms and URLs are recognised; no state of a finished
  coroutine is kept; strings for callbacks are made inside the protected call, so that no error jumps through libcurl.
- Without a writer the answer goes to io.write (the original prints it). `print` of the engine, a table that can be called, is accepted as a callback.
- Mistakes of upstream: setopt_*_blob passed the text instead of the blob, setopt_prequote took a text for a list, setopt_postfields(text, n) read behind the text, lists with other values than texts, the first argument of error(),
  int where libcurl reads long (matters on arm64), a second result of a read callback.
- Options curl 7.85.0 took and 8.24.0 refuses are taken: negative times and buffer sizes, followlocation = 5, options without effect in the original (lcurl_easy_old_long in lceasy.c). Masks such as AUTH_ANY have the old numbers.
