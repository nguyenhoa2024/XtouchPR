/* UIKit in the helper process for windows (ScriptUIHelper.swift): an application object without an application. Main thread. See ScriptUIApp.c. */
#ifndef MOC_SCRIPT_UI_APP_H
#define MOC_SCRIPT_UI_APP_H
#include <stddef.h>
#include "ScriptUI.h"
#include "ScriptUITouch.h"
/* Brings UIKit up; every step is told to the application (moc_ui_step). `application`, `delegate`: Objective-C class names. `direct` hears touches the system sends to this process: raw place, and
   the context of the window they are for (0 = unknown). 0 = done, otherwise the number of the step, reason in `why`. Afterwards the caller runs its run loop. */
int moc_ui_app_start(const char *application, const char *delegate, void (*direct)(MocUiPoint raw, unsigned context), char *why, size_t cap);
/* The main loop of this process; does not return. */
void moc_ui_app_run(void) __attribute__((noreturn));
/* A finger for UIKit: `window` (UIWindow), place in it, `view` hit by the first touch (ignored later). All fingers that changed at once. 0 = delivered, 1 = UIKit has no event for touches. */
typedef struct { MocUiPoint at; void *window, *view; } MocUiFinger;
int moc_ui_app_touch(const MocUiFinger *fingers, int count);
extern int moc_ui_app_sending;                      /* not 0 while moc_ui_app_touch delivers: any other touch event comes from UIKit itself */
void moc_ui_app_forget(void *window);               /* the window closes: its fingers are cancelled */
/* A context of our own for the layer of a window UIKit gave none. Returns its number, 0 = not possible; *context goes to moc_ui_app_layer_end. */
unsigned moc_ui_app_layer(void *layer, int ignores_hits, void **context);
void moc_ui_app_layer_end(void *context);
void moc_ui_app_keyboards(void (*each)(void *window));       /* visible windows of UIKit that carry a keyboard (UIWindow) */
int moc_ui_app_orientation(void);                   /* of the application in front, UIInterfaceOrientation; 0 = unknown */
#endif
