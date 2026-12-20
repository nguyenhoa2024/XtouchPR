# Review — sys POSIX (parity XXTouch)

Thêm sys.free_disk_space/getpid/getppid/realpath/utsname (C POSIX, không cần quyền, guard #ifndef _WIN32).
- V1 a3d2aa4: 1×P2 (realpath(NULL) malloc rò khi lua_pushstring OOM) → d100446 (buffer stack PATH_MAX)
- V2 d100446: **0 finding** (hội tụ)

"Stack-allocated PATH_MAX buffer eliminates the potential memory leak ... All automation regression tests passed."

Test (tests/fileapi.c): getpid>0, getppid>=0, free_disk_space(dir)>0 + nil,err, realpath + nil,err, utsname table.
Trạng thái: I&T (POSIX, test Linux); trên iOS chạy trong sandbox app, giá trị thật chờ thiết bị.
