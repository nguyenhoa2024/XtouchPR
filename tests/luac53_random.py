#!/usr/bin/env python3
"""luac53_random.py <seed>: a random Lua 5.3 program that ends and prints what it did, for tests/luac53.sh (the same program as source and as chunk of luac 5.3)."""
import random, sys

R = random.Random(int(sys.argv[1]))
HEAD = r'''
local unpack, pack = table.unpack, table.pack
local out = {}
local function show(v) local t = math.type(v) if t == 'float' then return ('%.14g'):format(v) .. 'f' elseif type(v) == 'string' then return ('%q'):format(v:sub(1, 300)) elseif type(v) == 'table' then local s = {} for i = 1, 6 do s[i] = type(rawget(v, i)) == 'table' and '{}' or tostring(rawget(v, i)):sub(1, 40):gsub('0x%x+', '') end return '{' .. #v .. ':' .. table.concat(s, ',') .. '}' else return (tostring(v):gsub('0x%x+', '')) end end
local function P(...) local t = pack(...) for i = 1, t.n do t[i] = show(t[i]) end print(table.concat(t, ' ')) end
local budget = 4000
local function tick() budget = budget - 1 if budget < 0 then error('budget', 0) end return true end
local function id(...) return ... end
local function two(a) return a, 'two' end
local function none() end
local co = coroutine
local function maybe() if co.isyieldable() then co.yield('m') end end
local mt = {} mt.__index = function(t, k) maybe() return type(k) == 'number' and k * 2 or k end mt.__call = function(self, ...) return select('#', ...), ... end
for _, n in ipairs { 'add', 'sub', 'mul', 'div', 'mod', 'pow', 'idiv', 'band', 'bor', 'bxor', 'shl', 'shr', 'unm', 'bnot', 'concat', 'len' } do mt['__' .. n] = function(a, b) maybe() return n .. (type(a) == 'table' and 'T' or show(a)) .. (type(b) == 'table' and 'T' or show(b)) end end
mt.__eq = function() maybe() return true end mt.__lt = function(a) maybe() return type(a) == 'table' end mt.__le = function(a) maybe() return type(a) ~= 'table' end
mt.__newindex = function(t, k, v) maybe() if k ~= nil and k == k then rawset(t, k, v) end end
local function obj(x) return setmetatable({ x }, mt) end
G1, G2, G3 = 1, 'g2', { 5, 6, k = { z = 9 } }
'''
NUM = ['0', '1', '2', '3', '-1', '7', '10', '255', '256', '-128', '127', '128', '1000', '1.5', '-0.5', '2.0', '0.0', '1e15', '1e300', '0x7fffffffffffffff', 'math.mininteger', '(0/0)', '1/0', '3.25']
STR = ["'a'", "'b'", "'10'", "'0x10'", "'2.5'", "''", "'x y'", "'a long string of more than forty characters to be one'", "'k'", "'z'"]
LONG = "'a long key of more than forty characters, which is a long string'"
BIN = ['+', '-', '*', '/', '%', '^', '//', '&', '|', '~', '<<', '>>', '..', '==', '~=', '<', '<=', '>', '>=', 'and', 'or']


class Fn:
    def __init__(self, up, vararg):
        self.scopes = [[]]
        self.up = up            # names of the functions around
        self.vararg = vararg
        self.count = 0
        self.loops = 0


class Gen:
    def __init__(self):
        self.lines, self.fn, self.ind, self.n, self.labels = [], None, 0, 0, 0

    def w(self, s): self.lines.append(' ' * self.ind + s)

    def names(self): return [n for s in self.fn.scopes for n in s] + self.fn.up

    def new(self):
        self.n += 1
        return 'v%d' % self.n

    def var(self):
        ns = self.names()
        if not ns or R.random() < .12: return R.choice(['G1', 'G2', 'G3', 'undefined'])
        return R.choice(ns[-12:]) if R.random() < .8 else R.choice(ns)

    def const(self):
        r = R.random()
        if r < .55: return R.choice(NUM)
        if r < .8: return R.choice(STR)
        if r < .9: return R.choice(['true', 'false', 'nil'])
        return str(R.randint(-300, 70000))

    def table(self, d):
        r = R.random()
        if r < .1: return '{}'
        if r < .16: return '{' + ', '.join(R.choice([self.const(), 'nil']) for _ in range(R.randint(45, 130))) + R.choice(['', ', id(1, 2, 3)', ', ...' if self.fn.vararg else '']) + '}'
        if r < .22: return '{' + ', '.join('k%d = %s' % (i, self.const()) for i in range(R.randint(3, 40))) + '}'
        items = []
        for _ in range(R.randint(1, 6)):
            k = R.random()
            items.append(self.exp(d - 1) if k < .5 else 'nil' if k < .6 else R.choice(['k', 'z', 'x']) + ' = ' + self.exp(d - 1) if k < .85 else '[' + R.choice(['1', '2', "'q'", '300', LONG, '1.5', 'true']) + '] = ' + self.exp(d - 1))
        if R.random() < .3: items.append(R.choice(['id(1, nil, 3)', 'none()', 'two(5)', '(two(6))'] + (['...', '(...)'] if self.fn.vararg else [])))
        return '{' + ', '.join(items) + '}'

    def lambda_(self, d):
        outer = self.fn
        vararg = R.random() < .4
        self.fn = Fn(self.names(), vararg)
        ps = [self.new() for _ in range(R.randint(0, 3))]
        self.fn.scopes[0] += ps
        keep, self.lines, ind, self.ind = self.lines, [], self.ind, self.ind + 1
        self.w('tick()')
        self.block(R.randint(1, 3), d - 1)
        if R.random() < .7: self.w('return ' + ', '.join(self.exp(d - 1) for _ in range(R.randint(1, 3))) + (R.choice(['', ', ...']) if vararg else ''))
        elif R.random() < .5: self.w('return ' + self.call(d - 1))
        body, self.lines, self.ind, self.fn = self.lines, keep, ind, outer
        return 'function(' + ', '.join(ps + (['...'] if vararg else [])) + ')\n' + '\n'.join(body) + '\n' + ' ' * self.ind + 'end'

    def args(self, d):
        a = [self.exp(d - 1) for _ in range(R.randint(0, 3))]
        if R.random() < .3: a.append(R.choice(['id(4, 5)', 'none()'] + (['...'] if self.fn.vararg else [])))
        return ', '.join(a)

    def call(self, d):
        r = R.random()
        if r < .45: return R.choice(['id', 'two', 'none', 'obj', 'type', 'select']) + '(' + self.args(d) + ')'
        if r < .6: return self.var() + '(' + self.args(d) + ')'
        if r < .7: return "('%s'):%s(%s)" % (R.choice(['abc', 'x']), R.choice(['rep', 'upper', 'sub', 'nothing', 'len']), R.choice(['2', '1, 2', '', "3"]))
        if r < .75: return self.var() + ':' + R.choice(['m', 'k']) + '(' + self.args(d) + ')'
        if r < .9: return '(' + self.lambda_(d) + ')(' + self.args(d) + ')'
        return 'pcall(' + self.lambda_(d) + ', ' + (self.args(d) or '1') + ')'

    def index(self, d):
        r = R.random()
        base = self.var() if r < .7 else 'G3' if r < .9 else '(' + self.table(1) + ')'
        k = R.random()
        return base + (R.choice(['.k', '.z', '.x']) if k < .4 else '[%s]' % R.choice(['1', '2', '3', '255', '256', '-1', LONG, '1.0', "'k'"]) if k < .7 else '[' + self.exp(d - 1) + ']')

    def exp(self, d):
        r = R.random()
        if d <= 0 or r < .22: return self.const() if R.random() < .45 else self.var()
        if r < .62:
            a, b, op = self.exp(d - 1), self.exp(d - 1), R.choice(BIN)
            if op == '^' and R.random() < .8: b = '2'
            if op == '..' and R.random() < .5: b = "'c' .. " + b + " .. 1"
            return '(' + a + ' ' + op + ' ' + b + ')'
        if r < .7: return '(' + R.choice(['- ', 'not ', '#', '~']) + self.exp(d - 1) + ')'
        if r < .78: return self.index(d)
        if r < .84: return self.table(d)
        if r < .88: return self.lambda_(d) if d > 1 else self.var()
        if r < .9 and self.fn.vararg: return R.choice(['(...)', 'select("#", ...)', '(select(2, ...))'])
        if r < .93: return 'obj(' + self.const() + ')'
        return '(' + self.call(d) + ')'

    def cond(self, d):
        r = R.random()
        if r < .5: return self.exp(d) + ' ' + R.choice(['==', '~=']) + ' ' + self.exp(d)
        if r < .7: return '(tonumber(%s) or 0) %s %s' % (self.var(), R.choice(['<', '<=', '>', '>=']), R.choice(NUM[:14]))
        if r < .8: return R.choice(NUM[:14]) + ' ' + R.choice(['<', '<=', '>', '>=']) + ' ' + R.choice(NUM[:14])
        if r < .9: return R.choice(['true', 'false', 'nil', '1', "'a' < 'b'"])
        return self.exp(d)

    def block(self, n, d):
        self.fn.scopes.append([])
        for _ in range(n): self.stat(d)
        self.fn.scopes.pop()

    def inner(self, n, d, tail=None):
        self.ind += 1
        self.w('tick()')
        self.fn.scopes.append([])
        for _ in range(n): self.stat(d)
        if tail: tail()
        self.fn.scopes.pop()
        self.ind -= 1

    def loop_body(self, d):
        """body with break, continue and captured locals"""
        self.fn.loops += 1
        self.labels += 1
        lab = 'c%d' % self.labels
        use = R.random() < .4
        def tail():
            if use: self.w('::' + lab + '::')
        self.ind += 1
        self.w('tick()')
        self.ind -= 1
        self.fn.scopes.append([])
        self.ind += 1
        if use: self.w('do')
        if R.random() < .5:
            v = self.new()
            self.w('local %s = %s' % (v, self.exp(1)))
            self.fn.scopes[-1].append(v)
            if R.random() < .7:
                keep, self.fn.vararg = self.fn.vararg, False
                self.w('out[#out + 1] = function() %s = %s return %s end' % (v, self.exp(1), v))
                self.fn.vararg = keep
        if R.random() < .4: self.w('if %s then %s end' % (self.cond(1), 'break' if not use or R.random() < .5 else 'goto ' + lab))
        self.ind -= 1
        self.inner(R.randint(1, 3), d - 1)
        self.ind += 1
        self.fn.scopes.pop()
        if use: self.w('end')
        tail()
        self.ind -= 1
        self.fn.loops -= 1

    def stat(self, d):
        r = R.random()
        if r < .2 or d <= 0:
            k = R.choice([1, 1, 1, 2, 3])
            vs = [self.new() for _ in range(k)]
            if len(self.fn.scopes[0]) + sum(map(len, self.fn.scopes)) > 150: return
            es = [self.exp(d) for _ in range(R.randint(0, k))]
            if es and R.random() < .3: es[-1] = self.call(max(d, 1))
            self.w('local ' + ', '.join(vs) + (' = ' + ', '.join(es) if es else ''))
            self.fn.scopes[-1] += vs
        elif r < .36:
            k = R.choice([1, 1, 1, 2, 3])
            ts = [self.var() if R.random() < .6 else self.index(d) for _ in range(k)]
            self.w(', '.join(t if not t.startswith('(') else 'G1' for t in ts) + ' = ' + ', '.join(self.exp(d) for _ in range(R.randint(1, k + 1))))
        elif r < .46: self.w('P(' + ', '.join(self.exp(d) for _ in range(R.randint(1, 3))) + ')')
        elif r < .56:
            self.w('if ' + self.cond(d) + ' then')
            self.inner(R.randint(1, 3), d - 1)
            while R.random() < .3:
                self.w('elseif ' + self.cond(d) + ' then')
                self.inner(R.randint(1, 2), d - 1)
            if R.random() < .5:
                self.w('else')
                self.inner(R.randint(1, 2), d - 1)
            self.w('end')
        elif r < .65:
            v = self.new()
            self.w('for %s = %s do' % (v, R.choice(['1, 3', '3, 1, -1', '1, 2, 0.5', '1.0, 3', '5, 1', '1, G1', '-2, 2, 2', "'1', 2", '10, 14, 2', 'math.maxinteger - 5, math.maxinteger - 3', self.exp(1) + ', 3', '1, 3, ' + R.choice(['2', '-1', "'1'", 'G1', 'nil', '0'])])))
            self.fn.scopes.append([v]); self.loop_body(d); self.fn.scopes.pop()
            self.w('end')
        elif r < .74:
            vs = [self.new() for _ in range(R.choice([1, 2, 2, 3, 5]))]
            self.w('for %s in %s do' % (', '.join(vs), R.choice(['ipairs({4, 5, 6})', 'ipairs(G3)', 'next, {9}', "('a1b2'):gmatch('(%a)(%d)')", 'pairs({8, 9})', 'function(s, c) if c < 3 then maybe() return c + 1, c, s, nil, 7 end end, 5, 0', 'co.wrap(function() for i = 1, 2 do co.yield(i, i * 2) end end)', self.exp(1), 'ipairs(' + self.table(1) + ')'])))
            self.fn.scopes.append(vs); self.loop_body(d); self.fn.scopes.pop()
            self.w('end')
        elif r < .79:
            v = self.new()
            self.w('local %s = 0' % v); self.fn.scopes[-1].append(v)
            self.w('while %s < %d%s do' % (v, R.randint(1, 4), R.choice(['', ' and tick()', ' and not (%s == nil)' % self.var()])))
            self.ind += 1; self.w('%s = %s + 1' % (v, v)); self.ind -= 1
            keep = self.fn.scopes[-1].pop()
            self.loop_body(d)
            self.fn.scopes[-1].append(keep)
            self.w('end')
        elif r < .84:
            v, u = self.new(), self.new()
            self.w('local %s = 0' % v)
            self.w('repeat')
            self.ind += 1; self.w('%s = %s + 1 local %s = %s' % (v, v, u, self.exp(1)))
            if R.random() < .6: self.w('out[#out + 1] = function() %s = %s or 0 return %s end' % (u, u, u))
            self.ind -= 1
            self.fn.scopes.append([u])
            self.inner(R.randint(1, 2), d - 1)
            self.w('until %s > 2 or %s == %s' % (v, u, self.exp(1)))
            self.fn.scopes.pop()
            self.fn.scopes[-1].append(v)
        elif r < .88:
            self.w('do')
            self.inner(R.randint(1, 3), d - 1)
            self.w('end')
        elif r < .92:
            v = self.new()
            self.fn.scopes[-1].append(v)
            self.w('local ' + v)
            self.w('%s = %s' % (v, self.lambda_(d)))
        elif r < .95:
            self.w('P(pcall(' + self.lambda_(d) + '))')
        elif r < .97:
            v = self.new()
            self.w('do local %s = co.wrap(%s) for i = 1, 4 do local r = pack(pcall(%s, i)) P(unpack(r, 1, r.n)) if not r[1] then break end end end' % (v, self.lambda_(d), v))
        else: self.w(';' + self.call(d))


g = Gen()
g.fn = Fn(['id', 'two', 'none'], True)
print(HEAD)
big = R.random()
if big < .15:           # more constants than an operand can name
    print('local many = {' + ', '.join('c%d = %d' % (i, 1000 + i) for i in range(300)) + '}')
elif big < .3:          # registers near the limit
    k = R.randint(100, 170)
    print('local ' + ', '.join('w%d' % i for i in range(k)) + ' = ' + ', '.join(str(i) for i in range(k // 2)))
    g.fn.scopes[0] += ['w%d' % i for i in range(k - 4, k)] + ['w1']
elif big < .36:
    print('local s = id(' + ', '.join(str(i % 9) for i in range(R.randint(200, 240))) + ') P(s)')
for part in range(R.randint(3, 7)):
    d = R.choice([2, 2, 3])
    wrap = R.random()
    g.fn.scopes.append([])
    print('P(pcall(' + g.lambda_(d) + ', 1, "two", 3.5))' if wrap < .7 else 'do local f = co.wrap(' + g.lambda_(d) + ') for i = 1, 6 do local r = pack(pcall(f, i, i)) P(unpack(r, 1, r.n)) if not r[1] then break end end end')
    g.fn.scopes.pop()
print('for i = 1, #out do if i > 40 then break end P(i, pcall(out[i])) P(i, pcall(out[i])) end')
print("P(G1, G2, G3, budget)")
