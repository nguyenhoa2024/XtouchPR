/* Header cầu nối cho test Linux của iOS/ZipFiles.swift: backend ZIP thật (iOS/ZipBackend.c + minizip-ng). App dùng iOS/Bridge.h. */
#include "../updatepackage/bridge.h"
int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out_handle);
int moc_host_zip_add(void *h, const char *name, const unsigned char *data, size_t len);
