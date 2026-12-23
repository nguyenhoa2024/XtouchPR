#ifndef MOC_HTTP_FILE_H
#define MOC_HTTP_FILE_H
#include "FtpBackend.h"
/* address: http:// or https:// (without a scheme: http). headers: "Name: value\r\n…" or NULL. ms: time for connecting. t: resume, chunk, progress, cancel in; total, start, count, speed out. 0 = the file is
   complete, or the callback ended the transfer. The reason in err otherwise. */
int moc_http_file(MocFtp *t, const char *address, const char *headers, const char *path, int ms, char *err, size_t cap);
#endif
