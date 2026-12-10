"""Genera app/assets/data/himnario_en.json con las traducciones al inglés.

Fuentes (en tools/traducciones/):
  * titulos_en.tsv        -> id<TAB>título en inglés (todos los cantos)
  * letras_en_*.txt       -> letras traducidas, mismo formato que letras_es_*.txt:
        ## a1
        # v 1        (estrofa)   /   # c   (coro)
        línea…
    Cada estrofa debe tener EXACTAMENTE las mismas líneas que el español, para que
    la app pueda mostrar la letra bilingüe línea por línea.

Para preparar un nuevo bloque en español (p. ej. 26–60):
    python tools/build_en.py --dump 26 60
Eso crea tools/traducciones/letras_es_026-060.txt, que se traduce como letras_en_026-060.txt.

Uso normal:  python tools/build_en.py
"""
import argparse
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
TR = os.path.join(ROOT, 'traducciones')
ES_JSON = os.path.join(ROOT, '..', 'app', 'assets', 'data', 'himnario.json')
EN_JSON = os.path.join(ROOT, '..', 'app', 'assets', 'data', 'himnario_en.json')


def load_es():
    with open(ES_JSON, encoding='utf-8') as f:
        return json.load(f)['songs']


def parse_lyrics(path):
    """Devuelve {id: [[líneas estrofa 1], [líneas estrofa 2], …]}."""
    songs, cur, st = {}, None, None
    with open(path, encoding='utf-8') as f:
        for raw in f:
            line = raw.rstrip('\n').rstrip('\r')
            if line.startswith('## '):
                cur = line[3:].strip()
                songs[cur] = []
                st = None
            elif line.startswith('# '):
                st = []
                songs[cur].append(st)
            elif line.strip() and st is not None:
                st.append(line)
    return songs


def dump(first, last):
    songs = [s for s in load_es() if s['kind'] == 'alabanza' and first <= s['n'] <= last]
    out = os.path.join(TR, f'letras_es_{first:03d}-{last:03d}.txt')
    with open(out, 'w', encoding='utf-8') as f:
        for s in songs:
            f.write(f"## {s['id']}\n")
            for st in s['stanzas']:
                f.write('# ' + ('c' if st['type'] == 'chorus' else 'v ' + st['label']) + '\n')
                f.write('\n'.join(st['lines']) + '\n')
    print(f'{len(songs)} cantos -> {out}')


def build():
    es = {s['id']: s for s in load_es()}
    titles = {}
    with open(os.path.join(TR, 'titulos_en.tsv'), encoding='utf-8') as f:
        for line in f:
            if '\t' in line:
                k, v = line.rstrip('\n').split('\t', 1)
                titles[k.strip()] = v.strip()

    lyrics, problems = {}, []
    for path in sorted(glob.glob(os.path.join(TR, 'letras_en_*.txt'))):
        for sid, stanzas in parse_lyrics(path).items():
            src = es.get(sid)
            if not src:
                problems.append(f'{sid}: no existe en himnario.json')
                continue
            want = [len(st['lines']) for st in src['stanzas']]
            got = [len(st) for st in stanzas]
            if want != got:
                problems.append(f'{sid}: líneas por estrofa ES={want} EN={got}')
                continue
            lyrics[sid] = stanzas

    missing_titles = [k for k in es if k not in titles]
    out = {
        'version': 1,
        'status': 'borrador',
        'note': 'Traducción para entender el canto, no para cantarse. Pendiente de revisión.',
        'songs': {},
    }
    for sid in es:
        entry = {}
        if sid in titles:
            entry['title'] = titles[sid]
        if sid in lyrics:
            entry['stanzas'] = lyrics[sid]
        if entry:
            out['songs'][sid] = entry

    with open(EN_JSON, 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, separators=(',', ':'))

    print(f'Títulos: {len(titles)}/{len(es)}  ·  Letras traducidas: {len(lyrics)}')
    if missing_titles:
        print('Sin título en inglés:', ', '.join(missing_titles))
    for p in problems:
        print('AVISO', p)
    return 1 if problems else 0


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--dump', nargs=2, type=int, metavar=('DESDE', 'HASTA'))
    a = ap.parse_args()
    if a.dump:
        dump(*a.dump)
    else:
        sys.exit(build())
