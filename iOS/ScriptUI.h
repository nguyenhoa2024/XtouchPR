/* Windows of scripts live in a second process of this binary, because an application in the background cannot draw. This is the line between the two: a socket pair with frames of
   {length, serial, status} (three 32 bit words of the machine's byte order) and a text, JSON or a plain reason. See ScriptUI.c. */
#ifndef MOC_SCRIPT_UI_H
#define MOC_SCRIPT_UI_H
#include <stddef.h>
#include <stdint.h>
#define MOC_UI_ARGUMENT "--script-ui"
enum { MOC_UI_FD = 3 };                             /* the helper finds the line here */
/* Results of moc_ui_ask. */
enum { MOC_UI_OK = 0, MOC_UI_REFUSED,               /* the helper answered with a reason: *answer is that text */
       MOC_UI_NO_START, MOC_UI_GONE, MOC_UI_LATE, MOC_UI_STOPPED };

/* ---- application side, any thread ---- */
/* `seen`: messages the helper sends by itself, on a thread of their own, in order, before the answers sent after them. `hello` makes the first message for a new helper (malloc); it is up when
   it has answered. */
void moc_ui_setup(void (*seen)(const char *text, size_t n), char *(*hello)(void));
enum { MOC_UI_ONCE = 0,
       MOC_UI_AGAIN,                                /* when the helper ended before it answered, a new one is asked once: for messages that do not depend on earlier ones */
       MOC_UI_IF_UP };                              /* does not start a helper: MOC_UI_GONE when none runs */
/* Sends a message and waits for the answer. Starts the helper when none runs. seconds 0 = no limit. `stop` is asked every 100 ms. *answer: free(). */
int moc_ui_ask(const char *text, size_t n, double seconds, int how, int (*stop)(void *), void *ctx, char **answer, size_t *size);
int moc_ui_tell(const char *text, size_t n);        /* without an answer, only to a helper that runs. 0 = sent */
int moc_ui_pid(void);                               /* 0 = none */
void moc_ui_end(void);                              /* ends the helper now; its windows go with it */
void moc_ui_why(char *out, size_t cap);             /* why the last helper did not start or ended: its last step, signal, exception */

/* ---- helper side ---- */
/* Reads on a thread of its own. The process ends when the line closes or the application is gone. */
int moc_ui_serve(int fd, void (*message)(uint32_t serial, char *text, size_t n));       /* text: free() */
int moc_ui_answer(uint32_t serial, int refused, const char *text, size_t n);           /* serial 0: a message of its own */
void moc_ui_step(int number, const char *what);     /* the application keeps the last one, and the last note, for moc_ui_why */
void moc_ui_note(const char *what);
#endif
