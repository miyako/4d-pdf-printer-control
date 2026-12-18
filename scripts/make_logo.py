#!/usr/bin/env python3
"""Derive the shipping logo pair from assets/logo-source.png.

The source artwork is an arbitrary high-resolution PNG. This writes the
canonical assets/logo.png (512x512 8-bit RGBA, center-cropped to a square and
downsampled with Lanczos) and assets/logo.svg (64x64 PNG-in-SVG whose data URI
is byte-identical to logo.png). Run generate_icons.py afterwards to copy the
pair into the component's Resources and validate both files.
"""
import argparse
import base64
import io
from pathlib import Path
import sys

from PIL import Image, UnidentifiedImageError

ROOT = Path(__file__).resolve().parents[1]
SOURCE = "logo-source.png"
ICON_SIZE = 512


def render_png(source):
    """Center-crop the source to a square and downsample it to the icon size."""
    image = Image.open(source)
    image.load()
    rgba = image.convert("RGBA")
    width, height = rgba.size
    edge = min(width, height)
    left = (width - edge) // 2
    top = (height - edge) // 2
    if (width, height) != (edge, edge):
        rgba = rgba.crop((left, top, left + edge, top + edge))
    icon = rgba.resize((ICON_SIZE, ICON_SIZE), Image.LANCZOS)
    buffer = io.BytesIO()
    icon.save(buffer, format="PNG", optimize=True)
    return buffer.getvalue()


def render_svg(png):
    payload = base64.b64encode(png).decode("ascii")
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'xmlns:xlink="http://www.w3.org/1999/xlink" '
        'width="64" height="64" viewBox="0 0 64 64">\n'
        '  <image width="64" height="64" xlink:href="data:image/png;base64,' + payload + '"/>\n'
        "</svg>\n"
    ).encode("utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    assets = args.root.resolve() / "assets"
    source = assets / SOURCE
    try:
        png = render_png(source)
        svg = render_svg(png)
    except (OSError, ValueError, UnidentifiedImageError) as error:
        print("cannot derive icons from " + str(source) + ": " + str(error), file=sys.stderr)
        return 1
    (assets / "logo.png").write_bytes(png)
    (assets / "logo.svg").write_bytes(svg)
    print("wrote " + str(assets / "logo.png") + " and " + str(assets / "logo.svg"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
