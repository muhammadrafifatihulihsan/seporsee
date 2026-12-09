#!/usr/bin/env python3
"""Compress knowledge PDFs before uploading to object storage (R2/S3) while keeping text intact."""

from __future__ import annotations

import io
import shutil
import sys
from pathlib import Path

import pymupdf
from PIL import Image


def compress_pdf(src: Path, dst: Path, max_image_dim: int = 1000, jpeg_quality: int = 58) -> tuple[int, int]:
    """Compress embedded raster images and PDF streams without altering text layers."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    doc = pymupdf.open(src)
    seen_xrefs: set[int] = set()
    try:
        for page in doc:
            for img in page.get_images(full=True):
                xref = img[0]
                if xref in seen_xrefs:
                    continue
                seen_xrefs.add(xref)
                try:
                    extracted = doc.extract_image(xref)
                except Exception:
                    continue
                raw = extracted.get("image")
                if not raw or len(raw) < 25_000:
                    continue
                try:
                    with Image.open(io.BytesIO(raw)) as pil_img:
                        rgb = pil_img.convert("RGB")
                        if max(rgb.size) > max_image_dim:
                            rgb.thumbnail((max_image_dim, max_image_dim), Image.Resampling.LANCZOS)
                        buf = io.BytesIO()
                        rgb.save(buf, format="JPEG", quality=jpeg_quality, optimize=True)
                        compressed = buf.getvalue()
                        if len(compressed) < len(raw) * 0.85:
                            page.replace_image(xref, stream=compressed)
                except Exception:
                    continue

        doc.save(
            dst,
            garbage=4,
            deflate=True,
            deflate_images=True,
            deflate_fonts=True,
            clean=True,
        )
    finally:
        doc.close()

    before = src.stat().st_size
    after = dst.stat().st_size
    if after >= before:
        shutil.copy2(src, dst)
        after = before
    return before, after


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print("Usage: python scripts/compress-knowledge-pdf.py <input.pdf> <output.pdf>", file=sys.stderr)
        return 2
    src = Path(argv[1])
    dst = Path(argv[2])
    if not src.is_file():
        print(f"Input PDF not found: {src}", file=sys.stderr)
        return 1
    before, after = compress_pdf(src, dst)
    ratio = (1 - after / before) * 100 if before > 0 else 0.0
    print(f"{src.name}: {before:,} -> {after:,} bytes ({ratio:.1f}% smaller)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
