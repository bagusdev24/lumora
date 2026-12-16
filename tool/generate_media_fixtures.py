"""Generate Phase 04 media import fixtures from the project-owned glacier image.

Requires macOS `sips` and `cwebp`. Run from the repository root:

    python3 tool/generate_media_fixtures.py
"""

import pathlib
import shutil
import struct
import subprocess
import tempfile
import zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/images/glacier.webp"
OUT = ROOT / "test/fixtures/media"


def sips(*args: str) -> None:
    subprocess.run(["sips", *args], check=True, capture_output=True)


def exif_app1(orientation: int) -> bytes:
    """Build a minimal big-endian EXIF APP1 segment with one orientation tag."""
    tiff = b"MM" + struct.pack(">HI", 42, 8)
    ifd = struct.pack(">H", 1) + struct.pack(">HHIHH", 0x0112, 3, 1, orientation, 0)
    ifd += struct.pack(">I", 0)
    payload = b"Exif\x00\x00" + tiff + ifd
    return b"\xff\xe1" + struct.pack(">H", len(payload) + 2) + payload


def png_chunk(kind: bytes, data: bytes) -> bytes:
    return (
        struct.pack(">I", len(data))
        + kind
        + data
        + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    )


def write_product_alpha(path: pathlib.Path) -> None:
    """A 64x48 RGBA product cutout: an opaque core, a 50% alpha ring, and a
    fully transparent surround with deliberately non-black RGB, so a renderer
    that ignores or double-applies source alpha is detectable."""
    width, height = 64, 48
    rows = []
    for y in range(height):
        row = bytearray([0])
        for x in range(width):
            dx, dy = x - 31.5, y - 23.5
            r2 = dx * dx + dy * dy
            if r2 < 14 * 14:
                row += bytes([210, 90 + x, 40 + y, 255])
            elif r2 < 18 * 18:
                row += bytes([210, 90 + x, 40 + y, 128])
            else:
                row += bytes([30, 200, 30, 0])
        rows.append(bytes(row))
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", ihdr)
    data += png_chunk(b"IDAT", zlib.compress(b"".join(rows), 9))
    data += png_chunk(b"IEND", b"")
    path.write_bytes(data)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        base = pathlib.Path(tmp) / "base.png"
        sips("-s", "format", "png", "-z", "80", "120", str(SOURCE), "--out", str(base))

        jpeg = OUT / "landscape.jpg"
        sips("-s", "format", "jpeg", "-s", "formatOptions", "85", str(base), "--out", str(jpeg))
        shutil.copy(base, OUT / "landscape.png")
        subprocess.run(
            ["cwebp", "-quiet", "-q", "80", str(base), "-o", str(OUT / "landscape.webp")],
            check=True,
        )
        sips("-s", "format", "heic", str(base), "--out", str(OUT / "landscape.heic"))
        sips("-s", "format", "gif", str(base), "--out", str(OUT / "landscape.gif"))

        data = jpeg.read_bytes()
        # Insert the EXIF segment directly after SOI. The stored pixels stay
        # 120x80; orientation 6 means "rotate 90 degrees clockwise to display".
        (OUT / "orientation_6.jpg").write_bytes(data[:2] + exif_app1(6) + data[2:])
        (OUT / "truncated.jpg").write_bytes(data[: len(data) // 2])

    (OUT / "not_an_image.jpg").write_bytes(b"This text file only uses an image extension.\n")

    # A structurally complete PNG whose header claims 30000x30000 pixels.
    ihdr = struct.pack(">IIBBBBB", 30000, 30000, 8, 2, 0, 0, 0)
    bomb = b"\x89PNG\r\n\x1a\n" + png_chunk(b"IHDR", ihdr)
    bomb += png_chunk(b"IDAT", zlib.compress(b"\x00")) + png_chunk(b"IEND", b"")
    (OUT / "dimension_bomb.png").write_bytes(bomb)
    write_product_alpha(OUT / "product_alpha.png")


if __name__ == "__main__":
    main()
