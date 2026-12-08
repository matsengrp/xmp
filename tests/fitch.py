"""Independent Fitch scorer: gaps/N/? as missing, IUPAC ambiguity as uncertainty (PAUP GAPMODE=MISSING)."""
import sys, re
IUPAC = {'A':1,'C':2,'G':4,'T':8,'U':8,'R':5,'Y':10,'S':6,'W':9,'K':12,'M':3,'B':14,'D':13,'H':11,'V':7,'N':15,'-':15,'?':15,'X':15}
def read_phylip(path):
    lines = [l.rstrip('\n') for l in open(path) if l.strip()]
    n, m = map(int, lines[0].split())
    seqs = []
    for l in lines[1:1+n]:
        s = l[10:].replace(' ', '')
        assert len(s) == m, (path, len(s), m)
        seqs.append([IUPAC[c.upper()] for c in s])
    return seqs, m
def parse(nwk):
    toks = re.findall(r'\(|\)|,|[^(),;\s]+', nwk)
    def node(i):
        if toks[i] == '(':
            kids, i = [], i + 1
            while True:
                k, i = node(i); kids.append(k)
                if toks[i] == ',': i += 1
                elif toks[i] == ')': return kids, i + 1
        return int(toks[i]), i + 1
    return node(0)[0]
def score(tree, seqs, m):
    total = 0
    def post(t):
        nonlocal total
        if isinstance(t, int): return seqs[t-1]
        sets = [post(k) for k in t]
        cur = sets[0]
        for s in sets[1:]:
            new = []
            for a, b in zip(cur, s):
                x = a & b
                if x: new.append(x)
                else: new.append(a | b); total += 1
            cur = new
        return cur
    post(tree)
    return total
seqs, m = read_phylip(sys.argv[1])
scores = set()
for line in open(sys.argv[2]):
    for t in re.findall(r'\([^;]*\);', line):
        scores.add(score(parse(t), seqs, m))
print(sys.argv[1], 'distinct Fitch scores of output trees:', sorted(scores))
