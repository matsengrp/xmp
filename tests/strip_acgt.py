"""Write a PHYLIP copy keeping only columns where every taxon has A, C, G or T."""
import sys
lines = [l.rstrip('\r\n') for l in open(sys.argv[1]) if l.strip()]
n, m = map(int, lines[0].split())
names = [l[:10] for l in lines[1:1+n]]
seqs = [l[10:].replace(' ', '').upper() for l in lines[1:1+n]]
keep = [j for j in range(m) if all(s[j] in 'ACGT' for s in seqs)]
with open(sys.argv[2], 'w') as f:
    f.write(f"{n} {len(keep)}\n")
    for nm, s in zip(names, seqs):
        f.write(nm + ''.join(s[j] for j in keep) + "\n")
