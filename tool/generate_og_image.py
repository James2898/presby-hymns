#!/usr/bin/env python3
"""Render site/og-image.png (1200x630, <250 KB) from tool/og_image_template.html.

Requires Chrome/Chromium and Pillow (PIL). Run from the repository root:
    python3 tool/generate_og_image.py
"""

from __future__ import annotations

import base64
import io
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

REPO_ROOT = Path(__file__).resolve().parent.parent
TEMPLATE_PATH = REPO_ROOT / "tool" / "og_image_template.html"
LOGO_PATH = REPO_ROOT / "assets" / "images" / "app_logo.png"
OUTPUT_PATH = REPO_ROOT / "site" / "og-image.png"

TARGET_SIZE = (1200, 630)
MAX_BYTES = 250_000


def find_chrome() -> str:
    for candidate in ("google-chrome", "chromium", "chromium-browser"):
        resolved = shutil.which(candidate)
        if resolved:
            return resolved
    raise SystemExit("Error: google-chrome or chromium not found on PATH.")


def build_emblem_data_uri(logo_path: Path) -> str:
    """Crop the cross + sunburst emblem above the bottom wordmark."""
    im = Image.open(logo_path).convert("RGBA")
    cropped = im.crop((100, 75, 924, 830))
    side = max(cropped.size) + 40
    canvas = Image.new("RGBA", (side, side), (255, 255, 255, 255))
    offset = ((side - cropped.width) // 2, (side - cropped.height) // 2)
    canvas.paste(cropped, offset, cropped)
    canvas.thumbnail((240, 240), Image.Resampling.LANCZOS)
    buf = io.BytesIO()
    canvas.save(buf, format="PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode("ascii")


def main() -> int:
    chrome = find_chrome()
    template = TEMPLATE_PATH.read_text(encoding="utf-8")
    rendered_html = template.replace("{{EMBLEM_DATA_URI}}", build_emblem_data_uri(LOGO_PATH))

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.NamedTemporaryFile("w", suffix=".html", encoding="utf-8", delete=False) as tmp:
        tmp.write(rendered_html)
        tmp_path = Path(tmp.name)

    try:
        subprocess.run(
            [
                chrome,
                "--headless=new",
                "--disable-gpu",
                "--no-sandbox",
                "--hide-scrollbars",
                f"--window-size={TARGET_SIZE[0]},{TARGET_SIZE[1]}",
                f"--screenshot={OUTPUT_PATH}",
                tmp_path.as_uri(),
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    finally:
        tmp_path.unlink(missing_ok=True)

    im = Image.open(OUTPUT_PATH).convert("RGB")
    if im.size != TARGET_SIZE:
        im = im.resize(TARGET_SIZE, Image.Resampling.LANCZOS)
    im.save(OUTPUT_PATH, format="PNG", optimize=True)

    if OUTPUT_PATH.stat().st_size > MAX_BYTES:
        im.quantize(colors=256, method=Image.Quantize.MEDIANCUT).save(
            OUTPUT_PATH, format="PNG", optimize=True
        )

    final_size = OUTPUT_PATH.stat().st_size
    if final_size > MAX_BYTES:
        print(
            f"Error: {OUTPUT_PATH} is {final_size / 1024:.1f} KB (exceeds {MAX_BYTES // 1000} KB limit).",
            file=sys.stderr,
        )
        return 1

    print(f"Generated {OUTPUT_PATH.relative_to(REPO_ROOT)} ({TARGET_SIZE[0]}x{TARGET_SIZE[1]}, {final_size / 1024:.1f} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
