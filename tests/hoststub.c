/* Stub DÙNG CHUNG cho các host hook mới (clipboard/device/app...) khi test trên Linux.
   Mục đích: liên kết được + kiểm thử MARSHALING C<->Lua và hành vi tầng C. KHÔNG mô phỏng
   hành vi iOS thật (UIPasteboard/UIDevice...) — hành vi thiết bị ghi nhận riêng, chờ iPhone.
   Mỗi hook mới chỉ cần thêm ở đây một lần, rồi link vào mọi test. */
#include <stdlib.h>
#include <string.h>

/* clipboard: bộ nhớ tạm trong tiến trình (đủ để test round-trip get/set/has/clear). */
static char *g_clip = NULL;   /* NULL = không có text */

int moc_host_clip_get(char **out){
    if(!g_clip){ return 1; }
    char *dup = malloc(strlen(g_clip) + 1);
    if(!dup) return 1;
    strcpy(dup, g_clip);
    *out = dup;             /* engine tự free() — giống hợp đồng iOS */
    return 0;
}
int moc_host_clip_set(const char *s){
    if(!s) return 1;
    char *n = malloc(strlen(s) + 1);
    if(!n) return 1;
    strcpy(n, s);
    free(g_clip); g_clip = n;
    return 0;
}
int moc_host_clip_has(void){ return g_clip != NULL; }
int moc_host_clip_clear(void){ free(g_clip); g_clip = NULL; return 0; }
