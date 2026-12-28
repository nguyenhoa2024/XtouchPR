/* The matrix of image.cv and what lets roi and reshape show the pixels of the matrix they come from (seen on the original 2026-12-28: a value written into one is there in all of them, and the pixels
   live as long as one of them does).  The kernels all read rows without gaps, so a region that has gaps keeps a copy of its own; whoever writes into a matrix calls wrote(), which carries the bytes over.
   Files that only read matrices may go on with the first five fields. */
#ifndef MOC_IMAGE_CV_VIEW_H
#define MOC_IMAGE_CV_VIEW_H
#include <stddef.h>
#include <string.h>
typedef struct Mat { int rows, cols, ch, type; unsigned char *data; struct Pixels *in; struct Mat *next; size_t off, step; } Mat;      /* in: NULL as long as nothing is shared; off, step: bytes */
typedef struct Pixels { int users; size_t size; unsigned char *data; Mat *copies; } Pixels;                                           /* copies: the regions with gaps that are alive */
static inline size_t line_of(const Mat *m){ static const unsigned char S[7]={1,1,2,2,4,4,8}; return (size_t)m->cols*(size_t)m->ch*S[m->type]; }
static inline int gaps(const Mat *m){ return m->in && m->rows>1 && m->step!=line_of(m); }
static inline void copy_in(Mat *v){ size_t n=line_of(v); for(int y=0;y<v->rows;y++) memcpy(v->data+(size_t)y*n,v->in->data+v->off+(size_t)y*v->step,n); }
/* n bytes at `at` of m's data are new (one element, or n = 0: everything). */
static inline void wrote(Mat *m, size_t at, size_t n){
    Pixels *p=m->in; if(!p) return; size_t line=line_of(m);
    if(gaps(m)){ if(n) memcpy(p->data+m->off+at/line*m->step+at%line,m->data+at,n); else for(int y=0;y<m->rows;y++) memcpy(p->data+m->off+(size_t)y*m->step,m->data+(size_t)y*line,line); }
    for(Mat *v=p->copies;v;v=v->next) if(v!=m){ if(!n){ copy_in(v); continue; }
        size_t from=m->off+at/line*(m->rows>1?m->step:line)+at%line; if(from<v->off) continue; size_t d=from-v->off, y=d/v->step, x=d%v->step, l=line_of(v); if(y<(size_t)v->rows && x<l) memcpy(v->data+y*l+x,p->data+from,n); }
}
#endif
