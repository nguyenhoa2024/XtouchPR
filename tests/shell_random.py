"""Random command lines for tests/shell_compare.py. Only text tools and files with fixed relative names."""
import random, shlex


def words(r):                                                            # expansion, quoting and small pipelines
    value = r.choice(["a b", "", "1:2", "  x  ", "abc", "a/b", "a-a", "A B C", "0"])
    args = r.choices(['"$x"', "$x", '"${x:-z}"', "'$x'", '"a $x"', '"${#x}"', '"${x}z"', '"$x:$x"', '"a b"', '""'], k=r.randint(1, 4))
    pipes = r.sample(["cat", "tr a-z A-Z", "head -2", "wc -c", "grep -v z", "cut -c1-3", "rev", "sed 's/a/b/g'"], r.randint(1, 2))
    return "sh", "x=%s; printf '<%%s>\\n' %s | %s" % (shlex.quote(value), " ".join(args), " | ".join(pipes))


SUITES = {"words": (words, 20000)}


def make(name, seed, count):
    fn, usual = SUITES[name]
    r = random.Random("%s %d" % (name, seed))
    for _ in range(count or usual): yield fn(r)
