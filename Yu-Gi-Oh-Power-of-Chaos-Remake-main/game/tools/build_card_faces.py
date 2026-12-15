#!/usr/bin/env python3
"""Escribe cada cara de carta como su propio archivo, para que un parche lleve solo lo que cambio.

POR QUE
assets/cards/arabic_cards.zip es UN solo archivo de 25 MB con 2.005 caras dentro (webp, mediana
11 KB). Cambiar una cara cambia los bytes del zip entero, asi que un parche de contenido de cartas
arrastra los 25 MB: medido 2026-12-14, un parche real de 1.10.3 a main costo 30.577.116 B y el zip
era 25.145.611 de ellos. Con las caras sueltas, un lote de veinte caras viaja como unos 220 KB.

LA EXTENSION ES .webpbin, NO .webp, Y ES A PROPOSITO
Godot importa .webp y lo convierte en .ctex; el archivo crudo entonces no viaja en el pack y
FileAccess no lo ve en la build exportada. Con una extension que el importador ignora y que el
include_filter del preset incluye (assets/cards/faces/*), el byte llega tal cual y el loader lo
decodifica con el mismo camino en memoria que ya usa para las caras privadas.

EL ZIP NO SE BORRA
Sigue siendo el respaldo: si una cara no esta suelta, el loader la busca en el zip como siempre. Eso
permite migrar sin una bandera y sin un dia en que el juego se quede sin caras.

Uso:
  python3 game/tools/build_card_faces.py --zip game/assets/cards/arabic_cards.zip \
      --out game/assets/cards/faces
  python3 game/tools/build_card_faces.py --zip ... --out ... --check
"""
import argparse
import os
import zipfile

IMAGE_EXTS = {".webp", ".png", ".jpg", ".jpeg", ".bmp"}
OUT_EXT = ".webpbin"
MANIFEST_NAME = "stems.txt"


def faces(zip_path):
    with zipfile.ZipFile(zip_path) as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            ext = os.path.splitext(info.filename)[1].lower()
            if ext not in IMAGE_EXTS:
                continue
            stem = os.path.splitext(os.path.basename(info.filename))[0].lower()
            yield stem, info.filename, z.read(info.filename)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--zip", required=True)
    ap.add_argument("--out", default="")
    ap.add_argument("--check", action="store_true", help="verify coverage only, write nothing")
    args = ap.parse_args()

    written = 0
    total = 0
    missing = []
    stems = []
    for stem, entry, data in faces(args.zip):
        total += len(data)
        if args.check:
            if args.out and not os.path.isfile(os.path.join(args.out, stem + OUT_EXT)):
                missing.append(entry)
            continue
        os.makedirs(args.out, exist_ok=True)
        with open(os.path.join(args.out, stem + OUT_EXT), "wb") as f:
            f.write(data)
        stems.append(stem)
        written += 1

    if args.check:
        if missing:
            print("MISSING %d face files" % len(missing))
            for entry in missing[:20]:
                print("  ", entry)
            return 1
        print("OK every entry in the archive has a face file")
        return 0

    # El manifiesto es lo que hace que el chequeo no sea vacio: con el archivo borrado la lista de
    # cartas que deben existir tiene que seguir en algun lado, y el archivo ya no esta.
    with open(os.path.join(args.out, MANIFEST_NAME), "w", encoding="utf8", newline="\n") as f:
        f.write("\n".join(sorted(stems)) + "\n")
    print("wrote %d face files, %d bytes of image data -> %s (manifest %s)" % (
        written, total, args.out, MANIFEST_NAME))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
