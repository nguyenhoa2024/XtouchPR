/* Header cầu nối cho test Linux của iOS/UpdatePackage.swift: backend ZIP thật (iOS/ZipBackend.c + minizip-ng). App dùng iOS/Bridge.h. */
#include <stddef.h>
int moc_host_zip_open2(const char *path, int flags, const char *password, int aes, void **out_handle);
int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out_handle);
int moc_host_zip_count(void *h, int *out_count);
int moc_host_zip_entry_name(void *h, int idx, char *out, size_t cap);
int moc_host_zip_entry_size(void *h, int idx, long *out_size);
int moc_host_zip_read(void *h, int idx, unsigned char **out, size_t *outlen);
int moc_host_zip_close(void *h, int discard);
#include "../../iOS/ZipStream.h"
