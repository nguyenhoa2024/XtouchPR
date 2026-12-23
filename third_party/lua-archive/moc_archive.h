/* XtouchPR: lua-archive (Lua 5.1, 2009) on Lua 5.4 and on the system's libarchive, opened at run time: iOS has the library but no public header. */
#ifndef MOC_ARCHIVE_H
#define MOC_ARCHIVE_H
#include <stddef.h>
#include <stdint.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <time.h>
#include "lua.h"
#include "lauxlib.h"
#undef luaL_register
#define luaL_reg luaL_Reg
#define luaL_register(L, name, fns) luaL_setfuncs(L, fns, 0)
#define lua_setfenv(L, i) lua_setuservalue(L, i)
#define lua_getfenv(L, i) lua_getuservalue(L, i)
#define __LA_SSIZE_T ssize_t
#define __LA_MODE_T mode_t
#define ARCHIVE_EOF 1
#define ARCHIVE_OK 0
#define ARCHIVE_WARN (-20)
#define ARCHIVE_FATAL (-30)
struct archive; struct archive_entry;
typedef int archive_open_callback(struct archive *, void *);
typedef ssize_t archive_read_callback(struct archive *, void *, const void **);
typedef ssize_t archive_write_callback(struct archive *, void *, const void *, size_t);
typedef int archive_close_callback(struct archive *, void *);
void *moc_archive_sym(const char *name);                               /* every name was checked when the module was opened */
#define AF(ret, name, args) ((ret (*) args)moc_archive_sym(#name))
#define E_ struct archive_entry *
#define A_ struct archive *
/* X(return type, name, arguments) */
#define MOC_ARCHIVE_FUNCTIONS(X) \
 X(const char *, archive_version_string, (void)) X(const char *, archive_error_string, (A_)) X(void, archive_set_error, (A_, int, const char *, ...)) \
 X(A_, archive_read_new, (void)) X(int, archive_read_support_format_all, (A_)) X(int, archive_read_support_filter_all, (A_)) X(int, archive_read_set_options, (A_, const char *)) X(int, archive_read_open, (A_, void *, archive_open_callback *, archive_read_callback *, archive_close_callback *)) \
 X(int, archive_read_next_header2, (A_, E_)) X(int, archive_read_data_block, (A_, const void **, size_t *, int64_t *)) X(int, archive_read_close, (A_)) X(int, archive_read_free, (A_)) \
 X(A_, archive_write_new, (void)) X(int, archive_write_open, (A_, void *, archive_open_callback *, archive_write_callback *, archive_close_callback *)) X(int, archive_write_set_bytes_per_block, (A_, int)) X(int, archive_write_set_bytes_in_last_block, (A_, int)) X(int, archive_write_set_options, (A_, const char *)) X(int, archive_write_set_skip_file, (A_, int64_t, int64_t)) \
 X(int, archive_write_header, (A_, E_)) X(ssize_t, archive_write_data, (A_, const void *, size_t)) X(int, archive_write_close, (A_)) X(int, archive_write_free, (A_)) \
 X(int, archive_read_support_format_ar, (A_)) X(int, archive_read_support_format_cpio, (A_)) X(int, archive_read_support_format_empty, (A_)) X(int, archive_read_support_format_gnutar, (A_)) X(int, archive_read_support_format_iso9660, (A_)) X(int, archive_read_support_format_mtree, (A_)) X(int, archive_read_support_format_tar, (A_)) X(int, archive_read_support_format_zip, (A_)) X(int, archive_read_support_filter_bzip2, (A_)) X(int, archive_read_support_filter_compress, (A_)) X(int, archive_read_support_filter_gzip, (A_)) X(int, archive_read_support_filter_lzma, (A_)) X(int, archive_read_support_filter_none, (A_)) X(int, archive_read_support_filter_xz, (A_)) \
 X(int, archive_write_set_format_ar_bsd, (A_)) X(int, archive_write_set_format_ar_svr4, (A_)) X(int, archive_write_set_format_cpio, (A_)) X(int, archive_write_set_format_cpio_newc, (A_)) X(int, archive_write_set_format_mtree, (A_)) X(int, archive_write_set_format_pax, (A_)) X(int, archive_write_set_format_pax_restricted, (A_)) X(int, archive_write_set_format_shar, (A_)) X(int, archive_write_set_format_shar_dump, (A_)) X(int, archive_write_set_format_ustar, (A_)) \
 X(int, archive_write_add_filter_bzip2, (A_)) X(int, archive_write_add_filter_compress, (A_)) X(int, archive_write_add_filter_gzip, (A_)) X(int, archive_write_add_filter_lzma, (A_)) X(int, archive_write_add_filter_xz, (A_)) \
 X(E_, archive_entry_new, (void)) X(void, archive_entry_free, (E_)) X(void, archive_entry_copy_stat, (E_, const struct stat *)) \
 X(time_t, archive_entry_atime, (E_)) X(long, archive_entry_atime_nsec, (E_)) X(int, archive_entry_atime_is_set, (E_)) X(time_t, archive_entry_mtime, (E_)) X(long, archive_entry_mtime_nsec, (E_)) X(int, archive_entry_mtime_is_set, (E_)) X(time_t, archive_entry_ctime, (E_)) X(long, archive_entry_ctime_nsec, (E_)) X(int, archive_entry_ctime_is_set, (E_)) X(time_t, archive_entry_birthtime, (E_)) X(long, archive_entry_birthtime_nsec, (E_)) X(int, archive_entry_birthtime_is_set, (E_)) \
 X(void, archive_entry_set_atime, (E_, time_t, long)) X(void, archive_entry_set_mtime, (E_, time_t, long)) X(void, archive_entry_set_ctime, (E_, time_t, long)) X(void, archive_entry_set_birthtime, (E_, time_t, long)) X(void, archive_entry_unset_atime, (E_)) X(void, archive_entry_unset_mtime, (E_)) X(void, archive_entry_unset_ctime, (E_)) X(void, archive_entry_unset_birthtime, (E_)) \
 X(const char *, archive_entry_fflags_text, (E_)) X(const char *, archive_entry_gname, (E_)) X(const char *, archive_entry_uname, (E_)) X(const char *, archive_entry_hardlink, (E_)) X(const char *, archive_entry_symlink, (E_)) X(const char *, archive_entry_pathname, (E_)) X(const char *, archive_entry_sourcepath, (E_)) \
 X(const char *, archive_entry_copy_fflags_text, (E_, const char *)) X(void, archive_entry_copy_gname, (E_, const char *)) X(void, archive_entry_copy_uname, (E_, const char *)) X(void, archive_entry_copy_hardlink, (E_, const char *)) X(void, archive_entry_copy_symlink, (E_, const char *)) X(void, archive_entry_copy_pathname, (E_, const char *)) X(void, archive_entry_copy_sourcepath, (E_, const char *)) \
 X(dev_t, archive_entry_dev, (E_)) X(dev_t, archive_entry_rdev, (E_)) X(int64_t, archive_entry_ino, (E_)) X(int64_t, archive_entry_uid, (E_)) X(int64_t, archive_entry_gid, (E_)) X(mode_t, archive_entry_mode, (E_)) X(unsigned int, archive_entry_nlink, (E_)) X(int64_t, archive_entry_size, (E_)) X(int, archive_entry_size_is_set, (E_)) X(void, archive_entry_unset_size, (E_)) \
 X(void, archive_entry_set_dev, (E_, dev_t)) X(void, archive_entry_set_rdev, (E_, dev_t)) X(void, archive_entry_set_ino, (E_, int64_t)) X(void, archive_entry_set_uid, (E_, int64_t)) X(void, archive_entry_set_gid, (E_, int64_t)) X(void, archive_entry_set_mode, (E_, mode_t)) X(void, archive_entry_set_nlink, (E_, unsigned int)) X(void, archive_entry_set_size, (E_, int64_t))
#ifndef MOC_ARCHIVE_LOADER
#define archive_version_string AF(const char *, archive_version_string, (void))
#define archive_error_string AF(const char *, archive_error_string, (A_))
#define archive_set_error AF(void, archive_set_error, (A_, int, const char *, ...))
#define archive_read_new AF(A_, archive_read_new, (void))
#define archive_read_support_format_all AF(int, archive_read_support_format_all, (A_))
#define archive_read_support_filter_all AF(int, archive_read_support_filter_all, (A_))
#define archive_read_set_options AF(int, archive_read_set_options, (A_, const char *))
#define archive_read_open AF(int, archive_read_open, (A_, void *, archive_open_callback *, archive_read_callback *, archive_close_callback *))
#define archive_read_next_header2 AF(int, archive_read_next_header2, (A_, E_))
#define archive_read_data_block AF(int, archive_read_data_block, (A_, const void **, size_t *, int64_t *))
#define archive_read_close AF(int, archive_read_close, (A_))
#define archive_read_free AF(int, archive_read_free, (A_))
#define archive_write_new AF(A_, archive_write_new, (void))
#define archive_write_open AF(int, archive_write_open, (A_, void *, archive_open_callback *, archive_write_callback *, archive_close_callback *))
#define archive_write_set_bytes_per_block AF(int, archive_write_set_bytes_per_block, (A_, int))
#define archive_write_set_bytes_in_last_block AF(int, archive_write_set_bytes_in_last_block, (A_, int))
#define archive_write_set_options AF(int, archive_write_set_options, (A_, const char *))
#define archive_write_set_skip_file AF(int, archive_write_set_skip_file, (A_, int64_t, int64_t))
#define archive_write_header AF(int, archive_write_header, (A_, E_))
#define archive_write_data AF(ssize_t, archive_write_data, (A_, const void *, size_t))
#define archive_write_close AF(int, archive_write_close, (A_))
#define archive_write_free AF(int, archive_write_free, (A_))
#define archive_write_set_format_ar_bsd AF(int, archive_write_set_format_ar_bsd, (A_))
#define archive_write_set_format_ar_svr4 AF(int, archive_write_set_format_ar_svr4, (A_))
#define archive_write_set_format_cpio AF(int, archive_write_set_format_cpio, (A_))
#define archive_write_set_format_cpio_newc AF(int, archive_write_set_format_cpio_newc, (A_))
#define archive_write_set_format_mtree AF(int, archive_write_set_format_mtree, (A_))
#define archive_write_set_format_pax AF(int, archive_write_set_format_pax, (A_))
#define archive_write_set_format_pax_restricted AF(int, archive_write_set_format_pax_restricted, (A_))
#define archive_write_set_format_shar AF(int, archive_write_set_format_shar, (A_))
#define archive_write_set_format_shar_dump AF(int, archive_write_set_format_shar_dump, (A_))
#define archive_write_set_format_ustar AF(int, archive_write_set_format_ustar, (A_))
#define archive_write_add_filter_bzip2 AF(int, archive_write_add_filter_bzip2, (A_))
#define archive_write_add_filter_compress AF(int, archive_write_add_filter_compress, (A_))
#define archive_write_add_filter_gzip AF(int, archive_write_add_filter_gzip, (A_))
#define archive_write_add_filter_lzma AF(int, archive_write_add_filter_lzma, (A_))
#define archive_write_add_filter_xz AF(int, archive_write_add_filter_xz, (A_))
#define archive_entry_new AF(E_, archive_entry_new, (void))
#define archive_entry_free AF(void, archive_entry_free, (E_))
#define archive_entry_copy_stat AF(void, archive_entry_copy_stat, (E_, const struct stat *))
#define archive_entry_atime AF(time_t, archive_entry_atime, (E_))
#define archive_entry_atime_nsec AF(long, archive_entry_atime_nsec, (E_))
#define archive_entry_atime_is_set AF(int, archive_entry_atime_is_set, (E_))
#define archive_entry_mtime AF(time_t, archive_entry_mtime, (E_))
#define archive_entry_mtime_nsec AF(long, archive_entry_mtime_nsec, (E_))
#define archive_entry_mtime_is_set AF(int, archive_entry_mtime_is_set, (E_))
#define archive_entry_ctime AF(time_t, archive_entry_ctime, (E_))
#define archive_entry_ctime_nsec AF(long, archive_entry_ctime_nsec, (E_))
#define archive_entry_ctime_is_set AF(int, archive_entry_ctime_is_set, (E_))
#define archive_entry_birthtime AF(time_t, archive_entry_birthtime, (E_))
#define archive_entry_birthtime_nsec AF(long, archive_entry_birthtime_nsec, (E_))
#define archive_entry_birthtime_is_set AF(int, archive_entry_birthtime_is_set, (E_))
#define archive_entry_set_atime AF(void, archive_entry_set_atime, (E_, time_t, long))
#define archive_entry_set_mtime AF(void, archive_entry_set_mtime, (E_, time_t, long))
#define archive_entry_set_ctime AF(void, archive_entry_set_ctime, (E_, time_t, long))
#define archive_entry_set_birthtime AF(void, archive_entry_set_birthtime, (E_, time_t, long))
#define archive_entry_unset_atime AF(void, archive_entry_unset_atime, (E_))
#define archive_entry_unset_mtime AF(void, archive_entry_unset_mtime, (E_))
#define archive_entry_unset_ctime AF(void, archive_entry_unset_ctime, (E_))
#define archive_entry_unset_birthtime AF(void, archive_entry_unset_birthtime, (E_))
#define archive_entry_fflags_text AF(const char *, archive_entry_fflags_text, (E_))
#define archive_entry_gname AF(const char *, archive_entry_gname, (E_))
#define archive_entry_uname AF(const char *, archive_entry_uname, (E_))
#define archive_entry_hardlink AF(const char *, archive_entry_hardlink, (E_))
#define archive_entry_symlink AF(const char *, archive_entry_symlink, (E_))
#define archive_entry_pathname AF(const char *, archive_entry_pathname, (E_))
#define archive_entry_sourcepath AF(const char *, archive_entry_sourcepath, (E_))
#define archive_entry_copy_fflags_text AF(const char *, archive_entry_copy_fflags_text, (E_, const char *))
#define archive_entry_copy_gname AF(void, archive_entry_copy_gname, (E_, const char *))
#define archive_entry_copy_uname AF(void, archive_entry_copy_uname, (E_, const char *))
#define archive_entry_copy_hardlink AF(void, archive_entry_copy_hardlink, (E_, const char *))
#define archive_entry_copy_symlink AF(void, archive_entry_copy_symlink, (E_, const char *))
#define archive_entry_copy_pathname AF(void, archive_entry_copy_pathname, (E_, const char *))
#define archive_entry_copy_sourcepath AF(void, archive_entry_copy_sourcepath, (E_, const char *))
#define archive_entry_dev AF(dev_t, archive_entry_dev, (E_))
#define archive_entry_rdev AF(dev_t, archive_entry_rdev, (E_))
#define archive_entry_ino AF(int64_t, archive_entry_ino, (E_))
#define archive_entry_uid AF(int64_t, archive_entry_uid, (E_))
#define archive_entry_gid AF(int64_t, archive_entry_gid, (E_))
#define archive_entry_mode AF(mode_t, archive_entry_mode, (E_))
#define archive_entry_nlink AF(unsigned int, archive_entry_nlink, (E_))
#define archive_entry_size AF(int64_t, archive_entry_size, (E_))
#define archive_entry_size_is_set AF(int, archive_entry_size_is_set, (E_))
#define archive_entry_unset_size AF(void, archive_entry_unset_size, (E_))
#define archive_entry_set_dev AF(void, archive_entry_set_dev, (E_, dev_t))
#define archive_entry_set_rdev AF(void, archive_entry_set_rdev, (E_, dev_t))
#define archive_entry_set_ino AF(void, archive_entry_set_ino, (E_, int64_t))
#define archive_entry_set_uid AF(void, archive_entry_set_uid, (E_, int64_t))
#define archive_entry_set_gid AF(void, archive_entry_set_gid, (E_, int64_t))
#define archive_entry_set_mode AF(void, archive_entry_set_mode, (E_, mode_t))
#define archive_entry_set_nlink AF(void, archive_entry_set_nlink, (E_, unsigned int))
#define archive_entry_set_size AF(void, archive_entry_set_size, (E_, int64_t))
#define archive_read_support_format_ar AF(int, archive_read_support_format_ar, (A_))
#define archive_read_support_format_cpio AF(int, archive_read_support_format_cpio, (A_))
#define archive_read_support_format_empty AF(int, archive_read_support_format_empty, (A_))
#define archive_read_support_format_gnutar AF(int, archive_read_support_format_gnutar, (A_))
#define archive_read_support_format_iso9660 AF(int, archive_read_support_format_iso9660, (A_))
#define archive_read_support_format_mtree AF(int, archive_read_support_format_mtree, (A_))
#define archive_read_support_format_tar AF(int, archive_read_support_format_tar, (A_))
#define archive_read_support_format_zip AF(int, archive_read_support_format_zip, (A_))
#define archive_read_support_filter_bzip2 AF(int, archive_read_support_filter_bzip2, (A_))
#define archive_read_support_filter_compress AF(int, archive_read_support_filter_compress, (A_))
#define archive_read_support_filter_gzip AF(int, archive_read_support_filter_gzip, (A_))
#define archive_read_support_filter_lzma AF(int, archive_read_support_filter_lzma, (A_))
#define archive_read_support_filter_none AF(int, archive_read_support_filter_none, (A_))
#define archive_read_support_filter_xz AF(int, archive_read_support_filter_xz, (A_))
/* names of libarchive 2 */
#define archive_read_support_compression_bzip2 archive_read_support_filter_bzip2
#define archive_read_support_compression_compress archive_read_support_filter_compress
#define archive_read_support_compression_gzip archive_read_support_filter_gzip
#define archive_read_support_compression_lzma archive_read_support_filter_lzma
#define archive_read_support_compression_none archive_read_support_filter_none
#define archive_read_support_compression_xz archive_read_support_filter_xz
#define archive_read_support_compression_all archive_read_support_filter_all
#define archive_read_finish archive_read_free
#define archive_write_finish archive_write_free
#define archive_write_set_compression_bzip2 archive_write_add_filter_bzip2
#define archive_write_set_compression_compress archive_write_add_filter_compress
#define archive_write_set_compression_gzip archive_write_add_filter_gzip
#define archive_write_set_compression_lzma archive_write_add_filter_lzma
#define archive_write_set_compression_xz archive_write_add_filter_xz
#endif
#endif
