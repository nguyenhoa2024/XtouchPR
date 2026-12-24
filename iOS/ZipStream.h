/* Entries of an archive in pieces: any size, any number (iOS/ZipBackend.c; tests/hoststub.c has a simple stand-in). Used by file.zip and file.unzip. */
#ifndef MOC_ZIP_STREAM_H
#define MOC_ZIP_STREAM_H
#include <stddef.h>
#include <stdint.h>
typedef struct { const char *name; int64_t size, mtime; uint32_t mode; int link, dos; } MocZipItem;      /* mode: st_mode when the archive has one, otherwise 0; name: its bytes, valid until the next item; dos: made on DOS or Windows without the mark for UTF-8 */
int moc_host_zip_item(void *h, int index, MocZipItem *out);              /* goes to an entry. 0 = done */
int moc_host_zip_item_open(void *h);                                     /* its data; 0 = done */
int moc_host_zip_item_read(void *h, void *buf, int room);                /* bytes, 0 = end, < 0 = damaged */
int moc_host_zip_item_close(void *h);                                    /* 0 = done, 1 = the checksum is wrong */
int moc_host_zip_put(void *h, const char *name, int64_t mtime, uint32_t mode, int folder);          /* begins an entry; 0 = done */
int moc_host_zip_put_data(void *h, const void *buf, int n);
int moc_host_zip_put_end(void *h);
#endif
