/* std_regex.c: regular expressions of the built-in shell (grep, sed, awk, patterns, [[ =~ ]]). The dialect is GNU's (glibc regex as sed and grep use it, bytes as in the C locale) and the same on every
   system: regcomp of Apple's libc knows neither \+ \? \| \w \b nor back references in extended expressions.
   A pattern becomes an NFA. Without back references a DFA built on demand finds the leftmost longest match in linear time, then one walk along the NFA fills in the groups. Back references and
   Perl's syntax (grep -P: the usual part of it) are searched by backtracking with a limit of steps.
   N.shell_regex(pattern, extended, icase, newline, dialect, delimiter) -> function, number of groups | nil, message; dialect: nil sed, "grep", "perl".
   grep: the pattern can be several, one a line. With a delimiter ("\n" or "\0") the text is a block of records: a match never leaves its record, ^ and $ are its ends. "grepw", "grepx": whole words, whole
   records only; "perl", "perlw", "perlx" the same for Perl's syntax.
   The function: (text [, first [, how]]) -> first, last, group 1, … | nothing. how: 1 positions only; 2 true | false; 3 / 4 the last position of the shortest / longest match that begins exactly at first. */
#include "compat.h"
#include "std.h"
#include <ctype.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned char u8;
enum { SET, ANYSTART, ALT, OPEN, CLOSE, ASSERT, BACKREF, LOOK, KEEP, MATCH };                                      /* NFA nodes */
enum { A_EMPTY, A_SET, A_CAT, A_ALT, A_REPEAT, A_GROUP, A_ASSERT, A_BACKREF, A_LOOK, A_KEEP };                    /* syntax tree */
enum { BOL, EOL, BUF_START, BUF_END, WORD_EDGE, NOT_EDGE, WORD_START, WORD_END, BUF_LAST, NO_WORD_BEFORE, NO_WORD_AFTER };                       /* assertions */
enum { MAX_NODES = 200000, MAX_REPEAT = 32767, MAX_GROUPS = 32, MAX_STATES = 1000, HASH = 2003, MAX_STEPS = 20000000, MAX_DEPTH = 5000, MAX_BUILD = 4000000 };
typedef struct { u8 t, opt; int v, out, out2; } Node;                 /* v: set, group, assertion; ALT tries out first; opt: group inside an optional part, or a loop */
typedef struct { u8 t, lazy; int a, b, min, max, v; } Tree;
typedef struct { u8 bit[32]; } Set;
typedef struct { int at, n; u8 prev; } State;                         /* nodes[at … at+n): entry points before the empty moves are done; prev: what stood before */
typedef struct {
    State *state; int count, cap; int *nodes; int used, room; int *table; int *hash; int unanchored, turn;
} Dfa;
typedef struct {
    Node *node; int nodes, nodecap; Tree *tree; int trees, treecap; Set *set; int sets, setcap;
    int start, groups, loops; u8 icase, newline, backtrack, context, perl, grep, ere, block; int delim; u8 cls[256]; int classes;
    Dfa dfa[2]; int *stack, *mark, *list; int stamp;
    long work; lua_State *L;                                          /* steps since Stop was looked at, while a search runs */
    u8 first[256]; u8 empty;                                          /* bytes a match can begin with; empty: it can also be empty (or begin with an assertion) */
} Regex;
#define HAS(s, c) ((s)->bit[(c) >> 3] >> ((c) & 7) & 1)
#define ADD(s, c) ((s)->bit[(c) >> 3] |= (u8)(1 << ((c) & 7)))
#define WORD(c) (isalnum(c) || (c) == '_')

/* ---------- parser ---------- */
typedef struct { Regex *r; const u8 *s, *e, *from; const char *error; int depth, base, opened[MAX_GROUPS + 1], deep, built; } Parser;              /* base: groups of the patterns before this one */
enum { T_END, T_CHAR, T_ANY, T_BRACKET, T_OPEN, T_CLOSE, T_ALT, T_STAR, T_PLUS, T_OPTION, T_BRACE, T_ASSERT, T_CLASS, T_BACKREF, T_BAD };
typedef struct { int t, v, n; } Token;                                /* n: bytes */

static int grow(void **p, int *cap, int want, size_t size) {
    if (want <= *cap) return 1;
    int n = *cap ? *cap * 2 : 64; while (n < want) n *= 2;
    void *q = realloc(*p, (size_t)n * size); if (!q) return 0;
    *p = q; *cap = n; return 1;
}
static int tree(Parser *p, int t, int a, int b, int v) {
    Regex *r = p->r;
    if (r->trees >= MAX_NODES || !grow((void **)&r->tree, &r->treecap, r->trees + 1, sizeof(Tree))) { p->error = "Regular expression too big"; return 0; }
    r->tree[r->trees] = (Tree){(u8)t, 0, a, b, 0, 0, v}; return r->trees++;
}
static int add_set(Parser *p, const Set *s) {
    Regex *r = p->r;
    for (int i = 0; i < r->sets && i < 64; i++) if (!memcmp(&r->set[i], s, sizeof *s)) return i;
    if (!grow((void **)&r->set, &r->setcap, r->sets + 1, sizeof(Set))) { p->error = "Memory exhausted"; return 0; }
    r->set[r->sets] = *s; return r->sets++;
}
static int set_leaf(Parser *p, Set *s) {
    if (p->r->icase) for (int c = 'a'; c <= 'z'; c++) if (HAS(s, c) || HAS(s, c - 32)) { ADD(s, c); ADD(s, c - 32); }
    return tree(p, A_SET, 0, 0, add_set(p, s));
}
static int char_leaf(Parser *p, int c) { Set s = {{0}}; ADD(&s, c); return set_leaf(p, &s); }
static int in_class(const char *n, size_t len, int c) {               /* -1: no such class */
    static const struct { const char *name; int (*is)(int); } of[] = {{"alpha", isalpha}, {"digit", isdigit}, {"alnum", isalnum}, {"upper", isupper}, {"lower", islower}, {"space", isspace}, {"blank", isblank},
        {"punct", ispunct}, {"print", isprint}, {"graph", isgraph}, {"cntrl", iscntrl}, {"xdigit", isxdigit}};
    for (size_t i = 0; i < sizeof of / sizeof *of; i++) if (strlen(of[i].name) == len && !memcmp(of[i].name, n, len)) return c < 128 && of[i].is(c) != 0;
    return -1;
}
static void escape_class(Set *s, int k) {                             /* \w \W \s \S \d \D \h \H */
    for (int c = 0; c < 256; c++) {
        int yes = c < 128 && (tolower(k) == 'w' ? WORD(c) : tolower(k) == 's' ? isspace(c) : tolower(k) == 'd' ? isdigit(c) : c == ' ' || c == '\t');
        if (yes != (isupper(k) != 0)) ADD(s, c);
    }
}
static int perl_char(Parser *p, int *n) {                             /* after "\\" at p->s: a byte written as a letter or number, -1 = none */
    const u8 *s = p->s + 1; if (s >= p->e) return -1;
    static const char from[] = "nrtfae0", to[] = "\n\r\t\f\a\033";
    const char *k = strchr(from, *s); *n = 2;
    if (k && *s && *s != '0') return to[k - from];
    if (*s == '0') { int v = 0; while (*n < 5 && p->s + *n < p->e && p->s[*n] >= '0' && p->s[*n] <= '7') v = v * 8 + p->s[(*n)++] - '0'; return v & 255; }
    if (*s == 'x') { char h[3] = {0}; int k2 = 0; while (k2 < 2 && s + 1 + k2 < p->e && isxdigit(s[1 + k2])) { h[k2] = (char)s[1 + k2]; k2++; } *n = 2 + k2; return (int)strtol(h, NULL, 16); }
    return -1;
}
static Token peek(Parser *p, int start) {                             /* basic expressions: 1 = "^" is an anchor here, 2 = an operator is a plain character here */
    const u8 *s = p->s; const Regex *r = p->r; Token t = {T_CHAR, 0, 1};
    if (s >= p->e) { t.t = T_END; t.n = 0; return t; }
    int c = t.v = *s, ere = r->ere || r->perl;
    if (c == '\\') {
        if (s + 1 >= p->e) { t.t = T_BAD; return t; }
        c = t.v = s[1]; t.n = 2;
        if (r->perl) {
            int n, v = strchr("dDhH", c) ? -1 : perl_char(p, &n);
            if (v >= 0) { t.v = v; t.n = n; return t; }
            if (strchr("dDhHwWsS", c)) { t.t = T_CLASS; return t; }
            static const char k[] = "bBAzZ"; static const int a[] = {WORD_EDGE, NOT_EDGE, BUF_START, BUF_END, BUF_LAST};
            const char *q = strchr(k, c); if (q) { t.t = T_ASSERT; t.v = a[q - k]; return t; }
            if (c == 'K') { t.t = T_ASSERT; t.v = -1; return t; }
            if (c >= '1' && c <= '9') { t.t = T_BACKREF; t.v = c - '0'; }
            return t;
        }
        static const char k[] = "bB<>`'"; static const int a[] = {WORD_EDGE, NOT_EDGE, WORD_START, WORD_END, BUF_START, BUF_END};
        const char *q = c ? strchr(k, c) : NULL;
        if (q) { t.t = T_ASSERT; t.v = a[q - k]; }
        else if (strchr("wWsS", c)) t.t = T_CLASS;
        else if (c >= '1' && c <= '9') { t.t = T_BACKREF; t.v = c - '0'; }
        else if (!ere) switch (c) {
            case '(': t.t = T_OPEN; break; case ')': t.t = T_CLOSE; break; case '|': t.t = T_ALT; break;
            case '{': t.t = start & 2 && r->grep ? T_CHAR : T_BRACE; break;
            case '+': if (!(start & 2)) t.t = T_PLUS; break; case '?': if (!(start & 2)) t.t = T_OPTION; break; }
        return t;
    }
    switch (c) {
        case '.': t.t = T_ANY; break; case '[': t.t = T_BRACKET; break; case '*': if (ere || !(start & 2)) t.t = T_STAR; break;
        case '^': if (ere || start & 1) { t.t = T_ASSERT; t.v = BOL; } break;
        case '$':
            if (!ere && s + 1 < p->e && !(s + 2 < p->e && s[1] == '\\' && (s[2] == ')' || s[2] == '|'))) break;
            t.t = T_ASSERT; t.v = r->perl && !r->newline ? BUF_LAST : EOL; break;
        default: if (ere) switch (c) {
            case '(': t.t = T_OPEN; break; case ')': if (p->depth || !r->grep) t.t = T_CLOSE; break; case '|': t.t = T_ALT; break;
            case '+': t.t = T_PLUS; break; case '?': t.t = T_OPTION; break; case '{': t.t = T_BRACE; break; }
    }
    return t;
}
static int bracket(Parser *p) {                                       /* at "[" */
    static const char *const open = "Unmatched [, [^, [:, [., or [=";
    const u8 *s = p->s + 1, *e = p->e, *all = p->s; Set set = {{0}}; int invert = 0, first = 1, r = p->r->perl;
    if (s < e && *s == '^') { invert = 1; s++; }
    if (s >= e && !r) { p->error = "Invalid regular expression"; return 0; }
    for (;; first = 0) {
        if (s >= e) { p->error = r ? "missing terminating ] for character class" : open; return 0; }
        int c = *s, lo;
        if (c == ']' && !first) { s++; break; }
        if (c == '[' && s + 1 < e && (s[1] == ':' || (!r && (s[1] == '.' || s[1] == '=')))) {
            const u8 *q = s + 2; while (q + 1 < e && !(q[0] == s[1] && q[1] == ']')) q++;
            if (q + 1 >= e) { if (s[1] != ':') { p->error = open; return 0; } goto plain; }
            if (s[1] == ':') {
                size_t n = (size_t)(q - s - 2); const char *name = (const char *)s + 2;
                if (p->r->icase && n == 5 && (!memcmp(name, "upper", 5) || !memcmp(name, "lower", 5))) name = "alpha";
                for (int x = 0; x < 256; x++) { int k = in_class(name, n, x); if (k < 0) { p->error = r ? "unknown POSIX class name" : "Invalid character class name"; return 0; } if (k) ADD(&set, x); }
                s = q + 2; continue;
            }
            if (q - s != 3) { p->error = "Invalid collation character"; return 0; }
            lo = s[2]; s = q + 2;
        } else {
        plain:
            lo = c; s++;
            if (r && c == '\\' && s < e) {
                const u8 *keep = p->s; int n; p->s = s - 1; int v = perl_char(p, &n); p->s = keep;
                if (v >= 0) { lo = v; s += n - 1; } else if (strchr("dDwWsShH", *s)) { escape_class(&set, *s++); continue; } else lo = *s++;
            }
        }
        int hi = lo;
        if (s + 1 < e && *s == '-' && s[1] != ']') {
            s++; hi = *s++;
            if (hi == '[' && s < e && (*s == '.' || *s == '=')) { if (s + 3 >= e || s[2] != *s || s[3] != ']') { p->error = "Invalid collation character"; return 0; } hi = s[1]; s += 4; }
            else if (r && hi == '\\' && s < e) { const u8 *keep = p->s; int n; p->s = s - 1; int v = perl_char(p, &n); p->s = keep; if (v >= 0) { hi = v; s += n - 1; } else hi = *s++; }
            if (hi < lo) { p->error = r ? "range out of order in character class" : "Invalid range end"; return 0; }
        }
        for (int x = lo; x <= hi; x++) ADD(&set, x);
    }
    size_t n = (size_t)(s - all);                                     /* "[:space:]" alone is a mistake the GNU tools name */
    if (!r && n > 3 && all[1] == ':' && all[n - 2] == ':') { p->error = "character class syntax is [[:space:]], not [:space:]"; return 0; }
    p->s = s;
    if (p->r->icase) for (int c = 'a'; c <= 'z'; c++) if (HAS(&set, c) || HAS(&set, c - 32)) { ADD(&set, c); ADD(&set, c - 32); }
    if (invert) { for (int i = 0; i < 32; i++) set.bit[i] = (u8)~set.bit[i]; if (p->r->newline && !r) set.bit['\n' >> 3] &= (u8)~(1 << ('\n' & 7)); }
    return tree(p, A_SET, 0, 0, add_set(p, &set));
}
static int alternatives(Parser *p);
/* {n} {n,} {,m} {n,m} after the opening mark. 1 = read, 0 = not an interval (plain text for grep), an error otherwise. */
static int interval(Parser *p, int open, int *min, int *max) {
    const u8 *s = p->s + open, *e = p->e; Regex *r = p->r; long lo = -1, hi = -1; const char *bad = NULL;
    int close = r->ere || r->perl ? 1 : 2;
    if (s < e && isdigit(*s)) for (lo = 0; s < e && isdigit(*s); s++) if (lo <= MAX_REPEAT) lo = lo * 10 + *s - '0';
    if (s < e && *s == ',') { s++; if (s < e && isdigit(*s)) for (hi = 0; s < e && isdigit(*s); s++) if (hi <= MAX_REPEAT) hi = hi * 10 + *s - '0'; if (lo < 0) { if (r->perl) return 0; lo = 0; } }
    else hi = lo;
    if (close == 1 ? s >= e || *s != '}' : s + 1 >= e || *s != '\\' || s[1] != '}') bad = s >= e || (close == 2 && s + 1 >= e) ? "Unmatched \\{" : "Invalid content of \\{\\}";
    else if (lo < 0) bad = "Invalid content of \\{\\}";
    if (bad) { if (r->perl || (r->grep && r->ere)) return 0; p->error = bad; return 0; }
    if (hi >= 0 && hi < lo) { p->error = r->perl ? "numbers out of order in {} quantifier" : "Invalid content of \\{\\}"; return 0; }
    if (lo > MAX_REPEAT || hi > MAX_REPEAT) { p->error = "Regular expression too big"; return 0; }
    p->s = s + close; *min = (int)lo; *max = (int)hi; return 1;
}
static int group(Parser *p, int n) {                                  /* at the opening parenthesis of n bytes */
    Regex *r = p->r; int id = 0, look = 0; u8 icase = r->icase, newline = r->newline;
    p->s += n;
    if (r->perl && p->s + 1 < p->e && *p->s == '?') {
        const u8 *s = p->s + 1;
        if (*s == ':') p->s = s + 1;
        else if (*s == '=' || *s == '!') { look = *s == '=' ? 1 : 2; p->s = s + 1; }
        else if (*s == '<' && s + 1 < p->e && (s[1] == '=' || s[1] == '!')) { look = s[1] == '=' ? 3 : 4; p->s = s + 2; }
        else if (*s == '<' || (*s == 'P' && s + 1 < p->e && s[1] == '<')) { while (s < p->e && *s != '>') s++; if (s >= p->e) { p->error = "syntax error in subpattern name (missing terminator)"; return 0; } p->s = s + 1; id = -1; }
        else {
            int on = 1; for (; s < p->e && *s != ')' && *s != ':'; s++) if (*s == '-') on = 0; else if (*s == 'i') r->icase = (u8)on; else if (*s == 'm') r->newline = (u8)on; else if (*s != 's') { p->error = "unrecognized character after (? or (?-"; return 0; }
            if (s < p->e && *s == ')') { p->s = s + 1; return tree(p, A_EMPTY, 0, 0, 0); }        /* (?i): from here on */
            p->s = s + 1;
        }
    } else id = -1;
    if (id < 0) { id = ++r->groups; if (id <= MAX_GROUPS) p->opened[id] = 1; }
    if (++p->depth > 250) { p->error = "Regular expression too big"; return 0; }
    int a = alternatives(p);
    Token t = peek(p, 0); p->depth--;
    if (p->error) return 0;
    if (t.t != T_CLOSE) { p->error = r->perl ? "missing )" : "Unmatched ( or \\("; return 0; }
    p->s += t.n; r->icase = icase; r->newline = newline;
    if (id && id <= MAX_GROUPS) p->opened[id] = 2;
    if (look) { r->backtrack = 1; return tree(p, A_LOOK, a, 0, look); }
    return id ? tree(p, A_GROUP, a, 0, id) : a;
}
static int branch(Parser *p) {
    Regex *r = p->r; int all = -1, start = 3;
    for (;;) {
        Token t = peek(p, start); int a = 0, anchor = 0;
        if (t.t == T_END || t.t == T_ALT || (t.t == T_CLOSE && p->depth)) break;
        switch (t.t) {
            case T_CLOSE: p->error = r->perl ? "unmatched parentheses" : "Unmatched ) or \\)"; return 0;
            case T_BAD: p->error = r->perl ? "\\ at end of pattern" : "Trailing backslash"; return 0;
            case T_CHAR: p->s += t.n; a = char_leaf(p, t.v); break;
            case T_ANY: { Set s; memset(&s, 255, sizeof s); if (r->newline || r->perl) s.bit['\n' >> 3] &= (u8)~(1 << ('\n' & 7)); p->s++; a = tree(p, A_SET, 0, 0, add_set(p, &s)); break; }
            case T_BRACKET: a = bracket(p); break;
            case T_CLASS: { Set s = {{0}}; escape_class(&s, t.v); p->s += t.n; a = tree(p, A_SET, 0, 0, add_set(p, &s)); break; }
            case T_OPEN: a = group(p, t.n); break;
            case T_ASSERT: p->s += t.n; anchor = !r->grep && !r->perl; if (t.v < 0) { a = tree(p, A_KEEP, 0, 0, 0); r->backtrack = 1; } else { a = tree(p, A_ASSERT, 0, 0, t.v); r->context = 1; } break;
            case T_BACKREF:
                t.v += p->base;
                if (t.v > r->groups || t.v > MAX_GROUPS || p->opened[t.v] != 2) { p->error = r->perl ? "reference to non-existent subpattern" : "Invalid back reference"; return 0; }
                p->s += t.n; r->backtrack = 1; a = tree(p, A_BACKREF, 0, 0, t.v); break;
            default: {                                                /* an operator with nothing in front of it */
                if (r->perl && t.t != T_BRACE) { p->error = "nothing to repeat"; return 0; }
                if (r->perl) { p->s++; a = char_leaf(p, '{'); break; }
                if (r->grep) { p->s += t.n; a = tree(p, A_EMPTY, 0, 0, 0); break; }
                p->error = "Invalid preceding regular expression"; return 0;
            }
        }
        if (p->error) return 0;
        for (;;) {                                                    /* operators behind it */
            int after = r->tree[a].t == A_ASSERT && (anchor || r->tree[a].v == BOL) ? 2 : 0;              /* "^*": the star is a character */
            t = peek(p, after);
            int min = 0, max = -1;
            if (t.t == T_PLUS) min = 1; else if (t.t == T_OPTION) max = 1; else if (t.t != T_STAR && t.t != T_BRACE) break;
            if (anchor && r->tree[a].t == A_ASSERT) { p->error = "Invalid preceding regular expression"; return 0; }
            if (t.t == T_BRACE) { if (!interval(p, t.n, &min, &max)) { if (p->error) return 0; p->s += t.n; int b = char_leaf(p, '{'); all = all < 0 ? a : tree(p, A_CAT, all, a, 0); a = b; continue; } }
            else p->s += t.n;
            int b = tree(p, A_REPEAT, a, 0, 0); r->tree[b].min = min; r->tree[b].max = max; a = b;
            if (r->perl && p->s < p->e && *p->s == '?') { r->tree[b].lazy = 1; r->backtrack = 1; p->s++; }
            else if (r->perl && p->s < p->e && *p->s == '+') p->s++;
        }
        if (p->error) return 0;
        start = r->tree[a].t == A_ASSERT && (anchor || (start & 1 && r->tree[a].v == BOL)) ? 2 : 0; all = all < 0 ? a : tree(p, A_CAT, all, a, 0);
        if (p->error) return 0;
    }
    return all < 0 ? tree(p, A_EMPTY, 0, 0, 0) : all;
}
static int alternatives(Parser *p) {
    int a = branch(p);
    while (!p->error) { Token t = peek(p, 0); if (t.t != T_ALT) break; p->s += t.n; int b = branch(p); if (!p->error) a = tree(p, A_ALT, a, b, 0); }
    return a;
}

/* ---------- NFA, built from the end ---------- */
static int node(Parser *p, int t, int v, int out, int out2) {
    Regex *r = p->r;
    if (r->nodes >= MAX_NODES || !grow((void **)&r->node, &r->nodecap, r->nodes + 1, sizeof(Node))) { p->error = "Regular expression too big"; return 0; }
    r->node[r->nodes] = (Node){(u8)t, 0, v, out, out2}; return r->nodes++;
}
/* optional: the group is the body of an operator that allows none of it. copy: this is not the first copy {n,m} makes: there glibc forgets the mark of the groups inside, which shows in what they hold. */
static int build_one(Parser *p, Tree t, int a, int next, int optional, int copy);
static int build(Parser *p, int a, int next, int optional, int copy) {       /* operators behind operators nest as deep as the pattern is long, and x{n} of nothing makes no node: both have a limit */
    if (p->error) return next;
    if (p->deep >= MAX_DEPTH || ++p->built > MAX_BUILD) { p->error = "Regular expression too big"; return next; }
    p->deep++; next = build_one(p, p->r->tree[a], a, next, optional, copy); p->deep--; return next;
}
static int build_one(Parser *p, Tree t, int a, int next, int optional, int copy) {
    Regex *r = p->r;
    switch (t.t) {
        case A_SET: return node(p, SET, t.v, next, -1);
        case A_CAT: {                                                 /* long texts are left-deep: no recursion to the left */
            int right = a; while (r->tree[right].t == A_CAT) { next = build(p, r->tree[right].b, next, 0, copy); right = r->tree[right].a; }
            return build(p, right, next, 0, copy);
        }
        case A_ALT: {                                                 /* a list of alternatives (grep -f) is left-deep as well */
            int n = 0, k = 0, at = a; for (; r->tree[at].t == A_ALT; at = r->tree[at].a) n++;
            int *up = malloc((size_t)n * sizeof(int)); if (!up) { p->error = "Memory exhausted"; return next; }
            for (int i = a; k < n; i = r->tree[i].a) up[k++] = r->tree[i].b;
            int x = build(p, at, next, 0, copy); while (k && !p->error) { int y = build(p, up[--k], next, 0, copy); x = node(p, ALT, 0, x, y); }
            free(up); return x;
        }
        case A_GROUP: {
            int c = node(p, CLOSE, t.v, next, -1), x = build(p, t.a, c, 0, copy), o = node(p, OPEN, t.v, x, -1);
            if (!p->error) r->node[c].opt = (u8)optional;
            return o;
        }
        case A_ASSERT: return node(p, ASSERT, t.v, next, -1);
        case A_BACKREF: return node(p, BACKREF, t.v, next, -1);
        case A_KEEP: return node(p, KEEP, 0, next, -1);
        case A_LOOK: { int m = node(p, MATCH, 0, -1, -1), x = build(p, t.a, m, 0, copy); return node(p, LOOK, t.v, next, x); }
        case A_REPEAT: {
            if (t.max < 0) {                                          /* x{n,} = x…x x* */
                int s = node(p, ALT, 0, -1, next), x = build(p, t.a, s, !copy, copy || t.min);
                if (p->error) return next;
                r->node[s].out = x; r->node[s].opt = 1; r->node[s].v = r->loops++;
                if (t.lazy) { r->node[s].out = next; r->node[s].out2 = x; r->node[s].opt = 2; }
                next = s;
            } else if (r->perl) for (int k = t.max - t.min, end = next; k > 0 && !p->error; k--) {       /* (x(x(x)?)?)? */
                int x = build(p, t.a, next, 0, copy); next = t.lazy ? node(p, ALT, 0, end, x) : node(p, ALT, 0, x, end);
            } else for (int k = t.max - t.min, end = next, up = -1; k > 0 && !p->error; k--) {           /* ((x?x)?x)? as in glibc: the groups depend on it */
                int s = node(p, ALT, 0, -1, end), x = build(p, t.a, end, !copy && k == 1, copy || t.min || k > 1);
                if (p->error) return next;
                if (up >= 0) r->node[up].out = s; else next = s;
                r->node[s].out = x; up = s; end = x;
            }
            for (int k = t.min; k > 0 && !p->error; k--) next = build(p, t.a, next, 0, copy || k > 1);
            return next;
        }
    }
    return next;
}
static void classes(Regex *r) {                                       /* bytes no set tells apart share a column of the table */
    int n = 1; memset(r->cls, 0, sizeof r->cls);
    for (int i = -2; i < r->sets; i++) {
        int map[512], next = 0; for (int k = 0; k < 512; k++) map[k] = -1;
        for (int c = 0; c < 256; c++) {
            int in = i == -2 ? r->context && c < 128 && WORD(c) : i == -1 ? r->context && c == r->delim : HAS(&r->set[i], c), k = r->cls[c] * 2 + in;
            if (map[k] < 0) map[k] = next++;
            r->cls[c] = (u8)map[k];
        }
        n = next;
    }
    r->classes = n;
}

/* ---------- DFA ---------- */
enum { AT_START = 1, AFTER_NL = 2, AFTER_WORD = 4 };                  /* for "next": at the end, before a newline, before a word byte */
static int side(const Regex *r, int c) { return c == r->delim ? AFTER_NL : c < 128 && WORD(c) ? AFTER_WORD : 0; }
static int holds(const Regex *r, int k, int prev, int next) {
    int w = (prev & AFTER_WORD) != 0, x = (next & AFTER_WORD) != 0;
    switch (k) {
        case BOL: return (prev & AT_START) || (r->newline && (prev & AFTER_NL)); case EOL: return (next & AT_START) || (r->newline && (next & AFTER_NL));
        case BUF_START: return (prev & AT_START) || (r->block && (prev & AFTER_NL)); case BUF_END: case BUF_LAST: return (next & AT_START) || (r->block && (next & AFTER_NL));
        case NO_WORD_BEFORE: return !w; case NO_WORD_AFTER: return !x;
        case WORD_EDGE: return w != x; case NOT_EDGE: return w == x; case WORD_START: return !w && x; default: return w && !x;
    }
}
static void dfa_free(Dfa *d) { free(d->state); free(d->nodes); free(d->table); free(d->hash); int u = d->unanchored, n = d->turn; memset(d, 0, sizeof *d); d->unanchored = u; d->turn = n + 1; }
static int dfa_state(Regex *r, Dfa *d, const int *list, int n, int prev) {      /* the number of the state with these nodes, -1 = no memory */
    unsigned h = (unsigned)prev * 31u + (unsigned)n; for (int i = 0; i < n; i++) h = h * 1000003u ^ (unsigned)list[i];
    if (d->count >= MAX_STATES || d->used > 4000000) dfa_free(d);     /* too many: begin again */
    if (!d->hash && !(d->hash = calloc(HASH, sizeof(int)))) return -1;
    unsigned at = h % HASH;
    for (; d->hash[at]; at = (at + 1) % HASH) { State *s = &d->state[d->hash[at] - 1]; if (s->n == n && s->prev == prev && !memcmp(d->nodes + s->at, list, (size_t)n * sizeof(int))) return d->hash[at] - 1; }
    int row = r->classes + 1, cap = d->cap;
    if (!grow((void **)&d->state, &d->cap, d->count + 1, sizeof(State)) || !grow((void **)&d->nodes, &d->room, d->used + n + 1, sizeof(int))) return -1;
    if (d->cap != cap) { int *q = realloc(d->table, (size_t)d->cap * (size_t)row * sizeof(int)); if (!q) return -1; d->table = q; }
    memcpy(d->nodes + d->used, list, (size_t)n * sizeof(int));
    d->state[d->count] = (State){d->used, n, (u8)prev}; d->used += n;
    for (int i = 0; i < row; i++) d->table[d->count * row + i] = -1;
    d->hash[at] = ++d->count; return d->count - 1;
}
static int compare_int(const void *a, const void *b) { int x = *(const int *)a, y = *(const int *)b; return (x > y) - (x < y); }
static int dfa_step(Regex *r, Dfa *d, int from, int cls, int c) {     /* c: a byte of the class, -1 = the end. -> state * 2 + (a match ends before this byte), -2 = no memory */
    State s = d->state[from]; int top = 0, n = 0, hit = 0, next = c < 0 ? AT_START : r->context ? side(r, c) : 0, stamp = ++r->stamp, step = ++r->stamp, row = r->classes + 1;
    for (int i = 0; i < s.n; i++) { int x = d->nodes[s.at + i]; if (r->mark[x] < stamp) { r->mark[x] = stamp; r->stack[top++] = x; } }
#define PUSH(k) do { int k_ = (k); if (r->mark[k_] < stamp) { r->mark[k_] = stamp; r->stack[top++] = k_; } } while (0)
    int *entered = r->mark + r->nodes;                                /* second half: nodes of the next state */
    while (top) {
        const Node *x = &r->node[r->stack[--top]];
        switch (x->t) {
            case SET: if (c >= 0 && HAS(&r->set[x->v], c) && entered[x->out] < step) { entered[x->out] = step; r->list[n++] = x->out; } break;
            case ALT: PUSH(x->out); PUSH(x->out2); break;
            case ASSERT: if (holds(r, x->v, s.prev, next)) PUSH(x->out); break;
            case MATCH: hit = 1; break;
            default: PUSH(x->out);
        }
    }
    if (d->unanchored && c >= 0 && entered[r->start] < step) r->list[n++] = r->start;
    qsort(r->list, (size_t)n, sizeof(int), compare_int);
    int turn = d->turn, to = dfa_state(r, d, r->list, n, c < 0 || !r->context ? 0 : side(r, c));
    if (to < 0) return -2;
    if (d->turn == turn) d->table[from * row + cls] = to * 2 + hit;                  /* not when the table was begun again */
    return to * 2 + hit;
}
static int before(const Regex *r, const u8 *s, size_t at) { return !r->context ? 0 : at == 0 ? AT_START : side(r, s[at - 1]); }
static void working(Regex *r, long n) { if ((r->work += n) >= 30000000) { r->work = 0; moc_lua_poll(r->L); } }
/* Runs from `at`. how 0: does any match exist (unanchored), result: where one ends; 1: longest from here; 2: shortest from here. -1 = none, -2 = no memory */
static long run_dfa(Regex *r, Dfa *d, const u8 *s, size_t len, size_t at, int how) {
    int st = dfa_state(r, d, &r->start, 1, before(r, s, at)), row = r->classes + 1; long last = -1;
    if (st < 0) return -2;
    for (size_t i = at, seen = at;; i++) {
        if (i - seen >= 256) { working(r, 256); seen = i; }
        int c = i < len ? s[i] : -1, cls = c < 0 ? r->classes : r->cls[c], t = d->table[st * row + cls];
        if (t < 0) { working(r, r->nodes); if ((t = dfa_step(r, d, st, cls, c)) < 0) return -2; }
        if (t & 1) { last = (long)i; if (how != 1) return last; }
        if (c < 0) return last;
        st = t >> 1;
        if (!d->state[st].n) return last;
    }
}

/* ---------- groups ---------- */
typedef struct { long so, eo; } Span;
/* What glibc does at the end of a group: an empty turn of an optional group does not replace what the turn before has matched. */
static void at_group(const Node *x, Span *g, Span *old, long i, int groups) {
    if (x->v >= groups) return;
    if (x->t == OPEN) { g[x->v].so = i; g[x->v].eo = -1; return; }
    if (g[x->v].so < i) { g[x->v].eo = i; memcpy(old, g, sizeof(Span) * (size_t)groups); }
    else if (x->opt && old[x->v].so != -1) memcpy(g, old, sizeof(Span) * (size_t)groups);
    else g[x->v].eo = i;
}
/* The path of highest priority from `from` to `to`; first the nodes from which the end can be reached are found, backwards. */
static int walk(Regex *r, const u8 *s, size_t len, size_t from, size_t to, Span *g, int groups) {
    int words = (r->nodes + 31) / 32; size_t rows = to - from + 1;
    if (rows > ((size_t)1 << 26) / (size_t)words) return 0;
    unsigned *v = calloc(rows * (size_t)words, sizeof(unsigned)); int *rev = malloc(sizeof(int) * (size_t)(r->nodes * 3 + 1)), ok = 0;
    if (!v || !rev) { free(v); free(rev); return 0; }
    int *head = rev, *link = rev + r->nodes; for (int i = 0; i < r->nodes; i++) head[i] = -1;      /* reverse lists of the empty moves; link[2i], link[2i+1]: moves of node i */
    for (int i = 0; i < r->nodes; i++) { Node *x = &r->node[i]; if (x->t == SET || x->t == MATCH) continue; link[i * 2] = head[x->out]; head[x->out] = i * 2; if (x->t == ALT && x->out2 != x->out) { link[i * 2 + 1] = head[x->out2]; head[x->out2] = i * 2 + 1; } }
#define CAN(row, k) (v[(row) * (size_t)words + (size_t)((k) >> 5)] >> ((k) & 31) & 1u)
    long done = 0;
    for (size_t row = rows; row-- > 0;) {
        if ((done += r->nodes) >= 30000000) { done = 0; if (moc_host_should_stop && moc_host_should_stop()) { free(v); free(rev); return 0; } }
        size_t at = from + row; int top = 0, prev = before(r, s, at), next = at < len ? r->context ? side(r, s[at]) : 0 : AT_START;
        for (int i = 0; i < r->nodes; i++) { Node *x = &r->node[i]; if (x->t == MATCH ? at == to : x->t == SET && at < to && HAS(&r->set[x->v], s[at]) && CAN(row + 1, x->out)) { v[row * (size_t)words + (size_t)(i >> 5)] |= 1u << (i & 31); r->stack[top++] = i; } }
        while (top) for (int k = head[r->stack[--top]]; k >= 0;) { int i = k >> 1; k = link[k]; if (CAN(row, i) || (r->node[i].t == ASSERT && !holds(r, r->node[i].v, prev, next))) continue; v[row * (size_t)words + (size_t)(i >> 5)] |= 1u << (i & 31); r->stack[top++] = i; }
    }
    Span old[MAX_GROUPS + 1]; for (int i = 0; i < groups; i++) g[i].so = g[i].eo = old[i].so = old[i].eo = -1;
    size_t at = from; int cur = r->start, stamp = ++r->stamp;
    for (int idle = 0; idle < r->nodes * 4; idle++) {
        Node *x = &r->node[cur];
        if (x->t == MATCH) { ok = 1; break; }
        if (x->t == SET) { at++; cur = x->out; stamp = ++r->stamp; idle = 0; continue; }
        if (x->t == OPEN || x->t == CLOSE) at_group(x, g, old, (long)at, groups);
        r->mark[cur] = stamp;
        if (x->t == ALT) { int a = CAN(at - from, x->out) != 0, b = CAN(at - from, x->out2) != 0; cur = a && (!b || r->mark[x->out] != stamp) ? x->out : x->out2; if (!a && !b) break; }
        else cur = x->out;
    }
    free(v); free(rev); return ok;
}

/* ---------- backtracking: back references and Perl ---------- */
typedef struct { Regex *r; const u8 *s; size_t len; long steps; int size; } Search;
/* from node `cur` at `at`; longest: the longest of all matches, otherwise the first; end >= 0: it must end there. -> end or -1; -2 = given up. g holds the groups, g[0].so moves with \K. */
static long backtrack(Search *q, int cur, long at, Span *g, int longest, long end) {
    Regex *r = q->r; int groups = r->groups + 1 > MAX_GROUPS + 1 ? MAX_GROUPS + 1 : r->groups + 1; long best = -1;
    size_t spans = (size_t)groups * 2, size = 2 + spans * 2 + (size_t)r->loops; size_t top = 0, cap = size * 64;
    long *stack = malloc(cap * sizeof(long)), *now = malloc(size * sizeof(long)), *keep = malloc(size * sizeof(long));
    if (!stack || !now || !keep) { free(stack); free(now); free(keep); return -2; }
    Span *grp = (Span *)(void *)(now + 2), *old = grp + groups; long *loop = now + 2 + spans * 2;
    memcpy(grp, g, spans * sizeof(long)); memcpy(old, g, spans * sizeof(long)); for (int i = 0; i < r->loops; i++) loop[i] = -1;
    const long dear = (long)(size / 256);                             /* a step that copies much counts for more */
    for (;;) {
        Node *x = &r->node[cur]; int fail = 0;
        if (++q->steps > MAX_STEPS) { best = -2; break; }
        switch (x->t) {
            case SET: if ((size_t)at < q->len && HAS(&r->set[x->v], q->s[at])) { at++; cur = x->out; } else fail = 1; break;
            case ALT: {
                int first = x->out, second = x->out2;
                if (x->opt) { if (loop[x->v] == at) { cur = x->opt == 2 ? first : second; break; } loop[x->v] = at; }        /* a turn that matched nothing is the last one */
                if (top + size > cap) { long *n = cap * sizeof(long) > ((size_t)256 << 20) ? NULL : realloc(stack, cap * 2 * sizeof(long)); if (!n) { best = -2; goto out; } stack = n; cap *= 2; }
                now[0] = second; now[1] = at; memcpy(stack + top, now, size * sizeof(long)); top += size; q->steps += dear;
                cur = first; break;
            }
            case OPEN: case CLOSE: at_group(x, grp, old, at, groups); cur = x->out; break;
            case ASSERT: {
                int prev = at ? side(r, q->s[at - 1]) : AT_START, next = (size_t)at < q->len ? side(r, q->s[at]) : AT_START;
                if (holds(r, x->v, prev, next) || (x->v == BUF_LAST && !r->block && (size_t)at + 1 == q->len && q->s[at] == '\n')) cur = x->out; else fail = 1;
                break;
            }
            case BACKREF: {
                Span b = x->v < groups ? grp[x->v] : (Span){-1, -1}; long n = b.eo - b.so;
                if (b.so < 0 || b.eo < 0 || (size_t)(at + n) > q->len) { fail = 1; break; }
                for (long i = 0; i < n && !fail; i++) { int a = q->s[b.so + i], c = q->s[at + i]; if (a != c && !(r->icase && a < 128 && c < 128 && tolower(a) == tolower(c))) fail = 1; }
                if (!fail) { at += n; cur = x->out; }
                break;
            }
            case KEEP: grp[0].so = at; cur = x->out; break;
            case LOOK: {
                Span in[MAX_GROUPS + 1]; memcpy(in, grp, spans * sizeof(long)); long e = -1;
                if (x->v <= 2) e = backtrack(q, x->out2, at, in, 0, -1); else for (long b = at; b >= 0 && e == -1; b--) e = backtrack(q, x->out2, b, in, 0, at);
                if (e == -2) { best = -2; goto out; }
                if ((e >= 0) != (x->v & 1)) { fail = 1; break; }
                if (e >= 0) { long so = grp[0].so; memcpy(grp, in, spans * sizeof(long)); grp[0].so = so; }
                cur = x->out; break;
            }
            default:                                                  /* MATCH */
                if (end >= 0 && at != end) { fail = 1; break; }
                if (at > best) { best = at; memcpy(keep, now, size * sizeof(long)); }
                if (!longest || (size_t)at == q->len) goto out;
                fail = 1;
        }
        if (fail) { if (!top) break; top -= size; memcpy(now, stack + top, size * sizeof(long)); cur = (int)now[0]; at = now[1]; }
    }
out:
    if (best >= 0) memcpy(g, keep + 2, spans * sizeof(long));
    free(stack); free(now); free(keep); return best;
}

/* ---------- Lua ---------- */
static void regex_free(Regex *r) { free(r->node); free(r->tree); free(r->set); free(r->stack); free(r->mark); free(r->list); dfa_free(&r->dfa[0]); dfa_free(&r->dfa[1]); memset(r, 0, sizeof *r); }
static int regex_gc(lua_State *L) { regex_free(lua_touserdata(L, 1)); return 0; }
static int regex_find(lua_State *L) {
    Regex *r = lua_touserdata(L, lua_upvalueindex(1)); size_t len; const char *text = luaL_checklstring(L, 1, &len); const u8 *s = (const u8 *)text;
    lua_Integer init = luaL_optinteger(L, 2, 1), how = luaL_optinteger(L, 3, 0);
    int groups = (r->groups < MAX_GROUPS ? r->groups : MAX_GROUPS) + 1; Span g[MAX_GROUPS + 1]; long end = -1; size_t at = (size_t)(init - 1);
    if (init < 1 || at > len) { if (how == 2) { lua_pushboolean(L, 0); return 1; } return 0; }
    if (r->stamp > 0x7ffffff0) { memset(r->mark, 0, sizeof(int) * (size_t)r->nodes * 2); r->stamp = 0; }
    r->L = L;
    if (r->backtrack) {
        Search q = {r, s, len, 0, 0};
        for (; at <= len; at++) {
            if (how <= 2 && !r->empty && (at == len || !r->first[s[at]])) continue;
            for (int i = 0; i < groups; i++) g[i].so = g[i].eo = -1;
            g[0].so = (long)at; end = backtrack(&q, r->start, (long)at, g, !r->perl, -1);
            if (end != -1 || how > 2) break;
        }
        if (end == -2) return luaL_error(L, "regular expression: too many steps");
        if (end >= 0) { g[0].eo = end; if (r->perl) at = (size_t)g[0].so; }
    } else if (how > 2) end = run_dfa(r, &r->dfa[0], s, len, at, how == 4 ? 1 : 2);
    else {
        end = run_dfa(r, &r->dfa[1], s, len, at, 0);                  /* no match at all: known after one pass */
        if (end >= 0 && how != 2) for (size_t most = (size_t)end;; at++) {
            if (at > most) { end = -1; break; }
            if (!r->empty && (at == len || !r->first[s[at]])) continue;
            working(r, 64); end = run_dfa(r, &r->dfa[0], s, len, at, 1);
            if (end != -1) break;
        }
    }
    if (end == -2) return luaL_error(L, "regular expression: out of memory");
    if (how == 2) { lua_pushboolean(L, end >= 0); return 1; }
    if (end < 0) return 0;
    if (how > 2) { lua_pushinteger(L, end); return 1; }
    lua_pushinteger(L, (lua_Integer)at + 1); lua_pushinteger(L, end);
    if (how == 1) return 2;
    if (groups > 1 && !r->backtrack && !walk(r, s, len, at, (size_t)end, g, groups)) { moc_lua_poll(L); for (int i = 0; i < groups; i++) g[i].so = -1; }
    for (int i = 1; i < groups; i++) if (g[i].so < 0 || g[i].eo < 0) lua_pushliteral(L, ""); else lua_pushlstring(L, text + g[i].so, (size_t)(g[i].eo - g[i].so));
    return groups + 1;
}
int moc_std_regex(lua_State *L) {
    lua_settop(L, 6); size_t len; const char *pat = luaL_checklstring(L, 1, &len), *dialect = luaL_optstring(L, 5, "");
    Regex *r = lua_newuserdatauv(L, sizeof *r, 0); memset(r, 0, sizeof *r);
    if (luaL_newmetatable(L, "moc.shell.regex")) { lua_pushcfunction(L, regex_gc); lua_setfield(L, -2, "__gc"); }
    lua_setmetatable(L, -2);
    r->ere = (u8)lua_toboolean(L, 2); r->icase = (u8)lua_toboolean(L, 3); r->newline = (u8)lua_toboolean(L, 4); r->grep = *dialect == 'g'; r->perl = r->backtrack = *dialect == 'p'; r->dfa[1].unanchored = 1;
    u8 icase = r->icase, newline = r->newline;
    const char *delim = luaL_optlstring(L, 6, NULL, NULL);
    r->delim = delim ? *delim : '\n'; r->block = delim != NULL; if (delim) r->newline = newline = 1;
    int mode = *dialect && strlen(dialect) == 5 ? dialect[4] : 0;
    const u8 *from = (const u8 *)pat, *all = from + len; Parser p = {r, from, all, from, NULL, 0, 0, {0}}; int a = -1;
    for (;; from = p.e + 1) {                                         /* grep: each line is a pattern */
        p.s = p.from = from; p.e = r->grep || (r->perl && r->block) ? memchr(from, '\n', (size_t)(all - from)) : NULL; if (!p.e) p.e = all;
        p.base = r->groups; r->icase = icase; r->newline = newline;
        int b = alternatives(&p);
        if (!p.error && p.s < p.e) p.error = r->perl ? "unmatched parentheses" : "Unmatched ) or \\)";
        if (p.error) break;
        a = a < 0 ? b : tree(&p, A_ALT, a, b, 0);
        if (p.e == all) break;
    }
    if (!p.error && mode) {
        r->context = 1;
        a = tree(&p, A_CAT, tree(&p, A_CAT, tree(&p, A_ASSERT, 0, 0, mode == 'x' ? BOL : NO_WORD_BEFORE), a, 0), tree(&p, A_ASSERT, 0, 0, mode == 'x' ? EOL : NO_WORD_AFTER), 0);
    }
    if (r->block) for (int i = 0; i < r->sets; i++) r->set[i].bit[r->delim >> 3] &= (u8)~(1 << (r->delim & 7));
    r->icase = icase; r->newline = newline;
    if (!p.error) { int m = node(&p, MATCH, 0, -1, -1); r->start = build(&p, a, m, 0, 0); }
    if (!p.error) {
        size_t n = (size_t)r->nodes; r->stack = malloc(sizeof(int) * (n * 2 + 2)); r->list = malloc(sizeof(int) * (n + 2)); r->mark = calloc(n * 2 + 2, sizeof(int));
        if (!r->stack || !r->list || !r->mark) p.error = "Memory exhausted";
    }
    if (p.error) { lua_pushnil(L); lua_pushstring(L, p.error); return 2; }
    free(r->tree); r->tree = NULL; classes(r);
    int top = 0, stamp = ++r->stamp; r->stack[top++] = r->start; r->mark[r->start] = stamp;      /* what a match can begin with */
    while (top) {
        const Node *x = &r->node[r->stack[--top]];
        if (x->t == SET) { for (int c = 0; c < 256; c++) if (HAS(&r->set[x->v], c)) r->first[c] = 1; }
        else if (x->t == MATCH || x->t == ASSERT || x->t == BACKREF || x->t == LOOK || x->t == KEEP) r->empty = 1;
        else { PUSH(x->out); if (x->t == ALT) PUSH(x->out2); }
    }
    lua_pushcclosure(L, regex_find, 1); lua_pushinteger(L, r->groups); return 2;
}
