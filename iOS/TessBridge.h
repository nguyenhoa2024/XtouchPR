/* TessBridge.h: Tesseract 3.02 (third_party/tesseract) for image:ocr_text, image:tess_ocr and screen.ocr_text. The version, the language file and every setting are those that scripts of the original
   met: the same picture gives the same letters, boxes and confidences (docs/REPL-COMPAT-OCR.md). Built into the static library MocTesseract (project.yml). */
#ifndef MOC_TESS_BRIDGE_H
#define MOC_TESS_BRIDGE_H
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { int x, y, w, h; float confidence; int text; } MocTessSymbol;                 /* one letter; text: where it starts in `letters`; the confidence (0 to 100) is that of its word */
typedef struct { char *text, *letters; MocTessSymbol *symbols; int count; char reason[256]; } MocTessResult;
typedef struct {
    const char *dir;                                                        /* <dir>/tessdata/<language>.traineddata */
    const char *spare;                                                      /* folder with language files of our own, for names that `dir` does not have; may be NULL */
    const char *lang;                                                       /* "eng", "eng+chi_sim" */
    const char *white, *black;                                              /* letters to use or to avoid, NULL or "" = all */
    int (*stop)(void);                                                      /* not 0: give up; may be NULL */
} MocTessRequest;
enum { MOC_TESS_OK, MOC_TESS_NO_LANGUAGE, MOC_TESS_BAD_LANGUAGE, MOC_TESS_STOPPED, MOC_TESS_FAILED };      /* no such file; a file that is damaged or made for another version. With a reason, except for OK and STOPPED */
/* Pixels: four bytes each, colours multiplied by alpha. Any thread; one recognition at a time, others wait. Free the result in every case. */
int moc_tess_read(const unsigned char *rgba, int w, int h, const MocTessRequest *request, MocTessResult *out);
void moc_tess_free(MocTessResult *r);
/* The recognizer of the last language is kept for the next picture (4 MB for English, 80 for Chinese). This gives it back; nothing happens while a picture is being read. */
void moc_tess_release(void);
const char *moc_tess_version(void);
#ifdef __cplusplus
}
#endif
#endif
