"""Random command lines for tests/shell_compare.py. They use only builtins and text tools, and files with fixed relative names in the folder of the case."""
import random, shlex


def words(r):                                                            # expansion, quoting and small pipelines
    value = r.choice(["a b", "", "1:2", "  x  ", "abc", "a/b", "a-a", "A B C", "0"])
    args = r.choices(['"$x"', "$x", '"${x:-z}"', "'$x'", '"a $x"', '"${#x}"', '"${x}z"', '"$x:$x"', '"a b"', '""'], k=r.randint(1, 4))
    pipes = r.sample(["cat", "tr a-z A-Z", "head -2", "wc -c", "grep -v z", "cut -c1-3", "rev", "sed 's/a/b/g'"], r.randint(1, 2))
    return "sh", "x=%s; printf '<%%s>\\n' %s | %s" % (shlex.quote(value), " ".join(args), " | ".join(pipes))


VALUES = ["", "a", "ab", "a b", " a  b ", "a:b", ":a::b:", "*", "f*", "[ab]", "a*c", "-n", "\\a", "a\\ b", "x/y/z.t", "10", "07", "'q'", '"d"', "$z", "a\nb", "~", "#", "a=b", "-", "\t", "?", "!", "%", "abcabc", ".."]
PATTERNS = ["a", "*", "?", "a*", "*b", "[ab]", "[!a]", "*/", "/*", "*.", "[a-c]*", "\\*", '"*"', "'a'", "$x", '"$x"', "*[bc]", "??", "[[:alpha:]]", "*a*", "b", ":*", "*:", "a|b"]


class Script:
    """A random script for dash. Loops always end; only the first part of a pipeline writes to stderr or to files."""
    def __init__(self, r, bash=False):
        self.r, self.bash, self.loop, self.function, self.names, self.n = r, bash, 0, 0, [], 0

    def var(self): return self.r.choice("xxyyzw")

    def text(self): return self.r.choice(["a", "b", "ab", "a b", "", "1", "2", "x y z", "*", "f", ":", "a:b", "-", "q'q", "$", "\\"])

    def quoted(self, s): return self.r.choice([shlex.quote(s) if s else "''", '"' + "".join("\\" + c if c in '"\\$`' else c for c in s) + '"'])

    def param(self, d, q):
        r, v = self.r, self.r.choice(["x", "y", "z", "w", "x", "y", "1", "2", "@", "*", "#", "?", "nope"])
        k = r.randint(0, 9)
        if k < 4: return "$" + v if r.random() < .6 else "${" + v + "}"
        if v in "@*#?": return "$" + v
        if k < 8: return "${%s%s%s}" % (v, r.choice([":-", "-", ":+", "+", ":-", "+", ":=" if v.isalpha() else ":-", "=" if v.isalpha() else "-"]), self.inner(d, q))
        if k == 8: return "${#" + v + "}"
        return "${%s%s%s}" % (v, r.choice(["#", "##", "%", "%%"]), r.choice(PATTERNS))

    def inner(self, d, q):
        r = self.r
        return "".join(r.choice(["a", "b", " ", "a b", '"c d"', "$y", '"$x"', "e:f", "*" if not q else "g", "\\a", "''" if not q else "h"] + ([self.param(d - 1, q)] if d > 0 else [])) for _ in range(r.randint(0, 3)))

    def arith(self, d=2):
        r = self.r
        if d <= 0 or r.random() < .3: return r.choice(["1", "2", "3", "0", "10", "0x1f", "010", "n", "$n", "m", "-1", "(n)", "7"])
        k = r.random()
        if k < .7: return "%s%s%s" % (self.arith(d - 1), r.choice(["+", "-", "*", "<", ">", "<=", ">=", "==", "!=", "&&", "||", "&", "|", "^", "<<", ">>", " + ", " - ", " * "]), self.arith(d - 1))
        if k < .8: return "(%s%s%s)" % (self.arith(d - 1), r.choice(["/", "%"]), r.choice(["1", "2", "3", "(n+1)"]))
        if k < .87: return "(%s?%s:%s)" % (self.arith(d - 1), self.arith(d - 1), self.arith(d - 1))
        if k < .93: return r.choice(["!", "~", "-", "+"]) + "(" + self.arith(d - 1) + ")"
        return "(%s%s%s)" % (r.choice("nm"), r.choice(["=", "+=", "-=", "*=", "<<=", "|=", "&=", "^="]), self.arith(d - 1))

    def word(self, d=2):
        r, out = self.r, ""
        for _ in range(r.choice([1, 1, 1, 1, 2, 2, 3])):
            k = r.randint(0, 19)
            if k < 5: out += r.choice(["a", "b", "ab", "c1", "f", "-x", "a=b", "x/y", "%", "+", "a,b", "."])
            elif k < 7: out += self.quoted(self.text())
            elif k < 10: out += self.param(d, False)
            elif k < 14: out += '"' + "".join(r.choice(["a", " ", "b c", "'", "\\$", "\\\\", "\\a", ":"]) if r.random() < .5 else self.param(d, True) for _ in range(r.randint(1, 3))) + '"'
            elif k < 16 and d > 0:
                c = self.line(d - 2, True)
                if c.startswith("("): c = " " + c                        # "$((" is something else
                out += r.choice(["$(%s)", '"$(%s)"']) % c if r.random() < .8 or "`" in c or "\\" in c else "`%s`" % c
            elif k == 16: out += "$((%s))" % self.arith()
            elif k == 17: out += r.choice(["*", "f*", "?", "[fg]", "\\*", "~", "\\a", "\\ ", "{a,b}", "[", "]", "g*h", "n*"])
            else: out += r.choice(["a", "b", "1", "2"])
        return out

    def test(self, d=1):
        r = self.r
        k = r.randint(0, 9)
        if k < 3: return '[ "$%s" %s %s ]' % (r.choice("xyzw12"), r.choice(["=", "!="]), self.quoted(self.text()))
        if k < 5: return "[ %s %s %s ]" % (r.choice(["1", "$n", '"$n"', "3"]), r.choice(["-eq", "-ne", "-lt", "-gt", "-le", "-ge"]), r.choice(["1", "2", "$n", "0"]))
        if k < 7: return "[ %s %s ]" % (r.choice(["-z", "-n", "! -z", "-f", "-e", "-d", "-s", "! -f"]), r.choice(['"$x"', '"$y"', "f", "g", ".", '"$nope"', "nofile"]))
        if k == 7: return "test %s" % self.word(0)
        return r.choice(["true", "false", ":", "test -n a -a -z b", "[ a = a -o 1 = 2 ]", "[ ! a = b ]", "! true"])

    def simple(self, d):
        r = self.r
        k = r.randint(0, 31)
        if k < 9: return "echo " + " ".join(self.word(d) for _ in range(r.randint(0, 3)))
        if k < 13: return "printf '%s\\n' %s" % (r.choice(["<%s>", "%s|%s", "[%s]", "%5s", "%-4s|"]), " ".join(self.word(d) for _ in range(r.randint(1, 3))))
        if k < 18: return "%s=%s" % (self.var(), self.word(d))
        if k == 18: return "%s=%s %s=%s" % (self.var(), self.word(1), self.var(), self.word(1))
        if k == 19: return "%s=%s %s" % (self.var(), self.word(1), r.choice(["echo $x", "true", ":", 'eval \'echo "$x"\'', "f1" if "f1" in self.names else "true"]))
        if k == 20: return r.choice(["n=$((%s))" % self.arith(), "n=%d" % r.randint(0, 9), ": $((%s))" % self.arith()])
        if k == 21: return "set -- " + " ".join(self.word(1) for _ in range(r.randint(0, 3)))
        if k == 22: return r.choice(["shift", "unset x", "unset y", "export x", "readonly q=1", "set -f", "set +f"]) if not r.randint(0, 2) else "echo $?"
        if k == 23: return r.choice(["true", "false", "nofoo", "(exit %d)" % r.randint(0, 5), "echo $?"])
        if k == 24: return self.test()
        if k == 25: return "%s %s %s" % (self.simple(0), r.choice([">", ">>", ">", "2>", "2>/dev/null #", ">|"]), r.choice("fgh"))
        if k == 26: return r.choice(["cat f", "cat < g", "cat f g", "cat nofile", "read x < f", "read x y < g", "cat < nofile", "grep -c a f", "sort f", "wc -l < f"])
        if k == 27 and self.loop: return r.choice(["break", "continue", "break 2", "continue 2", "break 1"])
        if k == 28 and self.function: return r.choice(["return", "return 3", "return $?", "local x", "local y=$x", 'local z="$1"', "return 0"])
        if k == 29 and self.names: return r.choice(self.names) + " " + " ".join(self.word(1) for _ in range(r.randint(0, 2)))
        if k == 30: return "eval " + shlex.quote(self.line(d - 1))
        return "echo " + self.word(d)

    def line(self, d, first=False):                                      # one command on one line
        r = self.r
        k = r.randint(0, 11)
        c = self.simple(max(d, 0))
        if "#" in c.split("2>/dev/null")[-1] and c.rstrip().endswith("#"): c = c[:c.rindex("#")].rstrip()
        if d <= 0: return c
        if k == 0: return "%s %s %s" % (c, r.choice(["&&", "||"]), self.line(d - 1))
        if k == 1: return "%s; %s" % (c, self.line(d - 1))
        if k == 2: return "! " + c if not c.startswith("!") else c
        if k == 3: return "%s | %s" % (c, self.filters())
        if k == 4: return "( %s )" % self.line(d - 1)
        if k == 5: return "{ %s; }" % self.line(d - 1)
        if k == 6: return "if %s; then %s; else %s; fi" % (self.test(), self.line(d - 1), self.line(d - 1))
        return c

    def filters(self): return " | ".join(self.r.choice(["cat", "sort", "tr a-z A-Z", "wc -l", "sed s/a/Z/", "cut -c1-2", "grep -c a", "tail -1", "while read -r l; do echo \"[$l]\"; done", "while IFS=: read -r p q; do echo \"$q-$p\"; done", "{ read x; echo \"$x\"; cat; }", "sed -n '$='"]) for _ in range(self.r.randint(1, 2)))

    def redirection(self): return self.r.choice(["", "", "", "", "", " > %s", " >> %s", " 2>/dev/null", " 2>&1", " < /dev/null", " > /dev/null", " 2> %s"]).replace("%s", self.r.choice("fgh"))

    def block(self, d, indent):
        return [l for _ in range(self.r.randint(1, 3)) for l in self.command(d, indent)]

    def command(self, d, pad=""):                                        # lines
        r = self.r
        k = r.randint(0, 17) if d > 0 else 99
        more = pad + r.choice(["  ", "\t", ""])
        if k == 0:
            t = [pad + "if %s; then" % self.test()] + self.block(d - 1, more)
            if r.random() < .3: t += [pad + "elif %s" % self.test(), pad + "then"] + self.block(d - 1, more)
            if r.random() < .5: t += [pad + "else"] + self.block(d - 1, more)
            return t + [pad + "fi" + self.redirection()]
        if k in (1, 2):
            v = self.var()
            head = r.choice(["for %s in %s; do" % (v, " ".join(self.word(1) for _ in range(r.randint(0, 3)))), "for %s in a b" % v, "for %s do" % v if self.function else "for %s in 1 2; do" % v])
            self.loop += 1; body = self.block(d - 1, more); self.loop -= 1
            return [pad + head] + ([pad + "do"] if not head.endswith("do") else []) + body + [pad + "done" + self.redirection() + (" | " + self.filters() if r.random() < .15 else "")]
        if k == 3:
            self.n += 1; c = "c%d" % self.n
            self.loop += 1; body = self.block(d - 1, more); self.loop -= 1
            return [pad + "%s=0" % c, pad + r.choice(["while [ $%s -lt %d ]; do" % (c, r.randint(1, 3)), "until [ $%s -ge %d ]; do" % (c, r.randint(0, 2))]), more + "%s=$((%s+1))" % (c, c)] + body + [pad + "done" + self.redirection()]
        if k == 4:
            t = [pad + "case %s in" % self.word(1)]
            for _ in range(r.randint(1, 3)): t += [pad + r.choice(["", "("]) + " | ".join(r.choice(PATTERNS[:-1]) for _ in range(r.choice([1, 1, 2]))) + ")"] + (self.block(d - 1, more) if r.random() < .8 else []) + [more + ";;"]
            return t + [pad + "esac" + self.redirection()]
        if k in (5, 6) and not self.function and not self.loop:
            name = "f%d" % (len(self.names) + 1)
            self.function += 1; keep, self.loop = self.loop, 0
            body = self.block(d - 1, more); self.function -= 1; self.loop = keep
            self.names.append(name)
            return [pad + name + r.choice(["() {", "()\n" + pad + "{", " () {"])] + body + [pad + "}", pad + name + " " + self.word(1)]
        if k == 7: return [pad + "("] + self.block(d - 1, more) + [pad + ")" + self.redirection()]
        if k == 8: return [pad + "{"] + self.block(d - 1, more) + [pad + "}" + self.redirection()]
        if k in (9, 10):
            q = r.random() < .3; mark = r.choice(["EOF", "E_1"]); tabs = "\t" if r.random() < .3 else ""
            body = [tabs * r.randint(0, 2) + r.choice(["a b", "$x", "${y:-d}", "\\$x \\\\ \\a", "it's \"q\"", "$(echo sub)", "$((n+1))", "`echo b`", "", "x: y", "*", '"${x:-"a b"}"', "${x#a}", "a\\", "$", "%s"]) for _ in range(r.randint(0, 4))]
            if body and body[-1].endswith("\\"): body[-1] += "z"
            tail = r.choice(["", "", " | " + self.filters(), " > f", "; echo after", " && echo ok"])
            return [pad + r.choice(["cat", "cat", "while read a b; do echo \"$b,$a\"; done", "sed s/a/A/", "read x"]) + " <<" + ("-" if tabs else "") + (r.choice(["'%s'", '"%s"', "\\%s"]) % mark if q else mark) + tail] + body + [tabs + mark]
        if k == 11: return [pad + "echo a \\", "  " + self.word(1) + " # comment " + r.choice(["", "it's", "$(", '"'])]
        if k == 12: return ["", pad + "# " + r.choice(["note", "it's `", '"$('])]
        if k == 13: return [pad + "%s=$(" % self.var()] + self.block(d - 1, more) + [pad + ")"]
        return [pad + self.line(d)]


def structure(r):
    s = Script(r)
    head = r.choice(["", "", "", "x=%s\ny=%s" % (shlex.quote(r.choice(VALUES)), shlex.quote(r.choice(VALUES))), "set -- a 'b c' ''", "echo 'a b' > f; echo c:d > g", "set -e", "set -u", "IFS=:", "n=5", "trap 'echo bye $?' EXIT"])
    t = [head] if head else []
    t += ["x=%s" % shlex.quote(r.choice(VALUES)), "n=3 m=2", "echo 'l1 a:b' > f; echo two > g"]
    for _ in range(r.randint(1, 4)): t += s.command(3)
    t.append("echo \"$x|$y|$z|$n|$?|$#\"")
    return "sh", "\n".join(t) + r.choice(["", "\n"])


def traced(r):                                                           # set -x: no pipelines and no background, their order is not fixed
    while True:
        shell, t = structure(r)
        if " | " not in t: return shell, "set -x\n" + t


def expansion(r):                                                        # one word after the other
    s = Script(r)
    t = ["x=%s y=%s" % (shlex.quote(r.choice(VALUES)), shlex.quote(r.choice(VALUES))), "echo > f; echo > ab; echo > 'a b'; echo > .h"]
    if r.random() < .4: t.append("IFS=%s" % shlex.quote(r.choice([":", "", " ", ": ", "a", "\\", "\n", ",:", "b "])))
    t.append("set -- %s" % " ".join(shlex.quote(r.choice(VALUES)) for _ in range(r.randint(0, 3))))
    if r.random() < .1: t.append("unset IFS")
    for _ in range(r.randint(1, 3)): t.append(r.choice(["printf '<%%s>' %s; echo", "printf '<%%s>' %s; echo", "z=%s; printf '<%%s>' \"$z\"; echo", "case %s in a*) echo A;; ?) echo Q;; *) echo O;; esac", "for i in %s; do echo \"($i)\"; done"]) % (s.word(2)))
    return "sh", "\n".join(t)


def pattern(r, ere, depth=2, newline=False):                              # a regular expression GNU sed and grep understand
    out = ""
    for _ in range(r.randint(1, 3)):
        k = r.randint(0, 15)
        if k < 6: a = r.choice("aabbcd1")
        elif k == 6: a = "."
        elif k < 9: a = r.choice(["[ab]", "[^a]", "[a-c]", "[[:digit:]]", "[^[:alpha:]]", "[]a]", "[a-]", "[[:space:]b]", "[[:upper:]]"])
        elif k == 9: a = r.choice(["\\w", "\\W", "\\s", "\\S", "\\."])
        elif k == 10 and depth == 2: out += r.choice(["\\b", "\\<", "\\>", "\\B", "$" if ere else "\\b", "^" if ere else "\\<"]); continue
        elif k < 13 and depth > 0: a = (("(%s|%s)" if ere else "\\(%s\\|%s\\)") if r.random() < .5 else ("(%s%s)" if ere else "\\(%s%s\\)")) % (pattern(r, ere, depth - 1), r.choice(["", pattern(r, ere, 0)]))
        elif k == 13 and newline: a = "\\n"
        else: a = r.choice(["a", "b", " ", ":"])
        if r.random() < .35: a += r.choice(["*", "*", "+", "?", "{2}", "{1,2}", "{0,1}", "{2,}", "{,2}"] if ere else ["*", "*", "\\+", "\\?", "\\{2\\}", "\\{1,2\\}", "\\{2,\\}"])
        out += a
    return out


LINES = ["aa", "bb", "a2 b1", "cc", "end", "abab", "", "a b c", "Aa1", "x:y", " ab", "b  a", "aaa.bbb", "12", "a_b", "d", "ABC abc", "\\t|", "a-a"]


def source(r): return "printf " + shlex.quote("\n".join(l.replace("\\", "\\\\") for l in r.choices(LINES, k=r.randint(1, 7))) + r.choice(["\\n", "\\n", "\\n", ""]))


def sed(r):
    ere = r.random() < .5
    def rx(n=False):
        p = pattern(r, ere, newline=n)
        if r.random() < .15: p = "^" + p
        if r.random() < .15: p += "$"
        return p.replace("/", "")
    def address():
        k = r.randint(0, 11)
        return "" if k < 5 else r.choice(["1", "2", "3", "$", "1~2", "0~2", "2~3"]) if k < 8 else "/%s/%s" % (rx(), r.choice(["", "", "I"])) if k == 8 else "%s,%s" % (r.choice(["1", "2", "3", "/%s/" % rx()]), r.choice(["2", "3", "$", "+1", "+2", "~2", "/%s/" % rx()])) if k < 11 else "0,/%s/" % rx()
    def command(d):
        a = address() + r.choice(["", "", "", "!"])
        if a.startswith("0,") and a.endswith("!"): a = a[:-1]
        k = r.randint(0, 27)
        if k < 9: return "%ss/%s/%s/%s" % (a, rx(True), "".join(r.choice(["x", "&", "<&>", "", "\\n", "[", "\\u&", "\\U&\\E", "\\l&", "\\&", "\\L", "\\E", "-", "\\t"]) for _ in range(r.randint(0, 3))), r.choice(["", "", "g", "2", "p", "gp", "I", "2g", "Mg", "gI"]))
        if k == 9: return a + "y/abc1/xyz\\n/"
        if k < 20: return a + r.choice("ddpppPDNNnnhHgGxx=l")
        if k == 20 and "," not in a: return a + r.choice(["q", "Q", "q3", "Q2"])
        if k == 21: return a + r.choice(["a", "i", "c"]) + r.choice([" new", "\\  new", "\\\ntwo\\\nlines", " a\\tb"]) + "\n"
        if k == 22 and d > 0: return a + "{" + ";".join(command(d - 1) for _ in range(r.randint(1, 3))) + "\n}"
        if k == 23: return a + r.choice(["t", "T", "b"]) + r.choice(["", "e"])
        if k == 24: return a + r.choice(["r f", "R f", "w o", "W o"]) + "\n"
        return a + r.choice("pdz=")
    script = "".join(command(1) + r.choice([";", "\n"]) for _ in range(r.randint(1, 4))) + ":e"
    tail = r.choice(["", "", "", " | cat -A"])
    if r.random() < .15:
        return "sh", "%s > f; printf 'r1\\nr2' > g; sed %s%s%s f g; cat f; [ -f o ] && cat o" % (source(r), r.choice(["", "-n ", "-s ", "-i "]), "-E " if ere else "", shlex.quote(script))
    return "sh", "printf 'r1\\nr2' > f; %s | sed %s%s%s%s; [ -f o ] && cat o" % (source(r), r.choice(["", "", "-n "]), "-E " if ere else "", shlex.quote(script), tail)


def grep(r):
    kind = r.choice(["", "", "-E ", "-E ", "-F "])
    def rx():
        if kind == "-F ": return r.choice(["a", "ab", "b", " ", "a b", "", "1", "aa", "b1", ".", "A"])
        p = pattern(r, kind == "-E ")
        return ("^" if r.random() < .15 else "") + p + ("$" if r.random() < .15 else "")
    flags = "".join(r.sample(["-i ", "-v ", "-n ", "-c ", "-o ", "-w ", "-x ", "-b ", "-h ", "-H ", "-l ", "-L ", "-q ", "-s ", "-m1 ", "-m 2 ", "-A1 ", "-B1 ", "-C1 ", "-A 2 ", "--color=never "], r.choice([0, 1, 1, 2, 2, 3])))
    pats = shlex.quote(rx()) if r.random() < .8 else "-e %s -e %s" % (shlex.quote(rx()), shlex.quote(rx())) if r.random() < .6 else shlex.quote(rx() + "\n" + rx())
    if pats.startswith("'-") or pats.startswith("-") and not pats.startswith("-e"): pats = "-e " + pats
    if r.random() < .3: return "sh", "%s > f; %s > g; grep %s%s%s%s; echo $?" % (source(r), source(r), kind, flags, pats, r.choice([" f g", " f", " f nofile", " - f < g"]))
    return "sh", "%s | grep %s%s%s; echo $?" % (source(r), kind, flags, pats)


class Bash(Script):
    """The same with what bash adds. No arguments that are mistakes: their texts are compared with fixed cases."""
    def param(self, d, q):
        r = self.r
        k = r.randint(0, 19)
        v = r.choice("xyzw")
        if k < 8: return r.choice(["$x", "${y}", "$1", "$#", "$*", "$@", "${x:-d}", "${nope:-}", "${y:+s}", "${#x}", "${w#a}", "${x%%b*}", "${z-u}"])
        if k == 8: return "${%s:%s}" % (v, r.choice(["0:2", "1", "1:1", " -1", "0", ":2", "2:0", "$((1)):1"]))
        if k < 11: return "${%s/%s/%s}" % (v, r.choice(["a", "/a", "/ ", "#a", "%b", "/[ab]", "*", "/?", "#", "%"]), r.choice(["", "X", "$y", "\"q r\"", "-"]))
        if k == 11: return "${%s%s}" % (v, r.choice(["^", "^^", ",", ",,", "^^[ab]", "^a"]))
        if k == 12: return r.choice(["${arr[0]}", "${arr[1]}", "${arr[@]}", "${arr[*]}", "${#arr[@]}", "${arr[@]:1}", "${arr[@]:0:2}", "${arr[-1]}", "${!arr[@]}", "${arr[@]/a/b}", "${arr[@]#a}", "${#arr[0]}", "${arr[n%3]}"])
        if k == 13: return r.choice(["${!ref}", "${map[k]}", "${map[$x]-none}", "${#map[@]}"])
        return "$" + v

    def word(self, d=2):
        r = self.r
        k = r.randint(0, 29)
        if k == 0: return r.choice(["{a,b}", "x{1..3}", "{b,$x}c", "{a,\"b c\"}", "{1..5..2}", "{c..a}", "p{,q}", "{a,b}{1,2}", "{01..3}", "{a}", "{,}"])
        if k == 1: return r.choice(["$'a\\tb'", "$'\\x41'", "$'it\\'s'", "$\"$x\"", "$'\\101\\n'"])
        if k == 2: return "$((%s))" % r.choice(["n++", "++n", "n--", "2**n", "n**2", "n+=1,n*2", "arr[0]+1", "16#1f", "n>2?n:m", "(n,m)", "${#x}+n", "n%=2"])
        return super().word(d)

    def test(self, d=1):
        r = self.r
        k = r.randint(0, 9)
        if k < 3: return "[[ %s %s %s ]]" % (r.choice(["$x", '"$y"', "abc", "$z"]), r.choice(["==", "!=", "="]), r.choice(["a*", "*b", '"a*"', "[ab]*", "$y", "*", '"$x"', "?", "x"]))
        if k == 3: return "[[ %s =~ %s ]]" % (r.choice(["$x", '"$y"', "abc12"]), r.choice(["^a", "b$", "[0-9]+", "(a|b)c", "a.c", "^$", '"."', "(b)(c)"]))
        if k == 4: return "[[ %s ]]" % r.choice(["-n $x", "-z $y", "! -z $x && $y", "-f f || -f nofile", "$n -gt 2", "n -eq 3", "( a == b || $x ) && b < c", "-e f && ! -d f", "$x > $y"])
        if k == 5: return "((%s))" % r.choice(["n > 2", "n == 3", "n++", "0", "1", "n % 2", "n += 0", "m = n - 3"])
        return super().test(d)

    def simple(self, d):
        r = self.r
        k = r.randint(0, 39)
        if k == 0: return "arr=(%s)" % " ".join(self.word(1) for _ in range(r.randint(0, 3)))
        if k == 1: return "arr+=(%s)" % self.word(1)
        if k == 2: return "arr[%s]=%s" % (r.choice(["0", "1", "n%2", "${#arr[@]}"]), self.word(1))
        if k == 3: return "%s+=%s" % (self.var(), self.word(1))
        if k == 4: return "map[%s]=%s" % (r.choice(["k", "$x", '"a b"', "j"]), self.word(1))
        if k == 5: return r.choice(["((n++))", "((n+=2, m--))", "let n=n+1", "let 'm = n * 2'", "((n = n > 5 ? 0 : n))"])
        if k == 6: return "read -r %s <<< %s" % (r.choice(["x", "x y", "-a arr"]).replace("-r -a", "-ra"), self.word(1) if r.random() < .5 else '"$x $y"')
        if k == 7: return "printf -v %s '%s' %s" % (self.var(), r.choice(["%s-%s", "[%s]", "%q", "%03d", "%x"]) if False else r.choice(["%s-%s", "[%s]"]), self.word(1))
        if k == 8: return "cat <<< %s" % self.word(1)
        if k == 9: return "echo -%s %s" % (r.choice(["n", "e", "E", "ne"]), self.word(1))
        if k == 10: return "ref=%s" % self.var()
        t = super().simple(d)
        while any(b in t for b in ("nofoo", "readonly", "set -", "set +", "nofile", "<<", "shift", "unset", "#", "break", "continue", ":=", "getopts", "local")) or "=" in t.split(" ")[0] and "{x" in t: t = "echo " + self.word(d)
        return t

    def command(self, d, pad=""):
        r = self.r
        k = r.randint(0, 11) if d > 0 else 99
        if k == 0:
            self.n += 1; c = "i%d" % self.n
            self.loop += 1; body = self.block(d - 1, pad + "  "); self.loop -= 1
            return [pad + "for ((%s=0; %s<%d; %s++)); do" % (c, c, r.randint(0, 3), c)] + body + [pad + "done"]
        if k == 1: return [pad + "for e in \"${%s}\"; do echo \"($e)\"; done" % r.choice(["arr[@]", "!arr[@]", "arr[*]", "arr[@]:1"])]
        if k == 2:
            name = "g%d" % (len(self.names) + 1)
            if self.function or self.loop: return super().command(d, pad)
            self.function += 1; body = self.block(d - 1, pad + "  "); self.function -= 1
            return [pad + r.choice(["function %s {", "function %s() {", "%s() {"]) % name, pad + "  local x=%s y; y=$1" % self.word(0)] + body + [pad + "}", pad + name + " " + self.word(1)]
        return super().command(d, pad)


def bashscript(r):
    s = Bash(r, True)
    t = ["x=%s y=%s z=a.b w='aa bb'" % (shlex.quote(r.choice(VALUES)), shlex.quote(r.choice(VALUES))), "n=3 m=2 ref=x", "echo 'l1 a:b' > f; echo two > g; echo 3 > h", "arr=(a 'b c' ab); declare -A map=([k]=v)"]
    if r.random() < .15: t.append(r.choice(["IFS=:", "set -f", "shopt -s nullglob", "set -- p 'q r'"]))
    for _ in range(r.randint(1, 4)): t += s.command(2)
    t.append("echo \"$x|$y|$z|$n|$m|$?|${arr[*]}|${#map[@]}\"")
    return "bash", "\n".join(t)


BROKEN = ["if", "then", "else", "elif", "fi", "for i in a b", "do", "done", "while true", "until false", "case a in", "a)", "esac", ";;", "{", "}", "(", ")", "echo a", "echo b", "|", "||", "&&", ";", "&", "!", "\n", "f()", "x=1", ">f", "<f", "\"", "'", "`", "$(", "$((", "))", "${x", "}", "#", "\\", "in", "true", "<<E", "\nE\n", ">&2", "2>&1", "<>f", ">|f", "$x"]


def broken(r):                                                           # mostly not a script at all: texts and line numbers of the mistakes
    return "sh", " ".join(r.choice(BROKEN) for _ in range(r.randint(1, 8)))


SUITES = {"words": (words, 20000), "expansion": (expansion, 6000), "structure": (structure, 6000), "traced": (traced, 2000), "broken": (broken, 6000), "sed": (sed, 12000), "grep": (grep, 12000), "bash": (bashscript, 6000)}


def make(name, seed, count):
    fn, usual = SUITES[name]
    r = random.Random("%s %d" % (name, seed))
    for _ in range(count or usual): yield fn(r)
