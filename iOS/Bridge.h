#include <stddef.h>
int moc_run(const char *code, const char *input, char *out, size_t capacity);
int moc_check_syntax(const char *code, char *out, size_t capacity);
int moc_auto_run(const char *code, char *out, size_t capacity);
