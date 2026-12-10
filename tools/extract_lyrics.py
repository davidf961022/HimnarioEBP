"""
Extrae las alabanzas del himnario en PDF a JSON.

Uso:
    python tools/extract_lyrics.py AlabanzasEBPAudios/00Himnario.pdf app/assets/data/himnario.json

El PDF es apaisado con dos columnas por página. Cada alabanza empieza con
"N- TÍTULO EN MAYÚSCULAS"; las estrofas empiezan con su número y el coro con "CORO".
"""
import json
import re
import sys

import fitz  # pymupdf

JUNK = re.compile(r"sabes m.sica|pueda ayudar a grabar|facilitar su aprendizaje|contacto:|hotmail|ibook|"
                  r"por hno\.|san jos. del cabo|^el buen pastor\.?$", re.I)

PROPER = {
    "dios": "Dios", "jesús": "Jesús", "jesus": "Jesús", "cristo": "Cristo", "señor": "Señor",
    "jehová": "Jehová", "jehova": "Jehová", "espíritu": "Espíritu", "espiritu": "Espíritu",
    "israel": "Israel", "sión": "Sión", "sion": "Sión", "emmanuel": "Emmanuel", "jesucristo": "Jesucristo",
    "cordero": "Cordero", "rey": "Rey", "padre": "Padre", "salvador": "Salvador", "redentor": "Redentor",
    "jerusalén": "Jerusalén", "jerusalem": "Jerusalem", "david": "David", "abraham": "Abraham",
    "moisés": "Moisés", "moises": "Moisés", "biblia": "Biblia", "egipto": "Egipto", "canaán": "Canaán",
    "sinaí": "Sinaí", "maestro": "Maestro", "pastor": "Pastor", "creador": "Creador", "mesías": "Mesías",
}
WORD = re.compile(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+")


def clean(t):
    t = t.replace("[", "ti").replace("ﬁ", "fi").replace("ﬂ", "fl")
    t = re.sub(r"[­‐‑‒–—]+", "-", t)
    return " ".join(t.split())


def upper_ratio(t):
    letters = [c for c in t if c.isalpha()]
    if not letters:
        return 0.0
    return sum(c.isupper() for c in letters) / len(letters)


def sentence_case(t):
    """'HE AQUÍ QUE TU' -> 'He aquí que tu', conservando nombres propios conocidos."""
    low = t.lower()
    low = WORD.sub(lambda m: PROPER.get(m.group(0), m.group(0)), low)
    out, cap = [], True
    for c in low:
        if cap and c.isalpha():
            out.append(c.upper())
            cap = False
        else:
            out.append(c)
            if c in ".!?":
                cap = True
    return "".join(out)


def norm_title(t):
    return re.sub(r"[^a-z]", "", t.lower())


def page_lines(page):
    rows = []
    for b in page.get_text("dict")["blocks"]:
        for l in b.get("lines", []):
            t = clean("".join(s["text"] for s in l["spans"]))
            if not t:
                continue
            x, y = l["bbox"][0], l["bbox"][1]
            size = l["spans"][0]["size"]
            if y > 700 and re.fullmatch(r"\d+", t):  # número de página
                continue
            if JUNK.search(t) or l["spans"][0]["font"].startswith("Baskerv"):
                continue
            rows.append([0 if x < 505 else 1, y, x, t, size])
    rows.sort(key=lambda r: (r[0], r[1], r[2]))
    # Agrupa los fragmentos que están en la misma línea (número de estrofa + texto) y los ordena por x
    groups = []
    for r in rows:
        lone = re.fullmatch(r"\d{1,2}\s*-*", r[3]) or any(re.fullmatch(r"\d{1,2}\s*-*", g[3]) for g in groups[-1]) if groups else False
        if groups and groups[-1][0][0] == r[0] and abs(groups[-1][0][1] - r[1]) <= (9 if lone else 5):
            groups[-1].append(r)
        else:
            groups.append([r])
    out = []
    for g in groups:
        g.sort(key=lambda r: r[2])
        out.append((clean(" ".join(r[3] for r in g)), g[0][0], min(r[1] for r in g)))
    return fix_centered_markers(out)


MARK = re.compile(r"^(\d{1,2}(?:\s*-+)?|coro\s*:?)\s+(.*)$", re.I)


def fix_centered_markers(lines):
    """En algunas páginas el número de estrofa está centrado en vertical y queda en la 2.ª o 3.ª
    línea del bloque. Se separan bloques por el espacio vertical y se mueve el número al inicio."""
    out = list(lines)
    for col in (0, 1):
        idx = [i for i, l in enumerate(out) if l[1] == col]
        if len(idx) < 3:
            continue
        gaps = sorted(out[b][2] - out[a][2] for a, b in zip(idx, idx[1:]) if out[b][2] > out[a][2])
        if not gaps:
            continue
        step = gaps[len(gaps) // 3]
        blocks, curb = [], [idx[0]]
        for a, b in zip(idx, idx[1:]):
            if out[b][2] - out[a][2] > step * 1.6:
                blocks.append(curb)
                curb = []
            curb.append(b)
        blocks.append(curb)
        for blk in blocks:
            if len(blk) < 3 or MARK.match(out[blk[0]][0]) or HEADER_HINT.match(out[blk[0]][0]):
                continue
            for j in blk[1:3]:
                m = MARK.match(out[j][0])
                if m and not re.match(r"^\d{3}", out[j][0]):
                    t, c, y = out[j]
                    out[j] = (m.group(2), c, y)
                    t0, c0, y0 = out[blk[0]]
                    out[blk[0]] = (m.group(1) + " " + t0, c0, y0)
                    break
    return out


HEADER_HINT = re.compile(r"^(\d{3}|\d{1,2}\s*-+\s*[A-ZÁÉÍÓÚÑ¡¿]{2})")


HEADER = re.compile(r"^(\d{1,3})\s*(?:([AB])(?=\s*-))?\s*(-+)?\s*(.*)$")
STANZA = re.compile(r"^(\d{1,2})(?:(?:\s*-+\s*|\s+)(.*))?$")
CHORUS = re.compile(r"^(?:\d\s*(?:er|do|o)\.?\s*)?coro\s*:?\s*(.*)$", re.I)


def parse(pdf_path):
    doc = fitz.open(pdf_path)
    lines = []
    for pn, p in enumerate(doc):
        lines.extend((t, (pn, col), y) for t, col, y in page_lines(p))

    hymns, cur, expected = [], None, 1
    title_open, head_pos = False, None
    for i, (line, pos, y) in enumerate(lines):
        nxt = lines[i + 1][0] if i + 1 < len(lines) else ""
        header = None
        m = HEADER.match(line)
        if m:
            n, suffix, dash, rest = int(m.group(1)), m.group(2), m.group(3), m.group(4).strip()
            words = WORD.findall(rest)
            upper = upper_ratio(rest) >= 0.7
            if dash and words and (n >= 10 or upper) and expected - 6 <= n <= expected + 10:
                header = (n, suffix, rest)            # "12- TÍTULO", "300-Te Bendecimos", "56 –ME AMA" (errata)
            elif dash and not rest and expected <= n <= expected + 4:
                header = (n, suffix, rest)            # "7-" con el título en la línea siguiente
            elif suffix and words and expected - 1 <= n <= expected + 2:
                header = (n, suffix, rest)            # "315 A-Una noche soñaba"
            elif not dash and upper and (len(words) >= 2 or n == expected) and expected <= n <= expected + (4 if n >= 10 else 0):
                header = (n, suffix, rest)            # "618 TE LOAMOS OH DIOS"
            elif not dash and n == expected and n >= 100 and len(words) >= 3:
                header = (n, suffix, rest.rstrip(",;"))  # "226 Como oveja conduces tu pueblo,"
        elif cur is not None and upper_ratio(line) >= 0.9 and len(WORD.findall(line)) >= 2:
            if re.match(r"^-+\s*\S", line):
                header = (expected, None, line.lstrip("- "))      # "–EN LA BIBLIA..." sin número
            elif y < 60 and STANZA.match(nxt) and STANZA.match(nxt).group(1) == "1" and cur["stanzas"]:
                header = (expected, None, line)                   # título arriba de columna sin número
        if header:
            n, suffix, rest = header
            cur = {"n": n, "suffix": suffix or "", "title": rest, "stanzas": []}
            hymns.append(cur)
            expected = max(expected, n + 1)
            title_open, head_pos = True, (pos, y)
            continue
        if cur is None:
            continue
        # Título partido en dos líneas (justo debajo del encabezado)
        if title_open and not cur["stanzas"] and not STANZA.match(line) and not CHORUS.match(line) \
                and pos == head_pos[0] and 0 < y - head_pos[1] < 32 \
                and (not cur["title"] or upper_ratio(line) >= 0.9) \
                and not line.lower().startswith(cur["title"].lower()[:12] or "\0"):
            cur["title"] = (cur["title"] + " " + line).strip()
            continue
        title_open = False
        mc = CHORUS.match(line)
        ms = STANZA.match(line)
        if mc:
            cur["stanzas"].append({"type": "chorus", "label": "Coro", "lines": []})
            text = mc.group(1).strip()
        elif ms and int(ms.group(1)) <= 12:
            cur["stanzas"].append({"type": "verse", "label": ms.group(1), "lines": []})
            text = (ms.group(2) or "").strip()
        else:
            if not cur["stanzas"]:
                cur["stanzas"].append({"type": "verse", "label": "1", "lines": []})
            text = line
        if text:
            cur["stanzas"][-1]["lines"].append(text)

    # Mismo número y mismo título dos veces (p. ej. la 300): se queda la versión con más texto.
    # Los números repetidos con títulos distintos son erratas del PDF y se conservan; build_data.py
    # decide el número correcto comparando con los audios.
    out = []
    for h in hymns:
        prev = next((o for o in out if o["n"] == h["n"] and o["suffix"] == h["suffix"]), None)
        if prev and norm_title(prev["title"])[:10] == norm_title(h["title"])[:10]:
            if sum(len(x["lines"]) for x in h["stanzas"]) > sum(len(x["lines"]) for x in prev["stanzas"]):
                out[out.index(prev)] = h
            continue
        out.append(h)
    hymns = out
    CONNECT = {"de", "del", "la", "el", "los", "las", "que", "por", "y", "a", "en", "mi", "tu", "su", "al", "con", "oh", "es"}
    for h in hymns:
        st = h["stanzas"]
        last = (WORD.findall(h["title"]) or [""])[-1].lower()
        if last in CONNECT and st and st[0]["lines"] and len(WORD.findall(st[0]["lines"][0])) <= 3:
            h["title"] += " " + st[0]["lines"].pop(0)
        # Primera "estrofa" de una sola línea corta antes de la estrofa 1 real = resto del título
        if len(st) > 1 and st[0]["label"] == st[1]["label"] == "1" and len(st[0]["lines"]) == 1 \
                and len(WORD.findall(st[0]["lines"][0])) <= 3:
            h["title"] = (h["title"] + " " + st.pop(0)["lines"][0]).replace("…", "").strip()
        elif len(st) > 1 and st[0]["label"] == st[1]["label"] == "1":
            st[1]["lines"] = st.pop(0)["lines"] + st[1]["lines"]
    for h in hymns:
        t = h["title"].strip(" .…-,;")
        ws = WORD.findall(t)
        title_case = len(ws) >= 2 and sum(w[0].isupper() for w in ws) / len(ws) >= 0.7
        h["title"] = sentence_case(t) if upper_ratio(t) > 0.6 or title_case else t
        stanzas = []
        for s in h["stanzas"]:
            if not s["lines"]:
                continue
            if upper_ratio(" ".join(s["lines"])) > 0.85:
                s["lines"] = [sentence_case(x) for x in s["lines"]]
            stanzas.append(s)
        h["stanzas"] = stanzas
    return hymns


if __name__ == "__main__":
    hymns = parse(sys.argv[1])
    with open(sys.argv[2], "w", encoding="utf-8") as f:
        json.dump(hymns, f, ensure_ascii=False, indent=1)
    nums = [h["n"] for h in hymns]
    print("repetidos:", sorted({n for n in nums if nums.count(n) > 1}))
    missing = sorted(set(range(1, max(nums) + 1)) - set(nums))
    print(f"{len(hymns)} alabanzas, última {max(nums)}; faltan: {missing}")
    print("sin estrofas:", [h["n"] for h in hymns if not h["stanzas"]])
