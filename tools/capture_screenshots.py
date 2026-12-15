"""Capture README screenshots from the real Flutter web build.

Serves build/web on the next available port from a preferred one
(never kills whatever holds a port), seeds local-mode items and
the theme mode through localStorage exactly as
shared_preferences writes them, and captures four shots with
Playwright device descriptors: desktop (Desktop Chrome,
1440x900) and mobile (Pixel 7 viewport/DPR/touch/UA), each in
dark and light. These are emulated devices, not real hardware.

Writes screenshots/{desktop,mobile}-{dark,light}.png plus
screenshots/manifest.json (device, viewport, DPR, touch, user
agent, theme, commit) so a stale shot is detectable.

Usage (single line, PowerShell-safe):
    python3 tools/capture_screenshots.py
"""

from __future__ import annotations

import functools
import http.server
import json
import os
import socket
import subprocess
import sys
import threading
from datetime import datetime, timezone
from pathlib import Path

SHOTS = [
    ("desktop", "Desktop Chrome", {"width": 1440, "height": 900}, "dark"),
    ("desktop", "Desktop Chrome", {"width": 1440, "height": 900}, "light"),
    ("mobile", "Pixel 7", None, "dark"),
    ("mobile", "Pixel 7", None, "light"),
]
PREFERRED_PORT = 8773

SEED_ITEMS = [
    {
        "code": "3017620422003",
        "company": "Ferrero",
        "description": "Nutella",
        "size": "400 g",
    },
    {
        "code": "012345678905",
        "company": "Example Co",
        "description": "Example Widget",
        "size": "12 oz",
    },
    {
        "code": "737628064502",
        "company": "Example Foods",
        "description": "Thai Peanut Noodle Kit",
        "size": "155 g",
    },
    {
        "code": "4000417675217",
        "company": "Example Sweets",
        "description": "Chocolate Bar",
        "size": "100 g",
    },
]


def repo_root() -> Path:
    return Path(__file__).resolve().parent.parent


def find_available_port(preferred: int, attempts: int = 10) -> int:
    for port in range(preferred, preferred + attempts):
        with socket.socket() as sock:
            try:
                sock.bind(("127.0.0.1", port))
            except OSError:
                continue
            return port
    raise RuntimeError(f"no free port in {preferred}..{preferred + attempts - 1}")


def git_commit(root: Path) -> str:
    try:
        result = subprocess.run(
            ["git", "-C", str(root), "rev-parse", "HEAD"],
            capture_output=True,
            text=True,
            timeout=10,
        )
        if result.returncode == 0:
            return result.stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        pass
    return "unknown"


def seed_script(theme: str) -> str:
    # shared_preferences on web stores each value JSON-encoded
    # under a "flutter." prefix.
    # The app stores the items as a JSON string; shared_preferences
    # JSON-encodes that string again, and the JS literal below is
    # a third layer. Theme mode is a plain string: two layers.
    items = json.dumps(json.dumps(json.dumps(SEED_ITEMS)))
    mode = json.dumps(json.dumps(theme))
    return (
        f"localStorage.setItem('flutter.barcode_wizard/items/v1', {items});"
        f"localStorage.setItem('flutter.barcode_wizard/theme_mode', {mode});"
    )


def main() -> int:
    root = repo_root()
    build_dir = root / "build" / "web"
    if not (build_dir / "index.html").exists():
        print("build/web missing; run: flutter build web --release")
        return 1
    try:
        from playwright.sync_api import sync_playwright
    except ImportError:
        print("Playwright is not installed; screenshots not captured.")
        return 1

    port = find_available_port(PREFERRED_PORT)
    handler = functools.partial(
        http.server.SimpleHTTPRequestHandler, directory=str(build_dir)
    )
    server = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    url = f"http://127.0.0.1:{port}/"
    print(f"Serving build/web at {url}")

    out_dir = root / "screenshots"
    out_dir.mkdir(exist_ok=True)
    manifest = {
        "captured_at": datetime.now(timezone.utc).isoformat(),
        "commit": git_commit(root),
        "source": "flutter build web --release, served locally",
        "emulation": "Playwright device descriptors; not real hardware",
        "shots": [],
    }
    try:
        with sync_playwright() as playwright:
            executable = os.environ.get("PLAYWRIGHT_CHROMIUM_EXECUTABLE")
            args = ["--no-sandbox"]
            proxy = os.environ.get("CHROMIUM_PROXY")
            if proxy:
                # Headless Chromium behind a MITM egress proxy
                # needs the proxy (and its CA tolerated) to fetch
                # CanvasKit from the Flutter CDN.
                args += [f"--proxy-server={proxy}",
                         "--ignore-certificate-errors"]
            browser = playwright.chromium.launch(
                executable_path=executable or None,
                args=args,
            )
            for form, device_name, viewport, theme in SHOTS:
                device = dict(playwright.devices[device_name])
                if viewport is not None:
                    device["viewport"] = viewport
                context = browser.new_context(**device)
                context.add_init_script(seed_script(theme))
                page = context.new_page()
                page.goto(url, wait_until="networkidle")
                # Flutter web renders to canvas; give the first
                # frames and the seeded list time to settle.
                page.wait_for_timeout(6000)
                filename = f"{form}-{theme}.png"
                page.screenshot(path=str(out_dir / filename))
                size = (out_dir / filename).stat().st_size
                if size < 15000:
                    raise RuntimeError(
                        f"{filename} is only {size} bytes; the app "
                        "likely did not render (CanvasKit CDN "
                        "unreachable? see CHROMIUM_PROXY)"
                    )
                manifest["shots"].append(
                    {
                        "file": filename,
                        "device": device_name,
                        "viewport": device["viewport"],
                        "device_scale_factor": device.get(
                            "device_scale_factor", 1
                        ),
                        "is_mobile": device.get("is_mobile", False),
                        "has_touch": device.get("has_touch", False),
                        "user_agent": device.get("user_agent", ""),
                        "theme": theme,
                    }
                )
                print(f"captured {filename}")
                context.close()
            browser.close()
    finally:
        server.shutdown()
    (out_dir / "manifest.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
    )
    print(f"manifest written at commit {manifest['commit']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
