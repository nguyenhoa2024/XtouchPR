/*
** lmoc53.c - chunks compiled by Lua 5.3 (luac, string.dump; int 4, size_t 8, little endian). Part of XtouchPR, NOT an original Lua file.
**
** moc_undump53 (called by moc_undump, lmochook.c) reads such a chunk and builds the prototypes this core runs: every 5.3 instruction becomes one or a few 5.4 ones over the same
** registers, constants and upvalues. string.dump of the result is an ordinary chunk of ours.
**
** What string.dump of the original writes has the same header and the same instructions under other numbers: the block ADD..VARARG stands before the block LOADK..SELF. Seen in the
** recorded chunks (tests/compat/lua53_chunks.lua) for 18 of the 47 opcodes, at the ends and in the middle of both blocks; the others are taken to keep their places between them.
** Every function ends with RETURN, so the last instruction tells which numbers a chunk uses.
**
** The bytes come from files of the user and the VM checks nothing, so a function is checked before it is translated: indexes of registers, constants, upvalues and functions, jump
** targets, what follows a test, open results only right before the instruction that takes them. Four things need more than that:
**   - a numeric 'for' changes its three internal values without looking at their types: nothing in the loop may write or capture them and nothing may jump into the loop;
**   - SETLIST takes its register for a table: it must be what NEWTABLE left there, on every way that leads to the instruction;
**   - a register that was not written may hold what a function called before left there, also functions inside C libraries that take their arguments for granted: every register
**     must be written on all ways before it is read;
**   - a value on the stack of a called function must not be the open upvalue of somebody else: upvalues at or above a call are closed first. A compiler has closed them already, so
**     this changes nothing for real chunks, and the extra instruction is only made where some closure of the function captures a register that high.
** What fails is a "corrupted precompiled chunk"; the other words are those of Lua 5.3 as well.
*/
#define lmoc53_c
#define LUA_CORE

#include "lprefix.h"

#include <limits.h>
#include <string.h>

#include "lua.h"

#include "ldebug.h"
#include "ldo.h"
#include "lfunc.h"
#include "lgc.h"
#include "lmem.h"
#include "lobject.h"
#include "lopcodes.h"
#include "lstate.h"
#include "lstring.h"
#include "ltm.h"
#include "lundump.h"
#include "lvm.h"

/* The opcodes of 5.3, in their order */
enum { V_MOVE, V_LOADK, V_LOADKX, V_LOADBOOL, V_LOADNIL, V_GETUPVAL, V_GETTABUP, V_GETTABLE, V_SETTABUP, V_SETUPVAL, V_SETTABLE, V_NEWTABLE, V_SELF,
       V_ADD, V_SUB, V_MUL, V_MOD, V_POW, V_DIV, V_IDIV, V_BAND, V_BOR, V_BXOR, V_SHL, V_SHR, V_UNM, V_BNOT, V_NOT, V_LEN, V_CONCAT, V_JMP, V_EQ, V_LT, V_LE,
       V_TEST, V_TESTSET, V_CALL, V_TAILCALL, V_RETURN, V_FORLOOP, V_FORPREP, V_TFORCALL, V_TFORLOOP, V_SETLIST, V_CLOSURE, V_VARARG, V_EXTRAARG };
#define vOP(i)	cast_int((i) & 0x3f)
#define vA(i)	cast_int((i) >> 6 & 0xff)
#define vC(i)	cast_int((i) >> 14 & 0x1ff)
#define vB(i)	cast_int((i) >> 23 & 0x1ff)
#define vBx(i)	cast_int((i) >> 14)
#define vsBx(i)	(vBx(i) - 131071)
#define vAx(i)	cast_int((i) >> 6)
#define isK(x)	((x) & 0x100)
#define kOf(x)	((x) & 0xff)
#define isTest(op)	((op) >= V_EQ && (op) <= V_TESTSET)

/* Longest way of FORPREP, FORLOOP and TFORLOOP; tests build with a small one to see the detours taken for longer loops. */
#ifndef MOC53_FAR
#define MOC53_FAR	MAXARG_Bx
#endif

typedef struct {
  lua_State *L;
  const char *s, *end;  /* what is left of the chunk */
  const char *name;
  ptrdiff_t room;  /* stack slot of the userdata that holds the tables of the function in work */
  size_t cap;
  int turned;  /* the numbers of the original; -1: not known yet */
} Chunk;

typedef struct {
  Chunk *S;
  Proto *f;
  const char *code, *lines;  /* in the chunk, not aligned; lines NULL: stripped */
  int n;  /* number of 5.3 instructions */
  int *from, *back;  /* smallest source before, largest source after each instruction of the jumps that lead to it (INT_MAX, -1: none) */
  int *est, *map;  /* where each instruction starts in the new code: upper bound, final */
  int pass;  /* 0 fills 'est', 1 fills 'map', 2 writes */
  int pc, q;  /* instruction in work, next one of the new code */
  int regs, temps, top;  /* registers of the function, temporaries in use, registers with temporaries */
  int captured;  /* highest register a closure captures, -1: none */
  int line, since, nabs;  /* line information, see 'savelineinfo' in lcode.c */
} Fn;


static l_noret fail (Chunk *S, const char *why) {
  luaO_pushfstring(S->L, "%s: %s precompiled chunk", S->name, why);
  luaD_throw(S->L, LUA_ERRSYNTAX);
}

#define check(S,c)	((void)((c) || (fail(S, "corrupted"), 0)))

static const char *take (Chunk *S, size_t n) {
  const char *p = S->s;
  if (n > cast_sizet(S->end - p)) fail(S, "truncated");
  S->s += n;
  return p;
}

static int byte (Chunk *S) { return cast_uchar(*take(S, 1)); }

static int intAt (const char *p, int i) { int x; memcpy(&x, p + cast_sizet(i) * sizeof x, sizeof x); return x; }

static int natural (Chunk *S) {
  int x = intAt(take(S, sizeof(int)), 0);
  check(S, x >= 0);
  return x;
}

/* Number of items of at least 'size' bytes that follow: more than the chunk holds is an error before anything is allocated. */
static int count (Chunk *S, size_t size) {
  int n = natural(S);
  if (cast_sizet(n) > cast_sizet(S->end - S->s) / size) fail(S, "truncated");
  return n;
}

static TString *string (Chunk *S, Proto *f) {
  size_t n = cast_sizet(byte(S));
  TString *ts;
  if (n == 0xff) memcpy(&n, take(S, sizeof n), sizeof n);
  if (n == 0) return NULL;
  ts = luaS_newlstr(S->L, take(S, n - 1), n - 1);
  luaC_objbarrier(S->L, f, ts);
  return ts;
}

/* Opcode of the original -> of 5.3 */
#define unturn(op)	((op) == V_MOVE || (op) >= V_EXTRAARG ? (op) : (op) <= V_VARARG - V_SELF ? (op) + V_SELF : (op) - (V_VARARG - V_SELF))

static Instruction at (const Fn *F, int pc) {
  Instruction i;
  memcpy(&i, F->code + cast_sizet(pc) * sizeof i, sizeof i);
  return F->S->turned ? (i & ~cast(Instruction, 0x3f)) | cast(Instruction, unturn(vOP(i))) : i;
}

/* Where instruction 'pc' may continue other than after itself; may lie outside of the code before the check. FORPREP leaves the loop here, as in 5.4. */
#define NOWHERE		INT_MIN
static int dest (const Fn *F, int pc) {
  Instruction i = at(F, pc);
  switch (vOP(i)) {
    case V_JMP: case V_FORLOOP: case V_TFORLOOP: return pc + 1 + vsBx(i);
    case V_FORPREP: return pc + 2 + vsBx(i);
    case V_LOADBOOL: return vC(i) ? pc + 2 : NOWHERE;
    default: return isTest(vOP(i)) ? pc + 2 : NOWHERE;
  }
}

static int followed (const Fn *F, int pc, int op) { return pc + 1 < F->n && vOP(at(F, pc + 1)) == op; }

/* Instruction whose results reach up to 'top' */
static int isOpen (Instruction i) { return (vOP(i) == V_CALL && vC(i) == 0) || (vOP(i) == V_VARARG && vB(i) == 0) || vOP(i) == V_TAILCALL; }
static int takesOpen (Instruction i) { int op = vOP(i); return vB(i) == 0 && (op == V_CALL || op == V_TAILCALL || op == V_RETURN || op == V_SETLIST); }


/*
** {======================================================
** Check
** =======================================================
*/

static void findJumps (Fn *F) {
  Chunk *S = F->S;
  int pc;
  for (pc = 0; pc < F->n; pc++) { F->from[pc] = INT_MAX; F->back[pc] = -1; }
  for (pc = 0; pc < F->n; pc++) {
    Instruction i = at(F, pc);
    int op = vOP(i), to = dest(F, pc);
    check(S, op < V_EXTRAARG);
    if (isTest(op)) check(S, followed(F, pc, V_JMP));
    else if (op == V_FORPREP) {
      int loop = to - 1;
      check(S, loop > pc && loop < F->n && vOP(at(F, loop)) == V_FORLOOP && vA(at(F, loop)) == vA(i) && dest(F, loop) == pc + 1);
    }
    else if (op == V_TFORCALL) check(S, followed(F, pc, V_TFORLOOP) && vA(at(F, pc + 1)) == vA(i) + 2);
    else if (op == V_TFORLOOP) check(S, pc > 0 && vOP(at(F, pc - 1)) == V_TFORCALL);
    if (to != NOWHERE) {
      check(S, to >= 0 && to < F->n);
      if (to > pc) { if (pc < F->from[to]) F->from[to] = pc; }
      else if (pc > F->back[to]) F->back[to] = pc;
    }
    if (op == V_LOADKX || (op == V_SETLIST && vC(i) == 0)) { check(S, followed(F, pc, V_EXTRAARG)); pc++; }
  }
  check(S, F->n > 0 && vOP(at(F, F->n - 1)) == V_RETURN);
}

/* What is known at a point of the code whatever way led there: registers that hold a value of this call, and tables that NEWTABLE made */
typedef struct { l_uint32 set[8], table[8]; } State;

typedef struct {
  Fn *F;
  State *at;  /* for each instruction that jumps lead to; its number is in 'est' for now */
  State now;
  int strict;  /* last round: the states are final */
  int again;
  lu_byte guard[256];  /* registers that belong to the numeric loops around */
} Regs;

static void reads (Regs *R, int first, int last) {
  check(R->F->S, last < R->F->regs);
  if (R->strict) for (; first <= last; first++) check(R->F->S, R->now.set[first >> 5] >> (first & 31) & 1);
}

static void writes (Regs *R, int first, int last) {
  check(R->F->S, last < R->F->regs);
  for (; first <= last; first++) {
    check(R->F->S, !R->guard[first]);
    R->now.set[first >> 5] |= 1u << (first & 31);
    R->now.table[first >> 5] &= ~(1u << (first & 31));
  }
}

/* The registers from 'first' on have been the stack of somebody else, or were not written on this way, or were above the top when the collector could run, which clears them. */
static void loses (Regs *R, int first) {
  for (; first < R->F->regs; first++) {
    check(R->F->S, !R->guard[first]);
    R->now.set[first >> 5] &= ~(1u << (first & 31));
    R->now.table[first >> 5] &= ~(1u << (first & 31));
  }
}

static void flows (Regs *R, int to) {
  State *s = &R->at[R->F->est[to]];
  int w;
  for (w = 0; w < 8; w++) {
    l_uint32 set = s->set[w] & R->now.set[w], table = s->table[w] & R->now.table[w];
    if ((set != s->set[w] || table != s->table[w]) && to <= R->F->pc) R->again = 1;
    s->set[w] = set; s->table[w] = table;
  }
}

#define rk(x)	(isK(x) ? check(S, kOf(x) < f->sizek) : reads(R, x, x))

static void checkRound (Regs *R) {
  Fn *F = R->F;
  Chunk *S = F->S;
  const Proto *f = F->f;
  struct { int prep, loop, a; } loops[86];  /* each one owns three registers */
  int pc, r, nloops = 0, open = -1, falls = 1, regs = F->regs;
  memset(R->guard, 0, sizeof R->guard);
  memset(&R->now, 0, sizeof R->now);
  writes(R, 0, f->numparams - 1);
  for (pc = 0; pc < F->n; pc++) {
    Instruction i = at(F, pc);
    int op = vOP(i), a = vA(i), b = vB(i), c = vC(i), to = dest(F, pc), target = F->est[pc] >= 0, last;
    F->pc = pc;
    if (target) {
      if (nloops) check(S, F->from[pc] > loops[nloops - 1].prep && F->back[pc] <= loops[nloops - 1].loop);
      if (falls) { F->pc = pc - 1; flows(R, pc); F->pc = pc; }
      R->now = R->at[F->est[pc]];
    }
    else if (!falls) memset(&R->now, 0xff, sizeof R->now);  /* nothing gets here */
    falls = 1;
    check(S, takesOpen(i) ? !target && open >= a + (op != V_RETURN) : open == -1);
    last = takesOpen(i) ? open - 1 : a + b - 1;  /* of the values that CALL, TAILCALL take */
    open = isOpen(i) ? a : -1;
    switch (op) {
      case V_MOVE: case V_UNM: case V_BNOT: case V_NOT: case V_LEN: reads(R, b, b); writes(R, a, a); break;
      case V_LOADK: check(S, vBx(i) < f->sizek); writes(R, a, a); break;
      case V_LOADKX: check(S, vAx(at(F, ++pc)) < f->sizek && F->est[pc] < 0); writes(R, a, a); break;
      case V_LOADBOOL: writes(R, a, a); falls = !c; break;
      case V_LOADNIL: writes(R, a, a + b); break;
      case V_GETUPVAL: check(S, b < f->sizeupvalues); writes(R, a, a); break;
      case V_GETTABUP: check(S, b < f->sizeupvalues); rk(c); writes(R, a, a); break;
      case V_GETTABLE: reads(R, b, b); rk(c); writes(R, a, a); break;
      case V_SETTABUP: check(S, a < f->sizeupvalues); rk(b); rk(c); break;
      case V_SETUPVAL: check(S, b < f->sizeupvalues); reads(R, a, a); break;
      case V_SETTABLE: reads(R, a, a); rk(b); rk(c); break;
      case V_NEWTABLE: loses(R, a + 1); writes(R, a, a); R->now.table[a >> 5] |= 1u << (a & 31); break;
      case V_SELF: reads(R, b, b); rk(c); writes(R, a, a + 1); break;
      case V_CONCAT: check(S, b < c); reads(R, b, c); loses(R, b); writes(R, a, a); break;
      case V_JMP: check(S, a <= regs); falls = 0; break;
      case V_EQ: case V_LT: case V_LE: check(S, a <= 1); rk(b); rk(c); break;
      case V_TEST: reads(R, a, a); break;
      case V_TESTSET: reads(R, b, b); flows(R, to); writes(R, a, a); to = NOWHERE; break;
      case V_CALL: check(S, c < 256); reads(R, a, last); loses(R, a); if (c) writes(R, a, a + c - 2); break;
      case V_TAILCALL:
        check(S, c == 0 && followed(F, pc, V_RETURN) && vA(at(F, pc + 1)) == a && vB(at(F, pc + 1)) == 0);
        reads(R, a, last);
        break;
      case V_RETURN: check(S, b < 256 && a <= regs); reads(R, a, b ? last - 1 : last); falls = 0; break;
      case V_FORPREP:
        check(S, nloops == 0 || to <= loops[nloops - 1].loop);
        reads(R, a, a + 2);
        writes(R, a, a + 2);
        flows(R, to);
        to = NOWHERE;
        writes(R, a + 3, a + 3);
        loops[nloops].prep = pc; loops[nloops].loop = dest(F, pc) - 1; loops[nloops++].a = a;
        for (r = 0; r < 3; r++) R->guard[a + r] = 1;
        break;
      case V_FORLOOP:
        check(S, nloops && loops[nloops - 1].loop == pc);
        for (r = 0, nloops--; r < 3; r++) R->guard[a + r] = 0;
        writes(R, a + 3, a + 3);
        break;
      case V_TFORCALL: check(S, c >= 1 && a + 5 < regs); reads(R, a, a + 2); loses(R, a + 3); writes(R, a + 3, a + 2 + c); break;
      case V_TFORLOOP: check(S, !target); writes(R, a, a); flows(R, to); to = NOWHERE; loses(R, a + 1); break;  /* the results are elsewhere when the loop ends, see 'genericLoop' */
      case V_SETLIST:
        check(S, R->now.table[a >> 5] >> (a & 31) & 1);
        reads(R, a, b ? a + b : last);
        if (c == 0) { check(S, F->est[++pc] < 0); c = vAx(at(F, pc)); }
        check(S, c >= 1 && c - 1 <= pc);  /* 50 items each: no more than the code can have made */
        break;
      case V_CLOSURE: {
        const Proto *p;
        check(S, vBx(i) < f->sizep);
        p = f->p[vBx(i)];
        for (r = 0; r < p->sizeupvalues; r++)
          if (p->upvalues[r].instack) {
            int x = p->upvalues[r].idx;
            check(S, x <= a && !R->guard[x]);
            if (x < a) reads(R, x, x);  /* a local function may refer to itself */
            R->now.table[x >> 5] &= ~(1u << (x & 31));
          }
        loses(R, a + 1);
        writes(R, a, a);
        break;
      }
      case V_VARARG:
        check(S, f->is_vararg && b < 256 && a < regs);
        if (b) writes(R, a, a + b - 2); else loses(R, a);
        break;
      default: rk(b); rk(c); writes(R, a, a); break;  /* arithmetic */
    }
    if (to != NOWHERE) flows(R, to);
  }
}

static void checkCode (Fn *F, State *states) {
  Regs R;
  int pc, n = 0, rounds;
  for (pc = 0; pc < F->n; pc++) F->est[pc] = F->from[pc] != INT_MAX || F->back[pc] != -1 ? n++ : -1;
  R.F = F; R.at = states; R.strict = 0;
  memset(states, 0xff, cast_sizet(n) * sizeof *states);
  for (rounds = 0; !R.strict; ) {  /* one more for each level of loops */
    R.again = 0;
    checkRound(&R);
    check(F->S, ++rounds < 500);
    if (!R.again) { R.strict = 1; checkRound(&R); }
  }
}

/* }====================================================== */


/*
** {======================================================
** Translation. Runs three times: the first run takes the long form of every loop and so finds how far apart things can be at most, the second one with
** the forms chosen finds the final places, the third one writes.
** =======================================================
*/

static int put (Fn *F, Instruction i) {
  if (F->q >= OFFSET_sJ) fail(F->S, "function too long in");
  if (F->pass > 0 && F->lines) {
    int line = intAt(F->lines, F->pc), delta = line - F->line;
    if (delta >= 0x80 || delta <= -0x80 || F->since++ >= MAXIWTHABS) {
      if (F->pass == 2) { F->f->abslineinfo[F->nabs].pc = F->q; F->f->abslineinfo[F->nabs].line = line; }
      F->nabs++;
      delta = ABSLINEINFO;
      F->since = 1;
    }
    if (F->pass == 2) F->f->lineinfo[F->q] = cast(ls_byte, delta);
    F->line = line;
  }
  if (F->pass == 2) F->f->code[F->q] = i;
  return F->q++;
}

/* Instruction 'pc' of 5.3 starts here. */
static void place (Fn *F, int pc) { if (F->pass < 2) (F->pass == 0 ? F->est : F->map)[pc] = F->q; }

#define abc(F,o,a,b,c,k)	put(F, CREATE_ABCk(o, a, b, c, (k) != 0))

static void abx (Fn *F, OpCode o, int a, int x) {
  if (F->pass == 2 && (x < 0 || x > MAXARG_Bx)) fail(F->S, "function too long in");
  put(F, CREATE_ABx(o, a, x & MAXARG_Bx));
}

static void jump (Fn *F, int to) {
  int by = F->pass == 2 ? to - (F->q + 1) : 0;
  put(F, CREATE_sJ(OP_JMP, cast_uint(by + OFFSET_sJ), 0));
}

static int temporary (Fn *F) {
  int r = F->regs + F->temps++;
  if (r + 1 > F->top) {
    if (r + 1 > MAXARG_A) fail(F->S, "function or expression needs too many registers in");
    F->top = r + 1;
  }
  return r;
}

static void loadk (Fn *F, int a, int k) {
  if (k <= MAXARG_Bx) abx(F, OP_LOADK, a, k);
  else { abc(F, OP_LOADKX, a, 0, 0, 0); put(F, CREATE_Ax(OP_EXTRAARG, k)); }
}

/* Register with the value of an RK operand */
static int inReg (Fn *F, int x) {
  int r;
  if (!isK(x)) return x;
  loadk(F, r = temporary(F), kOf(x));
  return r;
}

static const TValue *constant (const Fn *F, int x) { return isK(x) ? &F->f->k[kOf(x)] : NULL; }
static int isName (const TValue *k) { return k && ttisshrstring(k); }
static int isIndex (const TValue *k) { return k && ttisinteger(k) && l_castS2U(ivalue(k)) <= MAXARG_C; }
static int isSmall (const TValue *k, int *im, int *isfloat) {
  lua_Integer i;
  if (k == NULL) return 0;
  *isfloat = ttisfloat(k);
  if (ttisinteger(k)) i = ivalue(k);
  else if (!*isfloat || !luaV_flttointeger(fltvalue(k), &i, F2Ieq)) return 0;
  if (l_castS2U(i) + OFFSET_sC > MAXARG_C) return 0;
  *im = int2sC(cast_int(i));
  return 1;
}

static void getIndexed (Fn *F, int a, int t, int key) {
  const TValue *k = constant(F, key);
  if (isName(k)) abc(F, OP_GETFIELD, a, t, kOf(key), 0);
  else if (isIndex(k)) abc(F, OP_GETI, a, t, cast_int(ivalue(k)), 0);
  else { key = inReg(F, key); abc(F, OP_GETTABLE, a, t, key, 0); }
}

static void setIndexed (Fn *F, int t, int key, int v) {
  const TValue *k = constant(F, key);
  if (isName(k)) abc(F, OP_SETFIELD, t, kOf(key), kOf(v), isK(v));
  else if (isIndex(k)) abc(F, OP_SETI, t, cast_int(ivalue(k)), kOf(v), isK(v));
  else { key = inReg(F, key); abc(F, OP_SETTABLE, t, key, kOf(v), isK(v)); }
}

/* Is the register, read by instruction 'pc', surely the string constant loaded right before? (SELF with constants past the 256th) */
static int justLoadedString (const Fn *F, int pc, int r) {
  Instruction i;
  int k;
  if (pc == 0 || F->from[pc] != INT_MAX || F->back[pc] != -1) return 0;
  i = at(F, pc - 1);
  if (vOP(i) == V_LOADK) k = vBx(i);
  else if (vOP(i) == V_EXTRAARG && vOP(at(F, pc - 2)) == V_LOADKX) { k = vAx(i); i = at(F, pc - 2); }
  else return 0;
  return vA(i) == r && ttisstring(&F->f->k[k]);
}

static void self (Fn *F, int a, int b, int c) {
  const TValue *k = constant(F, c);
  if (k ? ttisstring(k) : c != a + 1 && justLoadedString(F, F->pc, c)) abc(F, OP_SELF, a, b, kOf(c), isK(c));
  else { abc(F, OP_MOVE, a + 1, b, 0, 0); getIndexed(F, a, b, c); }
}

static void arithmetic (Fn *F, int op, int a, int b, int c) {
  const TValue *kb = constant(F, b), *kc = constant(F, c);
  int tm = op + TM_ADD, flip = kb && !kc && (op == 0 || op == 2 || (op >= 7 && op <= 9));  /* + * & | ~ take their operands in any order */
  if (flip) { int x = b; b = c; c = x; kc = kb; }
  else b = inReg(F, b);
  if (kc && op < 10 && (op < 7 ? ttisnumber(kc) : ttisinteger(kc))) {
    abc(F, cast(OpCode, OP_ADDK + op), a, b, kOf(c), 0);
    abc(F, OP_MMBINK, b, kOf(c), tm, flip);
  }
  else {
    int r = inReg(F, c);
    if (flip) { c = b; b = r; } else c = r;
    abc(F, cast(OpCode, OP_ADD + op), a, b, c, 0);
    abc(F, OP_MMBIN, b, c, tm, 0);
  }
}

static void compare (Fn *F, int op, int cond, int b, int c) {
  int im, isfloat;
  if (op == V_EQ) {
    if (!isK(b) && !isK(c)) abc(F, OP_EQ, b, c, 0, cond);
    else {
      if (!isK(c)) { int x = b; b = c; c = x; }
      b = inReg(F, b);
      abc(F, OP_EQK, b, kOf(c), 0, cond);
    }
  }
  else if (isSmall(constant(F, c), &im, &isfloat)) { b = inReg(F, b); abc(F, op == V_LT ? OP_LTI : OP_LEI, b, im, isfloat, cond); }
  else if (isSmall(constant(F, b), &im, &isfloat)) { c = inReg(F, c); abc(F, op == V_LT ? OP_GTI : OP_GEI, c, im, isfloat, cond); }
  else { b = inReg(F, b); c = inReg(F, c); abc(F, op == V_LT ? OP_LT : OP_LE, b, c, 0, cond); }
}

static int fb2int (int x) { int e = x >> 3; return e == 0 ? x : e < 28 ? ((x & 7) + 8) << (e - 1) : INT_MAX; }

static void newTable (Fn *F, int a, int b, int c) {
  int array = fb2int(b), hash = fb2int(c);  /* the exact numbers matter for '#'; larger ones than the code can fill do not come from a compiler */
  if (array / 64 > F->n) array = F->n;
  if (hash / 2 > F->n + 8) hash = F->n;
  abc(F, OP_NEWTABLE, a, hash ? luaO_ceillog2(cast_uint(hash)) + 1 : 0, array % (MAXARG_C + 1), array > MAXARG_C);
  put(F, CREATE_Ax(OP_EXTRAARG, array / (MAXARG_C + 1)));
}

/* Before what makes 'a' the top of the stack: no upvalue is open there or above, as the core expects */
static void closeFrom (Fn *F, int a) { if (F->captured >= a) abc(F, OP_CLOSE, a, 0, 0, 0); }

/* Nothing may stand between open results and what takes them: the first instruction of such a chain closes for all of it. */
static void closeForChain (Fn *F, int pc) {
  Instruction i = at(F, pc);
  int a = vA(i);
  if (F->captured < 0 || takesOpen(i)) return;
  while (isOpen(i) && vOP(i) != V_TAILCALL) {
    i = at(F, ++pc);
    if (vA(i) < a) a = vA(i);
  }
  closeFrom(F, a);
}

static int isFar (const Fn *F, int first, int after, int extra) { return F->pass == 0 || F->est[after] - F->est[first] + extra > MOC53_FAR; }

/* Generic loops: the results of the iterator are one register higher in 5.4 and are moved to the variables before the body. A compiler puts 'JMP to TFORCALL' before the body, and
   nothing but TFORLOOP gets from there to the first instruction 'body', so the moves can stand between the two. 'loop': TFORCALL. */
static int movesAtBody (const Fn *F, int body, int loop) {
  return body > 0 && vOP(at(F, body - 1)) == V_JMP && vA(at(F, body - 1)) == 0 && dest(F, body - 1) == loop && dest(F, loop + 1) == body &&
         !(body > 1 && dest(F, body - 2) == body) && !isFar(F, body, loop + 2, vC(at(F, loop)));
}

static void moveResults (Fn *F, int loop) {
  int a = vA(at(F, loop)), j;
  for (j = 0; j < vC(at(F, loop)); j++) abc(F, OP_MOVE, a + 3 + j, a + 4 + j, 0, 0);
}

static void genericLoop (Fn *F, int pc) {
  int a = vA(at(F, pc)), c = vC(at(F, pc)), body = dest(F, pc + 1), start;
  if (F->top < a + 7) F->top = a + 7;
  if (F->top < a + 4 + c) F->top = a + 4 + c;
  if (F->top > MAXARG_A) fail(F->S, "function or expression needs too many registers in");
  if (movesAtBody(F, body, pc)) { closeFrom(F, a + 3); start = F->map[body] - c; }
  else {
    jump(F, F->q + 1 + c + 1);
    start = F->q;
    moveResults(F, pc);
    jump(F, F->map[body]);
    closeFrom(F, a + 3);
  }
  abc(F, OP_TFORCALL, a, 0, c, 0);
  place(F, ++F->pc);
  abx(F, OP_TFORLOOP, a, F->q + 1 - start);
}

static void translate (Fn *F) {
  const Proto *f = F->f;
  int pc, close = F->captured >= 0, extra = f->is_vararg ? f->numparams + 1 : 0;
  F->q = 0; F->line = f->linedefined; F->since = F->nabs = 0; F->pc = 0;
  if (f->is_vararg) abc(F, OP_VARARGPREP, f->numparams, 0, 0, 0);
  for (pc = 0; pc < F->n; pc = F->pc + 1) {
    Instruction i = at(F, pc);
    int op = vOP(i), a = vA(i), b = vB(i), c = vC(i), to = dest(F, pc);
    F->pc = pc;
    F->temps = 0;
    if (pc > 0 && vOP(at(F, pc - 1)) == V_JMP) {
      int loop = dest(F, pc - 1);
      if (vOP(at(F, loop)) == V_TFORCALL && movesAtBody(F, pc, loop)) moveResults(F, loop);
    }
    place(F, pc);
    switch (op) {
      case V_MOVE: abc(F, OP_MOVE, a, b, 0, 0); break;
      case V_LOADK: loadk(F, a, vBx(i)); break;
      case V_LOADKX: loadk(F, a, vAx(at(F, ++F->pc))); break;
      case V_LOADBOOL:
        if (b == 0 && c && vOP(at(F, pc + 1)) == V_LOADBOOL && !vC(at(F, pc + 1))) abc(F, OP_LFALSESKIP, a, 0, 0, 0);
        else {
          abc(F, b ? OP_LOADTRUE : OP_LOADFALSE, a, 0, 0, 0);
          if (c) jump(F, F->map[to]);
        }
        break;
      case V_LOADNIL: abc(F, OP_LOADNIL, a, b, 0, 0); break;
      case V_GETUPVAL: abc(F, OP_GETUPVAL, a, b, 0, 0); break;
      case V_SETUPVAL: abc(F, OP_SETUPVAL, a, b, 0, 0); break;
      case V_GETTABUP:
        if (isName(constant(F, c))) abc(F, OP_GETTABUP, a, b, kOf(c), 0);
        else { int t = temporary(F); abc(F, OP_GETUPVAL, t, b, 0, 0); getIndexed(F, a, t, c); }
        break;
      case V_GETTABLE: getIndexed(F, a, b, c); break;
      case V_SETTABUP:
        if (isName(constant(F, b))) abc(F, OP_SETTABUP, a, kOf(b), kOf(c), isK(c));
        else { int t = temporary(F); abc(F, OP_GETUPVAL, t, a, 0, 0); setIndexed(F, t, b, c); }
        break;
      case V_SETTABLE: setIndexed(F, a, b, c); break;
      case V_NEWTABLE: closeFrom(F, a); newTable(F, a, b, c); break;
      case V_SELF: self(F, a, b, c); break;
      case V_UNM: case V_BNOT: case V_NOT: case V_LEN: abc(F, cast(OpCode, OP_UNM + (op - V_UNM)), a, b, 0, 0); break;
      case V_CONCAT:
        closeFrom(F, c + 1);
        abc(F, OP_CONCAT, b, c - b + 1, 0, 0);
        if (a != b) abc(F, OP_MOVE, a, b, 0, 0);
        break;
      case V_JMP:
        if (a > 0) {
          if (pc > 0 && isTest(vOP(at(F, pc - 1)))) {  /* the test needs a jump right after it: one to the two instructions, one past them */
            jump(F, F->q + 2);
            jump(F, F->q + 3);
          }
          abc(F, OP_CLOSE, a - 1, 0, 0, 0);
        }
        jump(F, F->map[to]);
        break;
      case V_EQ: case V_LT: case V_LE: compare(F, op, a, b, c); break;
      case V_TEST: abc(F, OP_TEST, a, 0, 0, c); break;
      case V_TESTSET: abc(F, OP_TESTSET, a, b, 0, c); break;
      case V_CALL: closeForChain(F, pc); abc(F, OP_CALL, a, b, c, 0); break;
      case V_TAILCALL: closeForChain(F, pc); abc(F, OP_TAILCALL, a, b, extra, close); break;
      case V_RETURN:
        if (!close && !extra && (b == 1 || b == 2)) abc(F, b == 1 ? OP_RETURN0 : OP_RETURN1, a, b, 0, 0);
        else abc(F, OP_RETURN, a, b, extra, close);
        break;
      case V_FORPREP:  /* the loop runs: goes on after itself, else past FORLOOP */
        closeFrom(F, a);
        if (isFar(F, pc, to, 0)) { abx(F, OP_FORPREP, a, 0); jump(F, F->q + 2); jump(F, F->map[to]); }
        else abx(F, OP_FORPREP, a, F->map[to] - 1 - (F->q + 1));
        break;
      case V_FORLOOP:
        if (isFar(F, to - 1, pc + 1, 0)) { jump(F, F->q + 2); jump(F, F->map[to]); abx(F, OP_FORLOOP, a, 2); }
        else abx(F, OP_FORLOOP, a, F->q + 1 - F->map[to]);
        break;
      case V_TFORCALL: genericLoop(F, pc); break;
      case V_SETLIST: {
        unsigned int first;
        if (c == 0) c = vAx(at(F, ++F->pc));
        first = cast_uint(c - 1) * LFIELDS_PER_FLUSH;
        abc(F, OP_SETLIST, a, b, first % (MAXARG_C + 1), first > MAXARG_C);
        if (first > MAXARG_C) put(F, CREATE_Ax(OP_EXTRAARG, first / (MAXARG_C + 1)));
        break;
      }
      case V_CLOSURE: closeFrom(F, a + 1); abx(F, OP_CLOSURE, a, vBx(i)); break;
      case V_VARARG: if (b == 0) closeForChain(F, pc); abc(F, OP_VARARG, a, 0, b, 0); break;
      default: arithmetic(F, op - V_ADD, a, b, c); break;
    }
    if (F->pc > pc && op != V_TFORCALL) place(F, F->pc);  /* the extra argument has no code of its own */
  }
  place(F, F->n);
}

/* }====================================================== */


/* The tables of a function live in one userdata that serves the whole chunk; an error leaves it to the collector. */
static char *room (Chunk *S, size_t n) {
  StkId slot = restorestack(S->L, S->room);
  if (n > S->cap) {
    Udata *u;
    if (S->cap * 2 > n) n = S->cap * 2;
    u = luaS_newudata(S->L, n, 0);
    slot = restorestack(S->L, S->room);  /* an emergency collection can move the stack */
    setuvalue(S->L, s2v(slot), u);
    S->cap = n;
  }
  return getudatamem(uvalue(s2v(slot)));
}

/* After everything the code refers to has been read */
static void loadCode (Chunk *S, Proto *f, const char *code, int n, const char *lines) {
  lua_State *L = S->L;
  Fn F;
  char *states;
  int i, j;
  memset(&F, 0, sizeof F);
  F.S = S; F.f = f; F.code = code; F.n = n; F.lines = lines;
  F.regs = F.top = f->maxstacksize;
  F.captured = -1;
  for (i = 0; i < f->sizep; i++)
    for (j = 0; j < f->p[i]->sizeupvalues; j++) {
      const Upvaldesc *u = &f->p[i]->upvalues[j];
      check(S, u->idx < (u->instack ? F.regs : f->sizeupvalues));
      if (u->instack && u->idx > F.captured) F.captured = u->idx;
    }
  for (i = j = 0; i < n; i++) j += dest(&F, i) != NOWHERE;
  states = room(S, cast_sizet(j) * sizeof(State) + (cast_sizet(n) + 1) * 4 * sizeof(int));
  F.from = cast(int *, states + cast_sizet(j) * sizeof(State));
  F.back = F.from + n + 1; F.est = F.back + n + 1; F.map = F.est + n + 1;
  findJumps(&F);
  checkCode(&F, cast(State *, cast_voidp(states)));
  for (i = 0; i <= n; i++) F.map[i] = 0;
  if (lines) for (i = 0; i < n; i++) check(S, intAt(lines, i) >= 0);
  for (; F.pass < 3; F.pass++) {
    if (F.pass == 2) {
      f->code = luaM_newvectorchecked(L, F.q, Instruction);
      f->sizecode = F.q;
      if (lines) {
        f->lineinfo = luaM_newvectorchecked(L, F.q, ls_byte);
        f->sizelineinfo = F.q;
        f->abslineinfo = luaM_newvectorchecked(L, F.nabs, AbsLineInfo);
        f->sizeabslineinfo = F.nabs;
      }
    }
    translate(&F);
  }
  lua_assert(F.q == f->sizecode && F.nabs == f->sizeabslineinfo);
  f->maxstacksize = cast_byte(F.top);
  /* local variables: never more at once than registers, debug.getlocal counts on it */
  for (i = 0; i <= n; i++) F.est[i] = 0;
  for (i = 0; i < f->sizelocvars; i++) {
    LocVar *v = &f->locvars[i];
    check(S, v->startpc <= v->endpc && v->endpc <= n);
    F.est[v->startpc]++; F.est[v->endpc]--;
    if (v->startpc) v->startpc = F.map[v->startpc];  /* parameters exist from the first instruction on, also before VARARGPREP */
    v->endpc = F.map[v->endpc];
  }
  for (i = j = 0; i <= n; i++) check(S, (j += F.est[i]) <= F.regs);
}

static void loadFunction (Chunk *S, Proto *f, TString *psource) {
  lua_State *L = S->L;
  const char *code, *lines;
  int i, n, ncode;
  luaE_incCstack(L);
  f->source = string(S, f);
  if (f->source == NULL) f->source = psource;  /* same as the parent's, or stripped */
  f->linedefined = natural(S);
  f->lastlinedefined = natural(S);
  f->numparams = cast_byte(byte(S));
  f->is_vararg = byte(S) != 0;  /* 5.3.2 and later also have 2: declared, not used */
  f->maxstacksize = cast_byte(byte(S));
  check(S, f->maxstacksize >= 2 && f->numparams <= f->maxstacksize && f->numparams < 255);
  ncode = count(S, sizeof(Instruction));
  code = take(S, cast_sizet(ncode) * sizeof(Instruction));
  if (S->turned < 0) S->turned = ncode > 0 && unturn(intAt(code, ncode - 1) & 0x3f) == V_RETURN;
  n = count(S, 1);  /* constants */
  check(S, n <= MAXARG_Ax);
  f->k = luaM_newvectorchecked(L, n, TValue);
  f->sizek = n;
  for (i = 0; i < n; i++) setnilvalue(&f->k[i]);
  for (i = 0; i < n; i++) {
    TValue *o = &f->k[i];
    switch (byte(S)) {
      case LUA_TNIL: break;
      case LUA_TBOOLEAN: if (byte(S)) setbtvalue(o); else setbfvalue(o); break;
      case LUA_TNUMBER: { lua_Number x; memcpy(&x, take(S, sizeof x), sizeof x); setfltvalue(o, x); break; }
      case LUA_TNUMBER | 16: { lua_Integer x; memcpy(&x, take(S, sizeof x), sizeof x); setivalue(o, x); break; }
      case LUA_TSTRING: case LUA_TSTRING | 16: { TString *ts = string(S, f); check(S, ts != NULL); setsvalue2n(L, o, ts); break; }
      default: fail(S, "corrupted");
    }
  }
  n = count(S, 2);  /* upvalues */
  check(S, n <= MAXARG_B);
  f->upvalues = luaM_newvectorchecked(L, n, Upvaldesc);
  f->sizeupvalues = n;
  for (i = 0; i < n; i++) {
    f->upvalues[i].name = NULL;
    f->upvalues[i].instack = byte(S) != 0;
    f->upvalues[i].idx = cast_byte(byte(S));
    f->upvalues[i].kind = 0;
  }
  n = count(S, 40);  /* functions inside: an empty one has more bytes than that */
  check(S, n <= MAXARG_Bx);
  f->p = luaM_newvectorchecked(L, n, Proto *);
  f->sizep = n;
  for (i = 0; i < n; i++) f->p[i] = NULL;
  for (i = 0; i < n; i++) {
    f->p[i] = luaF_newproto(L);
    luaC_objbarrier(L, f, f->p[i]);
    loadFunction(S, f->p[i], f->source);
  }
  n = count(S, sizeof(int));
  check(S, n == 0 || n == ncode);
  lines = n ? take(S, cast_sizet(n) * sizeof(int)) : NULL;
  n = count(S, 1 + 2 * sizeof(int));
  f->locvars = luaM_newvectorchecked(L, n, LocVar);
  f->sizelocvars = n;
  for (i = 0; i < n; i++) f->locvars[i].varname = NULL;
  for (i = 0; i < n; i++) {
    f->locvars[i].varname = string(S, f);
    check(S, f->locvars[i].varname != NULL);
    f->locvars[i].startpc = natural(S);
    f->locvars[i].endpc = natural(S);
  }
  n = count(S, 1);
  check(S, n <= f->sizeupvalues);
  for (i = 0; i < n; i++) f->upvalues[i].name = string(S, f);
  loadCode(S, f, code, ncode, lines);
  L->nCcalls--;
}

static void checkSize (Chunk *S, size_t size, const char *what) {
  if (cast_sizet(byte(S)) != size) fail(S, luaO_pushfstring(S->L, "%s size mismatch in", what));
}

LClosure *moc_undump53 (lua_State *L, const char *s, size_t n, const char *name);

/* 's' is the whole chunk; the caller has seen signature and version. Leaves the closure on the stack. */
LClosure *moc_undump53 (lua_State *L, const char *s, size_t n, const char *name) {
  Chunk S;
  LClosure *cl;
  lua_Integer i;
  lua_Number x;
  S.L = L; S.s = s + 5; S.end = s + n; S.name = name; S.cap = 0; S.turned = -1;
  if (byte(&S) != LUAC_FORMAT) fail(&S, "format mismatch in");
  if (memcmp(take(&S, sizeof(LUAC_DATA) - 1), LUAC_DATA, sizeof(LUAC_DATA) - 1) != 0) fail(&S, "corrupted");
  checkSize(&S, sizeof(int), "int");
  checkSize(&S, sizeof(size_t), "size_t");
  checkSize(&S, sizeof(Instruction), "Instruction");
  checkSize(&S, sizeof(lua_Integer), "lua_Integer");
  checkSize(&S, sizeof(lua_Number), "lua_Number");
  memcpy(&i, take(&S, sizeof i), sizeof i);
  if (i != LUAC_INT) fail(&S, "endianness mismatch in");
  memcpy(&x, take(&S, sizeof x), sizeof x);
  if (x != LUAC_NUM) fail(&S, "float format mismatch in");
  cl = luaF_newLclosure(L, byte(&S));
  setclLvalue2s(L, L->top.p, cl);
  luaD_inctop(L);
  S.room = savestack(L, L->top.p);
  setnilvalue(s2v(L->top.p));
  luaD_inctop(L);
  cl->p = luaF_newproto(L);
  luaC_objbarrier(L, cl, cl->p);
  loadFunction(&S, cl->p, NULL);
  check(&S, cl->nupvalues == cl->p->sizeupvalues);
  L->top.p--;
  return cl;
}
