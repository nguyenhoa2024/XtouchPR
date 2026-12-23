/* tests/sqlite/sqlite3.h — CHỈ cho test Linux (máy dev không có gói libsqlite3-dev, chỉ có libsqlite3.so.0).
 * Khai báo tập con API C công khai của SQLite (chữ ký + hằng theo https://sqlite.org/c3ref/) mà iOS/SQLiteBrowse.c,
 * tests/sqlitebrowse.c và third_party/lsqlite3/lsqlite3.c dùng; liên kết với thư viện thật bằng -l:libsqlite3.so.0. Bản build iOS dùng <sqlite3.h> của SDK. */
#ifndef MOC_TEST_SQLITE3_H
#define MOC_TEST_SQLITE3_H

typedef struct sqlite3 sqlite3;
typedef struct sqlite3_stmt sqlite3_stmt;
typedef long long sqlite3_int64;

#define SQLITE_OK           0
#define SQLITE_ERROR        1
#define SQLITE_BUSY         5
#define SQLITE_LOCKED       6
#define SQLITE_NOMEM        7
#define SQLITE_READONLY     8
#define SQLITE_INTERRUPT    9
#define SQLITE_CANTOPEN    14
#define SQLITE_TOOBIG      18
#define SQLITE_NOTADB      26
#define SQLITE_ROW        100
#define SQLITE_DONE       101

#define SQLITE_OPEN_READONLY   0x00000001
#define SQLITE_OPEN_READWRITE  0x00000002
#define SQLITE_OPEN_CREATE     0x00000004
#define SQLITE_OPEN_URI        0x00000040
#define SQLITE_OPEN_NOMUTEX    0x00008000

#define SQLITE_INTEGER  1
#define SQLITE_FLOAT    2
#define SQLITE_TEXT     3
#define SQLITE_BLOB     4
#define SQLITE_NULL     5

#define SQLITE_LIMIT_LENGTH    0
#define SQLITE_LIMIT_ATTACHED  7

#define SQLITE_DBCONFIG_ENABLE_LOAD_EXTENSION 1005
#define SQLITE_DBCONFIG_DEFENSIVE             1010
#define SQLITE_DBCONFIG_TRUSTED_SCHEMA        1017

typedef void (*sqlite3_destructor_type)(void*);
#define SQLITE_STATIC      ((sqlite3_destructor_type)0)
#define SQLITE_TRANSIENT   ((sqlite3_destructor_type)-1)

int sqlite3_open_v2(const char *filename, sqlite3 **ppDb, int flags, const char *zVfs);
int sqlite3_close(sqlite3*);
int sqlite3_extended_errcode(sqlite3*);
int sqlite3_system_errno(sqlite3*);
int sqlite3_db_config(sqlite3*, int op, ...);
int sqlite3_limit(sqlite3*, int id, int newVal);
int sqlite3_busy_timeout(sqlite3*, int ms);
void sqlite3_progress_handler(sqlite3*, int, int(*)(void*), void*);
int sqlite3_exec(sqlite3*, const char *sql, int (*callback)(void*,int,char**,char**), void *, char **errmsg);
int sqlite3_prepare_v2(sqlite3 *db, const char *zSql, int nByte, sqlite3_stmt **ppStmt, const char **pzTail);
int sqlite3_bind_text(sqlite3_stmt*, int, const char*, int, void(*)(void*));
int sqlite3_bind_int64(sqlite3_stmt*, int, sqlite3_int64);
int sqlite3_bind_blob(sqlite3_stmt*, int, const void*, int n, void(*)(void*));
int sqlite3_bind_double(sqlite3_stmt*, int, double);
int sqlite3_step(sqlite3_stmt*);
int sqlite3_reset(sqlite3_stmt *pStmt);
int sqlite3_finalize(sqlite3_stmt *pStmt);
int sqlite3_column_count(sqlite3_stmt *pStmt);
const char *sqlite3_column_name(sqlite3_stmt*, int N);
int sqlite3_column_type(sqlite3_stmt*, int iCol);
sqlite3_int64 sqlite3_column_int64(sqlite3_stmt*, int iCol);
double sqlite3_column_double(sqlite3_stmt*, int iCol);
const unsigned char *sqlite3_column_text(sqlite3_stmt*, int iCol);
const void *sqlite3_column_blob(sqlite3_stmt*, int iCol);
int sqlite3_column_bytes(sqlite3_stmt*, int iCol);
const char *sqlite3_errmsg(sqlite3*);
const char *sqlite3_errstr(int);
void sqlite3_free(void*);
const char *sqlite3_libversion(void);

/* ---- Phần third_party/lsqlite3/lsqlite3.c cần thêm (https://sqlite.org/c3ref/funclist.html) ---- */
typedef sqlite3_int64 sqlite_int64;
typedef struct sqlite3_context sqlite3_context;
typedef struct sqlite3_value sqlite3_value;
typedef struct sqlite3_backup sqlite3_backup;
#define SQLITE_ABORT               4
#define SQLITE_ALTER_TABLE         26
#define SQLITE_ANALYZE             28
#define SQLITE_ATTACH              24
#define SQLITE_CONSTRAINT          19
#define SQLITE_CORRUPT             11
#define SQLITE_CREATE_INDEX        1
#define SQLITE_CREATE_TABLE        2
#define SQLITE_CREATE_TEMP_INDEX   3
#define SQLITE_CREATE_TEMP_TABLE   4
#define SQLITE_CREATE_TEMP_TRIGGER 5
#define SQLITE_CREATE_TEMP_VIEW    6
#define SQLITE_CREATE_TRIGGER      7
#define SQLITE_CREATE_VIEW         8
#define SQLITE_CREATE_VTABLE       29
#define SQLITE_DELETE              9
#define SQLITE_DETACH              25
#define SQLITE_DROP_INDEX          10
#define SQLITE_DROP_TABLE          11
#define SQLITE_DROP_TEMP_INDEX     12
#define SQLITE_DROP_TEMP_TABLE     13
#define SQLITE_DROP_TEMP_TRIGGER   14
#define SQLITE_DROP_TEMP_VIEW      15
#define SQLITE_DROP_TRIGGER        16
#define SQLITE_DROP_VIEW           17
#define SQLITE_DROP_VTABLE         30
#define SQLITE_EMPTY               16
#define SQLITE_FORMAT              24
#define SQLITE_FULL                13
#define SQLITE_FUNCTION            31
#define SQLITE_IGNORE              2
#define SQLITE_INSERT              18
#define SQLITE_INTERNAL            2
#define SQLITE_IOERR               10
#define SQLITE_MISMATCH            20
#define SQLITE_MISUSE              21
#define SQLITE_NOLFS               22
#define SQLITE_NOTFOUND            12
#define SQLITE_OPEN_FULLMUTEX      0x00010000
#define SQLITE_OPEN_MEMORY         0x00000080
#define SQLITE_OPEN_PRIVATECACHE   0x00040000
#define SQLITE_OPEN_SHAREDCACHE    0x00020000
#define SQLITE_PERM                3
#define SQLITE_PRAGMA              19
#define SQLITE_PROTOCOL            15
#define SQLITE_RANGE               25
#define SQLITE_READ                20
#define SQLITE_REINDEX             27
#define SQLITE_SAVEPOINT           32
#define SQLITE_SCHEMA              17
#define SQLITE_SELECT              21
#define SQLITE_TRANSACTION         22
#define SQLITE_UPDATE              23
#define SQLITE_UTF8                1

extern char *sqlite3_temp_directory;
int sqlite3_open(const char *filename, sqlite3 **ppDb);
int sqlite3_close_v2(sqlite3*);
int sqlite3_errcode(sqlite3 *db);
int sqlite3_complete(const char *sql);
void sqlite3_interrupt(sqlite3*);
int sqlite3_sleep(int);
int sqlite3_stricmp(const char *, const char *);
char *sqlite3_mprintf(const char*,...);
const char *sqlite3_db_filename(sqlite3 *db, const char *zDbName);
sqlite3_int64 sqlite3_last_insert_rowid(sqlite3*);
int sqlite3_changes(sqlite3*);
int sqlite3_total_changes(sqlite3*);
int sqlite3_busy_handler(sqlite3*, int(*)(void*,int), void*);
int sqlite3_set_authorizer(sqlite3*, int (*xAuth)(void*,int,const char*,const char*,const char*,const char*), void *pUserData);
void *sqlite3_trace(sqlite3*, void(*xTrace)(void*,const char*), void*);
void *sqlite3_commit_hook(sqlite3*, int(*)(void*), void*);
void *sqlite3_rollback_hook(sqlite3*, void(*)(void *), void*);
void *sqlite3_update_hook(sqlite3*, void(*)(void *,int ,char const *,char const *,sqlite3_int64), void*);
int sqlite3_bind_int(sqlite3_stmt*, int, int);
int sqlite3_bind_null(sqlite3_stmt*, int);
int sqlite3_bind_parameter_count(sqlite3_stmt*);
const char *sqlite3_bind_parameter_name(sqlite3_stmt*, int);
int sqlite3_data_count(sqlite3_stmt *pStmt);
const char *sqlite3_column_decltype(sqlite3_stmt*,int);
int sqlite3_create_function(sqlite3 *db, const char *zFunctionName, int nArg, int eTextRep, void *pApp,
  void (*xFunc)(sqlite3_context*,int,sqlite3_value**), void (*xStep)(sqlite3_context*,int,sqlite3_value**), void (*xFinal)(sqlite3_context*));
int sqlite3_create_collation_v2(sqlite3*, const char *zName, int eTextRep, void *pArg,
  int(*xCompare)(void*,int,const void*,int,const void*), void(*xDestroy)(void*));
void *sqlite3_user_data(sqlite3_context*);
void *sqlite3_aggregate_context(sqlite3_context*, int nBytes);
int sqlite3_aggregate_count(sqlite3_context*);
void sqlite3_result_blob(sqlite3_context*, const void*, int, void(*)(void*));
void sqlite3_result_double(sqlite3_context*, double);
void sqlite3_result_error(sqlite3_context*, const char*, int);
void sqlite3_result_error_nomem(sqlite3_context*);
void sqlite3_result_int(sqlite3_context*, int);
void sqlite3_result_int64(sqlite3_context*, sqlite3_int64);
void sqlite3_result_null(sqlite3_context*);
void sqlite3_result_text(sqlite3_context*, const char*, int, void(*)(void*));
const void *sqlite3_value_blob(sqlite3_value*);
double sqlite3_value_double(sqlite3_value*);
sqlite3_int64 sqlite3_value_int64(sqlite3_value*);
const unsigned char *sqlite3_value_text(sqlite3_value*);
int sqlite3_value_bytes(sqlite3_value*);
int sqlite3_value_type(sqlite3_value*);
sqlite3_backup *sqlite3_backup_init(sqlite3 *pDest, const char *zDestName, sqlite3 *pSource, const char *zSourceName);
int sqlite3_backup_step(sqlite3_backup *p, int nPage);
int sqlite3_backup_finish(sqlite3_backup *p);
int sqlite3_backup_remaining(sqlite3_backup *p);
int sqlite3_backup_pagecount(sqlite3_backup *p);

#endif
