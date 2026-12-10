"""Vuelca cada línea del PDF con su página, columna y posición (para depurar)."""
import sys, fitz
d = fitz.open(sys.argv[1])
with open(sys.argv[2], "w", encoding="utf-8") as f:
    for pn, p in enumerate(d):
        rows = []
        for b in p.get_text("dict")["blocks"]:
            for l in b.get("lines", []):
                t = "".join(s["text"] for s in l["spans"])
                t = " ".join(t.split())
                if not t:
                    continue
                s = l["spans"][0]
                x, y = l["bbox"][0], l["bbox"][1]
                rows.append((0 if x < 505 else 1, round(y), round(x), round(s["size"]), s["font"][:10], t))
        rows.sort(key=lambda r: (r[0], r[1], r[2]))
        for r in rows:
            print(pn, *r, sep="|", file=f)
