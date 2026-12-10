"""
Une las letras extraídas del PDF con los audios y genera los datos de la app.

Uso:
    python tools/build_data.py <letras.json> <carpeta_mp3> <salida_json> [--audio-out DIR] [--kbps 32]

- Empareja cada mp3 con su alabanza comparando título (no solo número: en varios
  tramos la numeración del PDF y la de los audios está desfasada).
- Con --audio-out convierte cada mp3 a AAC mono (.m4a) con nombre ASCII
  (a001.m4a, a315A.m4a, e01.m4a, e21a.m4a).
- Escribe tools/reporte_emparejado.txt con los casos dudosos para revisarlos a mano.
"""
import argparse
import difflib
import json
import os
import re
import subprocess
import unicodedata
from concurrent.futures import ThreadPoolExecutor

AUDIO_RE = re.compile(r"^(\d+)\s*(?:-\s*([AB])\b)?[\s.\-]*(.*?)\s*\.mp3$", re.I)
ESTR_RE = re.compile(r"^estribillo\s+(\d+)\s*(?:\((\w)\))?\s*\.mp3$", re.I)


def norm(t):
    t = unicodedata.normalize("NFD", t.lower())
    t = "".join(c for c in t if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-z]+", " ", t).strip()


def sim(a, b):
    a, b = norm(a), norm(b)
    if not a or not b:
        return 0.0
    n = min(len(a), len(b))
    return max(difflib.SequenceMatcher(None, a, b).ratio(),
               difflib.SequenceMatcher(None, a[:n], b[:n]).ratio())


def scan_audio(folder):
    hymns, estr = {}, {}
    for f in os.listdir(folder):
        m = ESTR_RE.match(f)
        if m:
            key = m[1] + (m[2] or "").lower()
            estr[key] = {"file": f, "n": int(m[1]), "suffix": (m[2] or "").lower()}
            continue
        m = AUDIO_RE.match(f)
        if m:
            key = (int(m[1]), (m[2] or "").upper())
            hymns[key] = {"file": f, "title": m[3].strip(" .-")}
    return hymns, estr


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("lyrics")
    ap.add_argument("audio_dir")
    ap.add_argument("out")
    ap.add_argument("--audio-out")
    ap.add_argument("--kbps", type=int, default=32)
    args = ap.parse_args()

    pdf = json.load(open(args.lyrics, encoding="utf-8"))
    audio, estr = scan_audio(args.audio_dir)
    report = []
    pk_of = lambda h: (h["n"], h.get("suffix", ""))

    # Candidatos (audio, índice en PDF, puntaje) en una ventana de ±4 números
    cands = []
    for (an, asuf), a in audio.items():
        for i, h in enumerate(pdf):
            d = h["n"] - an
            if abs(d) > 4 or (asuf and h.get("suffix") not in (asuf, "")):
                continue
            s = sim(a["title"], h["title"]) if a["title"] else (1.0 if d == 0 and h.get("suffix", "") == asuf else 0)
            s -= abs(d) * 0.02  # a igualdad, preferir el mismo número
            if s >= 0.55:
                cands.append((s, (an, asuf), i))
    cands.sort(reverse=True)
    a2p, used_p = {}, set()
    for s, ak, i in cands:
        if ak in a2p or i in used_p:
            continue
        a2p[ak] = i
        used_p.add(i)
        if pk_of(pdf[i]) != ak:
            report.append(f"DESFASE  audio {ak[0]}{ak[1]} '{audio[ak]['title']}'  ->  PDF {pdf[i]['n']}{pdf[i].get('suffix','')} '{pdf[i]['title']}'  ({s:.2f})")

    entries, final_of = {}, {}
    for ak, a in audio.items():
        i = a2p.get(ak)
        h = pdf[i] if i is not None else None
        if h is None:
            report.append(f"SIN LETRA  audio {ak[0]}{ak[1]} '{a['title']}'")
        else:
            final_of[i] = ak
        entries[ak] = {
            "id": f"a{ak[0]}{ak[1]}", "kind": "alabanza", "n": ak[0], "suffix": ak[1],
            "title": h["title"] if h else (a["title"] or f"Alabanza {ak[0]}{ak[1]}"),
            "audio": f"a{ak[0]:03d}{ak[1]}.m4a", "src": a["file"],
            "stanzas": h["stanzas"] if h else [],
        }
    # Alabanzas del PDF sin audio: su número del PDF, o (si está ocupado por una errata) el siguiente
    # al de la alabanza anterior en el PDF.
    for i, h in enumerate(pdf):
        if i in used_p:
            continue
        key = pk_of(h)
        if key in entries and i > 0 and (i - 1) in final_of:
            alt = (final_of[i - 1][0] + 1, "")
            if alt not in entries:
                report.append(f"RENUMERADA  PDF {key[0]} '{h['title']}' -> {alt[0]} (errata en el PDF)")
                key = alt
        if key in entries:
            report.append(f"CHOQUE  PDF {key[0]}{key[1]} '{h['title']}' sin audio; el número ya lo usa '{entries[key]['title']}'")
            continue
        final_of[i] = key
        entries[key] = {"id": f"a{key[0]}{key[1]}", "kind": "alabanza", "n": key[0], "suffix": key[1],
                        "title": h["title"], "audio": None, "stanzas": h["stanzas"]}

    songs = [entries[k] for k in sorted(entries)]
    for key in sorted(estr, key=lambda k: (estr[k]["n"], estr[k]["suffix"])):
        e = estr[key]
        songs.append({"id": f"e{key}", "kind": "estribillo", "n": e["n"], "suffix": e["suffix"],
                      "title": f"Estribillo {e['n']}" + (f" ({e['suffix']})" if e["suffix"] else ""),
                      "audio": f"e{e['n']:02d}{e['suffix']}.m4a", "src": e["file"], "stanzas": []})

    if args.audio_out:
        os.makedirs(args.audio_out, exist_ok=True)
        import imageio_ffmpeg
        ff = imageio_ffmpeg.get_ffmpeg_exe()

        def conv(s):
            dst = os.path.join(args.audio_out, s["audio"])
            if os.path.exists(dst) and os.path.getsize(dst) > 0:
                return
            subprocess.run([ff, "-y", "-loglevel", "error", "-i", os.path.join(args.audio_dir, s["src"]),
                            "-vn", "-map_metadata", "-1", "-ac", "1", "-ar", "32000", "-c:a", "aac",
                            "-b:a", f"{args.kbps}k", "-movflags", "+faststart", dst], check=True)

        with ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as ex:
            list(ex.map(conv, [s for s in songs if s.get("audio")]))

    # Correcciones manuales de títulos (acentos y errores de captura).
    fixes = {}
    fix_path = os.path.join(os.path.dirname(__file__), "correcciones_titulos.tsv")
    if os.path.exists(fix_path):
        with open(fix_path, encoding="utf-8") as f:
            for line in f:
                if line.strip() and not line.startswith("#") and "\t" in line:
                    k, v = line.rstrip("\n").split("\t", 1)
                    fixes[k.strip()] = v.strip()
    for s in songs:
        s.pop("src", None)
        if s["id"] in fixes:
            s["title"] = fixes.pop(s["id"])
    for k in fixes:
        report.append(f"CORRECCION SIN USO  {k} (no existe ese id)")
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump({"version": 1, "songs": songs}, f, ensure_ascii=False, separators=(",", ":"))
    with open(os.path.join(os.path.dirname(__file__), "reporte_emparejado.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(sorted(report)))

    al = [s for s in songs if s["kind"] == "alabanza"]
    print(f"{len(al)} alabanzas ({sum(1 for s in al if s['audio'])} con audio, "
          f"{sum(1 for s in al if s['stanzas'])} con letra); {len(songs) - len(al)} estribillos")
    print(f"{len(report)} avisos en tools/reporte_emparejado.txt")


if __name__ == "__main__":
    main()
