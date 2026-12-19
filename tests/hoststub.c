/* Stub DÙNG CHUNG cho các host hook mới (clipboard/device/app...) khi test trên Linux.
   Mục đích: liên kết được + kiểm thử MARSHALING C<->Lua và hành vi tầng C. KHÔNG mô phỏng
   hành vi iOS thật (UIPasteboard/UIDevice...) — hành vi thiết bị ghi nhận riêng, chờ iPhone.
   Mỗi hook mới chỉ cần thêm ở đây một lần, rồi link vào mọi test. */
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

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

/* device: giá trị cố định để test marshaling C<->Lua (không phải giá trị iOS thật). */
int moc_host_device_str(const char *key, char *out, size_t cap){
    const char *v = NULL;
    if(!key || !out || cap < 2) return 1;
    if(!strcmp(key,"name")) v="StubPhone";
    else if(!strcmp(key,"model")) v="iPhone";
    else if(!strcmp(key,"system_version")) v="17.0";
    else if(!strcmp(key,"battery_state")) v="unplugged";
    else if(!strcmp(key,"idiom")) v="phone";
    if(!v) return 1;
    snprintf(out, cap, "%s", v);
    return 0;
}
int moc_host_device_num(const char *key, double *out){
    if(!key || !out) return 1;
    if(!strcmp(key,"battery_level")) *out = 0.75;
    else if(!strcmp(key,"screen_scale")) *out = 3.0;
    else return 1;
    return 0;
}
int moc_host_device_screen(double *w, double *h){
    if(!w || !h) return 1;
    *w = 390.0; *h = 844.0;
    return 0;
}
