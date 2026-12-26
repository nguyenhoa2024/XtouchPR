/* The part of iOS/Bridge.h the web server uses, played by host.c. */
#include <stddef.h>
#include <stdint.h>
#include "../../iOS/SystemControl.h"
#include "../../iOS/CompatSystem.h"
int moc_hid_show_pose(int on);
/* The virtual HID devices of iOS/CompatInput.h (WebMouse). mock_mouse_refuse: the next openings fail. */
typedef struct { const char *key, *text; long long number; int truth; } MocInputProperty;
void *moc_input_device_open(const MocInputProperty *properties, int count, const unsigned char *descriptor, size_t length, char *err, size_t cap);
int moc_input_device_report(void *device, const unsigned char *report, size_t length);
void moc_input_device_close(void *device);
void mock_mouse_refuse(int on);
char *moc_proc_api(const char *kind, const char *op, const char *body, size_t n, int *status);
int moc_proc_set(const char *key, const char *value);
int moc_proc_exchange(const char *key, const char *value, char **old, size_t *old_n);
char *moc_proc_get_copy(const char *key, size_t *n);
size_t moc_proc_queue_push(const char *key, const char *value);
char *moc_proc_queue_pop(const char *key, size_t *n);
/* Packages are tested in tests/updatepackage: here every ZIP is unreadable. */
int moc_host_zip_open2(const char *path, int flags, const char *password, int aes, void **out_handle);
int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out_handle);
int moc_host_zip_count(void *h, int *out_count);
int moc_host_zip_entry_name(void *h, int idx, char *out, size_t cap);
int moc_host_zip_entry_size(void *h, int idx, long *out_size);
int moc_host_zip_read(void *h, int idx, unsigned char **out, size_t *outlen);
int moc_host_zip_close(void *h, int discard);
#include "../../iOS/ZipStream.h"
/* What the server asked for, one line per call. Caller frees. */
char *mock_calls(void);
void mock_call(const char *line);
/* "bytes in use, bytes from the system, voluntary context switches, processor time in us, threads". Caller frees. */
char *mock_facts(void);
/* One picture of the screen takes as long as on the phone, or MOCK_CAPTURE_US. */
void mock_capture(void);
/* The screen shows something else. */
void mock_screen(int shows);
