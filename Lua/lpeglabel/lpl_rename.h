/* XtouchPR — KHÔNG thuộc mã gốc LPegLabel. Đổi tên các ký hiệu toàn cục của LPegLabel 1.6.1 (fork của LPeg) để
   liên kết tĩnh CÙNG LPeg 1.1.0 (Lua/lpeg) mà không trùng ký hiệu (compile, match, getcaptures…). Chỉ được include
   từ lpltypes.h (mọi tệp lpl*.c đều qua lpltypes.h trước khi khai báo các ký hiệu này). Danh sách sinh từ
   `nm -g --defined-only` của các tệp lpl*.c (cả cấu hình thường và -DLPEG_DEBUG); luaopen_lpeglabel giữ nguyên. tests/run-automation.sh (3i2) kiểm không còn trùng. */
#if !defined(lpl_rename_h)
#define lpl_rename_h
#define checkaux       lpl_checkaux
#define compile        lpl_compile
#define finddyncap     lpl_finddyncap
#define fixedlen       lpl_fixedlen
#define getcaptures    lpl_getcaptures
#define hascaptures    lpl_hascaptures
#define lp_gc          lpl_lp_gc
#define match          lpl_match
#define numsiblings    lpl_numsiblings
#define realloccode    lpl_realloccode
#define runtimecap     lpl_runtimecap
#define sizei          lpl_sizei
#define tocharset      lpl_tocharset
/* R27-06: chỉ có khi biên dịch với LPEG_DEBUG (lplprint.c) — LPeg 1.1.0 cũng định nghĩa cùng tên. Không debug:
   lplprint.h tự định nghĩa printktable/printtree/printpatt là macro báo lỗi -> KHÔNG đổi tên (tránh định nghĩa lại). */
#if defined(LPEG_DEBUG)
#define printcaplist   lpl_printcaplist
#define printcharset   lpl_printcharset
#define printinst      lpl_printinst
#define printktable    lpl_printktable
#define printpatt      lpl_printpatt
#define printtree      lpl_printtree
#endif
#endif
