/* Names and characters -> HID usages (US layout). Used by iOS/HID.c and by the host of tests/handbook.c. */
#ifndef MOC_KEY_NAMES_H
#define MOC_KEY_NAMES_H
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <strings.h>
// Ký tự ASCII -> phím trên bàn phím US (page 0x07); *shift = 1: cần giữ Shift.
static inline int ascii_usage(unsigned char c, uint32_t *usage, int *shift) {
    *shift = 0;
    if (c >= 'a' && c <= 'z') { *usage = 0x04 + (uint32_t)(c - 'a'); return 1; }
    if (c >= 'A' && c <= 'Z') { *usage = 0x04 + (uint32_t)(c - 'A'); *shift = 1; return 1; }
    if (c >= '1' && c <= '9') { *usage = 0x1E + (uint32_t)(c - '1'); return 1; }
    if (c == '0') { *usage = 0x27; return 1; }
    static const char shifted_digits[] = "!@#$%^&*()";       // Shift + 1..9,0 (bố cục US)
    for (int i = 0; shifted_digits[i]; i++)
        if (c == (unsigned char)shifted_digits[i]) { *usage = 0x1E + (uint32_t)i; *shift = 1; return 1; }
    static const struct { char c; uint8_t u, s; } m[] = {
        {'\n',0x28,0},{'\r',0x28,0},{'\b',0x2A,0},{'\t',0x2B,0},{' ',0x2C,0},
        {'-',0x2D,0},{'_',0x2D,1},{'=',0x2E,0},{'+',0x2E,1},
        {'[',0x2F,0},{'{',0x2F,1},{']',0x30,0},{'}',0x30,1},
        {'\\',0x31,0},{'|',0x31,1},{';',0x33,0},{':',0x33,1},
        {'\'',0x34,0},{'"',0x34,1},{'`',0x35,0},{'~',0x35,1},
        {',',0x36,0},{'<',0x36,1},{'.',0x37,0},{'>',0x37,1},
        {'/',0x38,0},{'?',0x38,1},
    };
    for (size_t i = 0; i < sizeof(m)/sizeof(m[0]); i++)
        if (c == (unsigned char)m[i].c) { *usage = m[i].u; *shift = m[i].s; return 1; }
    return 0;
}

// Tên phím -> (usage page, usage). Nút cứng dùng Consumer page (0x0C); bàn phím page 0x07.
// Tên GỐC XXTouch: HOMEBUTTON / VOLUMEUP / VOLUMEDOWN / LOCK; dạng số "#page:usage" (key.press(0x0C, 64)).
static inline int key_usage(const char *name, uint32_t *page, uint32_t *usage) {
    if (name[0] == '#') {
        unsigned pg = 0, us = 0; char tail = 0;
        if (sscanf(name + 1, "%u:%u%c", &pg, &us, &tail) != 2 || pg > 0xFFFF || us > 0xFFFF) return 0;
        *page = pg; *usage = us; return 1;
    }
    if (strlen(name) == 1) {                       // chữ/số đơn trên bàn phím (page 0x07)
        char c = name[0];
        if (c >= 'a' && c <= 'z') c = (char)(c - 32);
        if (c >= 'A' && c <= 'Z') { *page = 0x07; *usage = 0x04 + (uint32_t)(c - 'A'); return 1; }
        if (c >= '1' && c <= '9') { *page = 0x07; *usage = 0x1E + (uint32_t)(c - '1'); return 1; }
        if (c == '0') { *page = 0x07; *usage = 0x27; return 1; }
        int sh = 0;                                // dấu gõ không cần Shift: "[" " " "-" …
        if (ascii_usage((unsigned char)c, usage, &sh) && !sh) { *page = 0x07; return 1; }
    }
    if ((name[0] == 'F' || name[0] == 'f') && name[1] >= '1' && name[1] <= '9') {   // F1..F12
        int n = name[1] - '0'; const char *e = name + 2;
        if (n == 1 && *e >= '0' && *e <= '2') { n = 10 + (*e - '0'); e++; }
        if (!*e) { *page = 0x07; *usage = 0x39 + (uint32_t)n; return 1; }
    }
    static const struct { const char *n; uint32_t p, u; } map[] = {
        {"HOMEBUTTON",  0x0C, 0x40},
        {"VOLUMEUP",    0x0C, 0xE9},
        {"VOLUMEDOWN",  0x0C, 0xEA},
        {"RETURN",      0x07, 0x28},
        {"ENTER",       0x07, 0x28},
        {"ESCAPE",      0x07, 0x29},
        {"BACKSPACE",   0x07, 0x2A},
        {"TAB",         0x07, 0x2B},
        {"SPACE",       0x07, 0x2C},
        {"RIGHT",       0x07, 0x4F},
        {"LEFT",        0x07, 0x50},
        {"DOWN",        0x07, 0x51},
        {"UP",          0x07, 0x52},
        {"HOME",        0x07, 0x4A},               // phím Home của bàn phím, KHÁC nút Home (HOMEBUTTON)
        {"MENU",        0x0C, 0x40},
        {"POWER",       0x0C, 0x30},
        {"LOCK",        0x0C, 0x30},
        {"VOLUME_UP",   0x0C, 0xE9},
        {"VOLUME_DOWN", 0x0C, 0xEA},
        {"MUTE",        0x0C, 0xE2},
        {"PLAY",        0x0C, 0xB0},
        {"PAUSE",       0x07, 0x48},
        {"PLAYPAUSE",   0x0C, 0xCD},
        {"NEXT",        0x0C, 0xB5},
        {"PREV",        0x0C, 0xB6},
        {"SNAPSHOT",    0x0C, 0x65},
        {"HYPHEN",      0x07, 0x2D}, {"EQUAL",        0x07, 0x2E}, {"BRACKETOPEN", 0x07, 0x2F}, {"BRACKETCLOSE", 0x07, 0x30},
        {"BACKSLASH",   0x07, 0x31}, {"SEMICOLON",    0x07, 0x33}, {"QUOTATION",   0x07, 0x34}, {"ACCENT",       0x07, 0x35},
        {"COMMA",       0x07, 0x36}, {"DOT",          0x07, 0x37}, {"SLASH",       0x07, 0x38}, {"CAPSLOCK",     0x07, 0x39},
        {"INSERT",      0x07, 0x49}, {"PAGEUP",       0x07, 0x4B}, {"DELETE",      0x07, 0x4C}, {"END",          0x07, 0x4D},
        {"PAGEDOWN",    0x07, 0x4E}, {"RIGHTARROW",   0x07, 0x4F}, {"LEFTARROW",   0x07, 0x50}, {"DOWNARROW",    0x07, 0x51},
        {"UPARROW",     0x07, 0x52},
        {"NUMLOCK",     0x07, 0x53}, {"PRINTSCREEN",  0x07, 0x46},
        {"LEFTCONTROL", 0x07, 0xE0}, {"LEFTSHIFT",    0x07, 0xE1}, {"LEFTALT",     0x07, 0xE2}, {"LEFTCOMMAND",  0x07, 0xE3},
        {"RIGHTCONTROL",0x07, 0xE4}, {"RIGHTSHIFT",   0x07, 0xE5}, {"RIGHTALT",    0x07, 0xE6}, {"RIGHTCOMMAND", 0x07, 0xE7},
        {"FORWARD",     0x0C, 0xB5}, {"REWIND",       0x0C, 0xB6}, {"FORWARD2",    0x0C, 0xB3}, {"REWIND2",      0x0C, 0xB4},
        {"EJECT",       0x0C, 0xB8}, {"SPOTLIGHT",    0x0C, 0x221}, {"BRIGHTUP",   0x0C, 0x6F}, {"BRIGHTDOWN",   0x0C, 0x70},
        {"SHOW_HIDE_KEYBOARD", 0x0C, 0x1AE},
    };
    for (size_t i = 0; i < sizeof(map)/sizeof(map[0]); i++)
        if (strcasecmp(name, map[i].n) == 0) { *page = map[i].p; *usage = map[i].u; return 1; }
    return 0;
}
#endif
