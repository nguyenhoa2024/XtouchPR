# web-streams-polyfill

- web-streams-polyfill 4.5.1: https://registry.npmjs.org/web-streams-polyfill/-/web-streams-polyfill-4.5.1.tgz (sha1 30db3e05432082c26427af6697c9545a841ca75f), file dist/ponyfill.js of the package
- Source: https://github.com/MattiasBuelens/web-streams-polyfill
- Licence: MIT (LICENSE)
- The file is unmodified. tests/gen_js_embed.py puts it into Lua/compat/jsnode_embed.c as the module `jsnet_webstreams_lib`; Lua/compat/jsnode/jsnet_webstreams.js hands its classes out
  as the web streams of jscore contexts (ReadableStream, WritableStream, TransformStream and their readers, writers, controllers and strategies).

| file | sha256 |
| --- | --- |
| ponyfill.js | 67e78881641f818767593f6e09085333a7006b61a7d5a5cb3af7c324822be1df |
