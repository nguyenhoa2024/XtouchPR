// bridge.cpp: see iOS/TessBridge.h. C++98, as Tesseract 3.02 itself.
#include <errno.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <new>
#include <string>
#include "TessBridge.h"
#include "allheaders.h"
#include "baseapi.h"
#include "resultiterator.h"
#include "strngs.h"

static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static tesseract::TessBaseAPI *g_api;                                       // the kept recognizer and what it was made for
static std::string *g_key;
static bool g_loading;                                                      // an error now is one of the language file

static void drop(bool damaged) {                                            // after an error inside of Tesseract its lists may be half linked: better lose them than walk through them
    if (g_api && !damaged) delete g_api;
    g_api = NULL; delete g_key; g_key = NULL;
}
struct Lines { char *p; ~Lines() { delete[] p; } };                         // texts of Tesseract
struct Walk { tesseract::ResultIterator *it; ~Walk() { delete it; } };

static int fill(MocTessResult *out) {                                       // 0 = no memory
    Lines all = { g_api->GetUTF8Text() }; out->text = strdup(all.p ? all.p : ""); if (!out->text) return 0;
    std::string letters; int room = 0; Walk w = { g_api->GetIterator() }; if (!w.it) return 1;
    do {
        int l, t, r, b; if (!w.it->BoundingBox(tesseract::RIL_SYMBOL, &l, &t, &r, &b)) continue;
        Lines one = { w.it->GetUTF8Text(tesseract::RIL_SYMBOL) }; if (!one.p) continue;
        if (out->count == room) { room = room ? room * 2 : 64; void *n = realloc(out->symbols, room * sizeof *out->symbols); if (!n) return 0; out->symbols = (MocTessSymbol *)n; }
        if (!strcmp(one.p, " ")) one.p[0] = 0;                                // a blank that was read as a letter has no text, as observed
        MocTessSymbol *s = &out->symbols[out->count++]; s->x = l; s->y = t; s->w = r - l; s->h = b - t; s->confidence = w.it->Confidence(tesseract::RIL_SYMBOL); s->text = (int)letters.size();
        letters += one.p; letters += '\0';
    } while (w.it->Next(tesseract::RIL_SYMBOL));
    if (!(out->letters = (char *)malloc(letters.size() + 1))) return 0;
    memcpy(out->letters, letters.c_str(), letters.size() + 1); return 1;
}
// Size and time of every language file: a script that writes a better file under the same name gets the new one.
static std::string files(const std::string &dir, const char *lang) {
    std::string all; const char *p = lang;
    while (*p) {
        size_t n = strcspn(p, "+"); struct stat s; char t[80];
        if (n && *p != '~' && !stat((dir + std::string(p, n) + ".traineddata").c_str(), &s)) { snprintf(t, sizeof t, "\n%lld %lld %lld", (long long)s.st_size, (long long)s.st_mtime, (long long)s.st_ino); all += t; } else all += "\n";
        p += n; if (*p) p++;
    }
    return all;
}
static int answer(MocTessResult *out, int code, const char *why) { snprintf(out->reason, sizeof out->reason, "%s", why); return code; }
static int read(const unsigned char *rgba, int w, int h, const MocTessRequest *q, MocTessResult *out) {
    std::string dir = std::string(q->dir ? q->dir : "") + "/tessdata/", key = dir + '\n' + (q->spare ? q->spare : "") + '\n' + q->lang + files(dir, q->lang);
    if (g_api && *g_key != key) drop(false);
    if (!g_api) {
        g_api = new tesseract::TessBaseAPI; g_key = new std::string(key); g_api->SetVariable("debug_file", "/dev/null");
        g_loading = true; int bad = g_api->Init(dir.c_str(), q->lang); g_loading = false;
        if (bad) { drop(false); return answer(out, MOC_TESS_NO_LANGUAGE, strerror(errno ? errno : ENOENT)); }
    }
    g_api->ClearAdaptiveClassifier();                                       // every picture is read as if it were the first
    g_api->SetVariable("tessedit_char_whitelist", q->white ? q->white : ""); g_api->SetVariable("tessedit_char_blacklist", q->black ? q->black : "");
    g_api->SetImage(rgba, w, h, 4, w * 4);
    int bad = g_api->Recognize(NULL); if (tess_stopped()) { g_api->Clear(); return MOC_TESS_STOPPED; }
    int ok = bad || fill(out); g_api->Clear();
    return bad ? answer(out, MOC_TESS_FAILED, "Tesseract gave up") : ok ? MOC_TESS_OK : answer(out, MOC_TESS_FAILED, "out of memory");
}
extern "C" int moc_tess_read(const unsigned char *rgba, int w, int h, const MocTessRequest *q, MocTessResult *out) {
    memset(out, 0, sizeof *out); if (!rgba || w < 1 || h < 1 || !q || !q->lang) return answer(out, MOC_TESS_FAILED, "no picture");
    if (w > 32000 || h > 32000) return answer(out, MOC_TESS_FAILED, "a side of the picture is longer than 32000 points");        // coordinates have 16 bits
    pthread_mutex_lock(&g_lock); int rc; errno = 0; g_loading = false; tess_cancel = q->stop; tess_spare_dir = q->spare;
    try { rc = read(rgba, w, h, q, out); }
    catch (TessFatal &e) { drop(!e.sound); rc = tess_stopped() ? MOC_TESS_STOPPED : answer(out, g_loading ? MOC_TESS_BAD_LANGUAGE : MOC_TESS_FAILED, e.what); }
    catch (std::bad_alloc &) { drop(true); rc = answer(out, g_loading ? MOC_TESS_BAD_LANGUAGE : MOC_TESS_FAILED, "out of memory"); }
    catch (...) { drop(true); rc = answer(out, MOC_TESS_FAILED, "unknown error"); }
    tess_cancel = NULL; tess_spare_dir = NULL; pthread_mutex_unlock(&g_lock); return rc;
}
extern "C" void moc_tess_free(MocTessResult *r) { free(r->text); free(r->letters); free(r->symbols); r->text = r->letters = NULL; r->symbols = NULL; r->count = 0; }
extern "C" void moc_tess_release(void) { if (pthread_mutex_trylock(&g_lock)) return; drop(false); pthread_mutex_unlock(&g_lock); }
extern "C" const char *moc_tess_version(void) { return tesseract::TessBaseAPI::Version(); }
