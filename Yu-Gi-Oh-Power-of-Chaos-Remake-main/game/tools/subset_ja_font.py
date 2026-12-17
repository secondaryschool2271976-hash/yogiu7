#!/usr/bin/env python3
"""Regenera assets/fonts/DroidSansFallback-ja-subset.ttf a partir del corpus de texto del juego.

POR QUE EXISTE
autoload/assets.gd cuelga esta fuente como respaldo del japones (JA_FALLBACK_PATH) y su comentario
decia que "lo regenera tools/subset_ja_font.py" - un archivo que no existia. Sin generador nadie
podia ensanchar la cara ni siquiera reproducirla, y por eso una cara que no cubre el corpus pudo
quedarse ahi: 133 kanji que el juego imprime salian como cajas de glifo ausente y no habia forma de
arreglarlo salvo a mano.

QUE HACE
Lee el corpus (game/assets/fonts/ja-corpus.txt), recorta la fuente completa de Droid Sans Fallback
a esos codepoints y escribe la cara que se embarca. El corpus es un archivo versionado a proposito:
asi la cara se puede reconstruir sin el pack de datos y un cambio de texto se ve como un diff de
pocas lineas en vez de como un binario distinto.

USO
  python3 game/tools/subset_ja_font.py                 # reconstruye la cara desde el corpus versionado
  python3 game/tools/subset_ja_font.py --check         # falla si la cara embarcada no cubre el corpus
  python3 game/tools/subset_ja_font.py --rescan        # rehace el corpus desde el arbol del juego
  python3 game/tools/subset_ja_font.py --rescan --pack /ruta/data.pck   # y ademas desde cards.json del pack

CUANDO SE CORRE
Cada vez que entre texto nuevo que el juego pueda imprimir (una carta, un dialogo, una cadena de UI):
--rescan, y luego el subset normal. Es barato - segundos - y --check lo puede correr cualquiera en
un gate para que una carta nueva con un caracter fuera del corpus no vuelva a salir en cajas.

FUENTE
Droid Sans Fallback, Apache License 2.0. La copia completa vive fuera del repo; --source apunta a
ella (por defecto la del sistema).
"""
import argparse
import glob
import json
import os
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

DEFAULT_SOURCE = "/usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf"
GAME_DIR = Path(__file__).resolve().parents[1]
DEFAULT_OUT = GAME_DIR / "assets/fonts/DroidSansFallback-ja-subset.ttf"
DEFAULT_CORPUS = GAME_DIR / "assets/fonts/ja-corpus.txt"

## Lo que el juego puede imprimir. Los .gd y .tscn entran porque las cadenas de UI viven ahi
## (PORT_LABELS de assets.gd es el caso que ya mordio: sus etiquetas japonesas son texto de pantalla).
SCAN_GLOBS = [
    "assets/cards/*.json",
    "translations/*.json",
    "translations/*.gd",
    "**/*.gd",
    "**/*.tscn",
    "**/*.cfg",
]

CORPUS_HEADER = """# Codepoints que el juego puede imprimir en japones, uno por linea en hexadecimal.
# Lo escribe game/tools/subset_ja_font.py --rescan; la cara DroidSansFallback-ja-subset.ttf se
# recorta a esta lista. Si una carta nueva trae un caracter que no esta aqui, sale como caja:
# corre --rescan y vuelve a generar.
"""


## Los rangos que esta cara tiene que cubrir. El resto del corpus (latin acentuado, griego,
## puntuacion arabe) lo cubren DejaVu y Noto Naskh, que van antes en la cadena: exigirselos a esta
## cara seria un check rojo sobre una cara correcta, que es peor que no tener check.
JA_RANGES = [
    (0x3000, 0x30FF),   # puntuacion CJK, hiragana, katakana
    (0x3400, 0x4DBF),   # CJK extension A
    (0x4E00, 0x9FFF),   # CJK unificado
    (0xF900, 0xFAFF),   # compatibilidad ideografica
    (0xFF00, 0xFFEF),   # formas de ancho completo
]
## La puntuacion general (guiones, comillas tipograficas, puntos suspensivos) NO entra: DejaVu la
## tiene y Droid Sans Fallback no, asi que pedirsela a esta cara seria pedirle lo que nunca tuvo.


def ja_required(cps: set) -> set:
    return {c for c in cps if any(a <= c <= b for a, b in JA_RANGES)}


def scan_tree() -> set:
    """Codepoints no ASCII de todo el texto del arbol del juego."""
    cps = set()
    seen = set()
    for pattern in SCAN_GLOBS:
        for path in glob.glob(str(GAME_DIR / pattern), recursive=True):
            if path in seen or not os.path.isfile(path):
                continue
            seen.add(path)
            try:
                text = open(path, encoding="utf-8", errors="ignore").read()
            except OSError:
                continue
            cps |= {ord(ch) for ch in text if ord(ch) > 127}
    return cps


def scan_pack(pack_path: str) -> set:
    """Codepoints del cards.json que vive dentro del pack de datos.

    El pack no se puede abrir con un lector de ZIP, pero su cards.json esta sin comprimir y se
    reconoce por sus claves: se toma la primera aparicion de "internal_id" y se decodifica el JSON
    desde el '[' anterior. Si el pack cambia de formato esto falla en voz alta en vez de devolver
    un corpus vacio en silencio.
    """
    data = open(pack_path, "rb").read()
    first = data.find(b'"internal_id"')
    if first < 0:
        raise SystemExit("%s: no encuentro cards.json (sin \"internal_id\")" % pack_path)
    start = data.rfind(b"[", max(0, first - 4096), first)
    if start < 0:
        raise SystemExit("%s: no encuentro el array de cards.json" % pack_path)
    window = data[start:start + 8_000_000].decode("utf-8", errors="ignore")
    rows, _ = json.JSONDecoder().raw_decode(window)
    cps = set()
    for row in rows:
        for field in ("names", "descriptions"):
            for value in (row.get(field) or {}).values():
                cps |= {ord(ch) for ch in str(value) if ord(ch) > 127}
    return cps


def read_corpus(path: Path) -> set:
    cps = set()
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        cps.add(int(line, 16))
    return cps


def write_corpus(path: Path, cps: set) -> None:
    lines = [CORPUS_HEADER]
    lines += ["%04X" % c for c in sorted(cps)]
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def build(source: str, out: Path, cps: set) -> dict:
    if not os.path.isfile(source):
        raise SystemExit(
            "%s no existe. La cara se recorta de Droid Sans Fallback completo (Apache 2.0);\n"
            "pasa --source con la ruta a DroidSansFallbackFull.ttf." % source)
    font = TTFont(source)
    have = set()
    for table in font["cmap"].tables:
        have |= set(table.cmap.keys())
    missing = sorted(c for c in cps if c not in have)
    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.notdef_outline = True
    options.recalc_bounds = True
    options.drop_tables += ["DSIG"]
    subsetter = subset.Subsetter(options=options)
    subsetter.populate(unicodes=cps)
    subsetter.subset(font)
    out.parent.mkdir(parents=True, exist_ok=True)
    font.save(str(out))
    return {
        "corpus": len(cps),
        "source_codepoints": len(have),
        "ja_missing_in_source": sorted(c for c in ja_required(cps) if c not in have),
        "missing_in_source": missing,
        "bytes": os.path.getsize(out),
        "glyphs": font["maxp"].numGlyphs,
    }


def check(out: Path, cps: set) -> int:
    if not out.is_file():
        print("FALTA la cara: %s" % out)
        return 1
    font = TTFont(str(out))
    have = set()
    for table in font["cmap"].tables:
        have |= set(table.cmap.keys())
    required = ja_required(cps)
    missing = sorted(c for c in required if c not in have)
    if missing:
        print("FALLA: la cara embarcada no cubre %d de los %d codepoints japoneses del corpus:"
              % (len(missing), len(required)))
        print("  " + " ".join("U+%04X" % c for c in missing[:40]) + (" ..." if len(missing) > 40 else ""))
        print("  " + "".join(chr(c) for c in missing[:40]))
        return 1
    print("ok  la cara cubre los %d codepoints japoneses del corpus (%d bytes, %d glifos)"
          % (len(required), os.path.getsize(out), font["maxp"].numGlyphs))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--source", default=DEFAULT_SOURCE, help="DroidSansFallbackFull.ttf completo")
    ap.add_argument("--out", default=str(DEFAULT_OUT))
    ap.add_argument("--corpus", default=str(DEFAULT_CORPUS))
    ap.add_argument("--pack", default="", help="data.pck del juego, para sumar el texto de las cartas")
    ap.add_argument("--rescan", action="store_true", help="rehacer el corpus desde el arbol")
    ap.add_argument("--check", action="store_true", help="solo verificar la cara embarcada")
    args = ap.parse_args()

    corpus = Path(args.corpus)
    out = Path(args.out)

    if args.rescan:
        cps = scan_tree()
        from_tree = len(cps)
        if args.pack:
            cps |= scan_pack(args.pack)
            print("pack: +%d codepoints de cards.json" % (len(cps) - from_tree))
        write_corpus(corpus, cps)
        print("corpus reescrito: %d codepoints -> %s" % (len(cps), corpus))
    else:
        cps = read_corpus(corpus)
        print("corpus: %d codepoints (%s)" % (len(cps), corpus))

    if args.check:
        return check(out, cps)

    info = build(args.source, out, cps)
    print("fuente: %s" % args.source)
    print("corpus %d codepoints, fuente %d" % (info["corpus"], info["source_codepoints"]))
    if info["ja_missing_in_source"]:
        print("FALLA: %d codepoints japoneses del corpus no existen en la fuente: %s"
              % (len(info["ja_missing_in_source"]),
                 " ".join("U+%04X" % c for c in info["ja_missing_in_source"][:20])))
        return 1
    if info["missing_in_source"]:
        print("aviso: %d codepoints del corpus no estan en la fuente (los cubren DejaVu o Noto): %s"
              % (len(info["missing_in_source"]), " ".join("U+%04X" % c for c in info["missing_in_source"][:20])))
    print("escrito %s: %d bytes, %d glifos" % (out, info["bytes"], info["glyphs"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
