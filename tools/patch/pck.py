#!/usr/bin/env python3
"""Read a Godot 4 .pck (GDPC) file table: path, size, md5, sha256 and the bytes.

Godot 4.4+ layout, verified against 4.7.2 exports:
  0x00 "GDPC" | u32 pack_format | u32 major | u32 minor | u32 patch | u32 flags
  0x18 u64 file_base          (where file data starts)
  0x20 u64 directory_offset   (where the file table starts)
  0x28 .. 0x70 reserved zeros
  file table: u32 count, then per file: u32 path_len | path | pad4 | u64 offset | u64 size
              | md5[16] | u32 flags
The md5 is the one the engine stores; sha256 is computed here because the manifest and the
chunk list use it.

Usage:
  python3 pck.py list  <pack>            # one line per file: size, sha256, path
  python3 pck.py verify <pack>           # re-hash every file and compare with the stored md5
  python3 pck.py extract <pack> <dir>    # write res:// paths under <dir>
"""
import hashlib
import os
import struct
import sys

HEADER_MAGIC = b"GDPC"


def read_pack(path):
    data = open(path, "rb").read()
    if data[:4] != HEADER_MAGIC:
        raise SystemExit(f"{path}: not a GDPC pack (first bytes {data[:4]!r})")
    fmt = struct.unpack_from("<I", data, 4)[0]
    engine = struct.unpack_from("<III", data, 8)
    flags = struct.unpack_from("<I", data, 20)[0]
    file_base = struct.unpack_from("<Q", data, 24)[0]
    if fmt >= 4:
        dir_offset = struct.unpack_from("<Q", data, 32)[0]
    else:
        dir_offset = 0x30  # older layouts put the table right after the header
    count = struct.unpack_from("<I", data, dir_offset)[0]
    pos = dir_offset + 4
    files = {}
    for _ in range(count):
        (plen,) = struct.unpack_from("<I", data, pos)
        pos += 4
        name = data[pos:pos + plen].rstrip(b"\x00").decode("utf8")
        pos += plen + (4 - plen % 4) % 4
        offset, size = struct.unpack_from("<QQ", data, pos)
        pos += 16
        md5 = data[pos:pos + 16].hex()
        pos += 16
        pos += 4  # per-file flags
        blob = data[file_base + offset: file_base + offset + size]
        files[name] = {
            "size": size,
            "md5": md5,
            "sha256": hashlib.sha256(blob).hexdigest(),
            "data": blob,
        }
    return {
        "path": path,
        "format": fmt,
        "engine": ".".join(str(n) for n in engine),
        "flags": flags,
        "files": files,
        "raw": data,
    }


def rel_path(pck_path):
    return pck_path[6:] if pck_path.startswith("res://") else pck_path


def main():
    cmd = sys.argv[1]
    pack = read_pack(sys.argv[2])
    if cmd == "list":
        print(f"# {pack['path']} format={pack['format']} engine={pack['engine']} files={len(pack['files'])}")
        for name in sorted(pack["files"]):
            e = pack["files"][name]
            print(f"{e['size']:>10} {e['sha256']} {name}")
    elif cmd == "verify":
        bad = [n for n, e in pack["files"].items()
               if hashlib.md5(e["data"]).hexdigest() != e["md5"]]
        print(f"checked={len(pack['files'])} md5_mismatched={len(bad)}")
        for name in bad:
            print("  MISMATCH", name)
        sys.exit(1 if bad else 0)
    elif cmd == "extract":
        out = sys.argv[3]
        for name, e in pack["files"].items():
            dest = os.path.join(out, rel_path(name))
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            open(dest, "wb").write(e["data"])
        print(f"extracted {len(pack['files'])} files to {out}")
    else:
        raise SystemExit(f"unknown command {cmd}")


if __name__ == "__main__":
    main()
