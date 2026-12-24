#include <stddef.h>
void moc_auto_set_context(const char *script, const char *bundle);
int  moc_auto_run(const char *code, char *out, size_t cap);
char *moc_xui_document(const char *bundle, const char *file, const char *home, const char *langs, char *err, size_t cap);
char *moc_xpp_info(const char *bundle, char *err, size_t cap);
char *moc_snippet_info(const char *bundle, const char *file, const char *home, const char *langs, char *err, size_t cap);
char *moc_snippet_run(const char *bundle, const char *file, const char *args_json, const char *home, const char *langs, char *err, size_t cap);
void moc_xui_lock(void);
int moc_host_device_str(const char *key, char *out, size_t cap);
int moc_host_screen_size(double *w, double *h);
void moc_xui_unlock(void);
int moc_host_zip_open2(const char *path, int flags, const char *password, int encryption, void **out);
int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out_handle);
int moc_host_zip_count(void *h, int *out);
int moc_host_zip_entry_name(void *h, int i, char *out, size_t cap);
int moc_host_zip_entry_size(void *h, int i, size_t *out);
int moc_host_zip_read(void *h, int i, unsigned char **out, size_t *len);
int moc_host_zip_close(void *h, int discard);
#include "../../iOS/ZipStream.h"
