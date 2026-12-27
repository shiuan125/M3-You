#!/usr/bin/env python3
"""
Cross-platform font path resolver for M3 You Python tooling scripts.

Resolution order:
1. Explicit CLI override (--font) or environment variable (M3_FONT_PATH)
2. Extra search directories from CLI (--font-dir) or environment variable (M3_FONT_DIR)
3. Project local fonts directory (tools/fonts/)
4. Garmin Connect IQ SDK font cache directory (Windows / macOS / Linux)
5. OS standard font directories:
   - Windows: %WINDIR%\\Fonts, %LOCALAPPDATA%\\Microsoft\\Windows\\Fonts
   - macOS:   /Library/Fonts, ~/Library/Fonts, /System/Library/Fonts, /System/Library/Fonts/Supplemental
   - Linux:   /usr/share/fonts, /usr/local/share/fonts, ~/.local/share/fonts
6. Fontconfig fallback (`fc-match`) when available on Unix/Linux/macOS
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys
from typing import Iterable, Sequence

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT_FONTS_DIR = os.path.join(BASE_DIR, "tools", "fonts")

# Global CLI overrides configurable by caller scripts
_CLI_FONT_PATH: str | None = None
_CLI_FONT_DIRS: list[str] = []


class FontNotFoundError(FileNotFoundError):
    """Raised when a required font cannot be resolved across all search locations."""


def configure_cli_overrides(
    font_path: str | None = None,
    font_dirs: Sequence[str] | str | None = None,
) -> None:
    """Register CLI --font / --font-dir overrides for subsequent resolve_font() calls."""
    global _CLI_FONT_PATH, _CLI_FONT_DIRS
    _CLI_FONT_PATH = font_path.strip() if font_path and font_path.strip() else None
    dirs: list[str] = []
    if isinstance(font_dirs, str):
        if font_dirs.strip():
            dirs.extend([d.strip() for d in font_dirs.split(os.pathsep) if d.strip()])
    elif font_dirs:
        for item in font_dirs:
            if item and item.strip():
                dirs.extend([d.strip() for d in item.split(os.pathsep) if d.strip()])
    _CLI_FONT_DIRS = dirs


def _split_env_dirs(env_var: str) -> list[str]:
    val = os.environ.get(env_var, "").strip()
    if not val:
        return []
    return [os.path.expanduser(p.strip()) for p in val.split(os.pathsep) if p.strip()]


def get_garmin_font_dirs() -> list[str]:
    """Return platform-specific Garmin Connect IQ font cache directories."""
    dirs: list[str] = []
    appdata = os.environ.get("APPDATA", "").strip()
    if appdata:
        dirs.append(os.path.join(appdata, "Garmin", "ConnectIQ", "Fonts"))
    home = os.path.expanduser("~")
    if sys.platform == "darwin":
        dirs.append(os.path.join(home, "Library", "Application Support", "Garmin", "ConnectIQ", "Fonts"))
    else:
        dirs.append(os.path.join(home, ".Garmin", "ConnectIQ", "Fonts"))
        dirs.append(os.path.join(home, ".local", "share", "Garmin", "ConnectIQ", "Fonts"))
    return dirs


def get_system_font_dirs() -> list[str]:
    """Return standard font directories for Windows, macOS, and Linux."""
    dirs: list[str] = []
    home = os.path.expanduser("~")

    # Windows (via environment variables — never hardcoded drive letters)
    windir = os.environ.get("WINDIR") or os.environ.get("SystemRoot") or ""
    if windir:
        dirs.append(os.path.join(windir, "Fonts"))
    localappdata = os.environ.get("LOCALAPPDATA", "")
    if localappdata:
        dirs.append(os.path.join(localappdata, "Microsoft", "Windows", "Fonts"))

    # macOS
    dirs.extend([
        "/Library/Fonts",
        os.path.join(home, "Library", "Fonts"),
        "/System/Library/Fonts",
        "/System/Library/Fonts/Supplemental",
    ])

    # Linux / BSD
    dirs.extend([
        "/usr/share/fonts",
        "/usr/local/share/fonts",
        os.path.join(home, ".local", "share", "fonts"),
        os.path.join(home, ".fonts"),
    ])

    return dirs


def get_search_dirs(
    extra_dirs: Sequence[str] | None = None,
    include_garmin: bool = True,
) -> list[str]:
    """Build ordered, deduplicated list of existing font search directories."""
    raw: list[str] = []
    if extra_dirs:
        raw.extend(extra_dirs)
    raw.extend(_CLI_FONT_DIRS)
    raw.extend(_split_env_dirs("M3_FONT_DIR"))
    raw.append(PROJECT_FONTS_DIR)
    if include_garmin:
        raw.extend(get_garmin_font_dirs())
    raw.extend(get_system_font_dirs())

    seen: set[str] = set()
    result: list[str] = []
    for d in raw:
        if not d:
            continue
        norm = os.path.normpath(os.path.expanduser(d))
        key = os.path.normcase(norm)
        if key not in seen and os.path.isdir(norm):
            seen.add(key)
            result.append(norm)
    return result


def _find_in_dir(directory: str, filenames: Sequence[str], recursive: bool = False) -> str | None:
    """Search directory (optionally recursively) for the first matching filename (case-insensitive)."""
    for fname in filenames:
        direct = os.path.join(directory, fname)
        if os.path.isfile(direct):
            return direct

    if not recursive:
        try:
            entries = {e.lower(): e for e in os.listdir(directory)}
        except OSError:
            return None
        for fname in filenames:
            hit = entries.get(fname.lower())
            if hit:
                full = os.path.join(directory, hit)
                if os.path.isfile(full):
                    return full
        return None

    target_order = [f.lower() for f in filenames]
    found_map: dict[str, str] = {}
    for root, _subdirs, files in os.walk(directory):
        for f in files:
            fl = f.lower()
            if fl in target_order and fl not in found_map:
                found_map[fl] = os.path.join(root, f)
                if fl == target_order[0]:
                    return found_map[fl]
    for fl in target_order:
        if fl in found_map:
            return found_map[fl]
    return None


def _fc_match_lookup(patterns: Iterable[str]) -> str | None:
    """Query fontconfig `fc-match` if installed on the system."""
    fc_bin = shutil.which("fc-match")
    if not fc_bin:
        return None
    for pat in patterns:
        try:
            proc = subprocess.run(
                [fc_bin, "-f", "%{file}", pat],
                capture_output=True,
                text=True,
                timeout=3,
                check=False,
            )
            candidate = proc.stdout.strip()
            if proc.returncode == 0 and candidate and os.path.isfile(candidate):
                return candidate
        except (OSError, subprocess.SubprocessError):
            continue
    return None


def resolve_font(
    candidates: Sequence[str],
    *,
    role: str = "font",
    source_hint: str = "system fonts or Google Fonts",
    fc_patterns: Sequence[str] = (),
    font_override: str | None = None,
    extra_dirs: Sequence[str] | None = None,
    include_garmin: bool = True,
    allow_global_override: bool = True,
) -> str:
    """
    Resolve a font file path across platforms.

    Raises FontNotFoundError with actionable guidance if no candidate is found.
    """
    # 1. Explicit per-call override, then CLI --font, then M3_FONT_PATH env var
    explicit_paths: list[tuple[str, str]] = []
    if font_override:
        explicit_paths.append(("override", font_override))
    if allow_global_override:
        if _CLI_FONT_PATH:
            explicit_paths.append(("--font", _CLI_FONT_PATH))
        env_font = os.environ.get("M3_FONT_PATH", "").strip()
        if env_font:
            explicit_paths.append(("M3_FONT_PATH", env_font))

    for src, p in explicit_paths:
        expanded = os.path.expanduser(p)
        if os.path.isfile(expanded):
            return expanded
        raise FontNotFoundError(
            f"Specified {src} font file for '{role}' does not exist: {expanded}\n"
            f"Please pass a valid .ttf/.otf/.ttc file path via --font or M3_FONT_PATH."
        )

    # 2. Search by candidate priority first; for each candidate, search directories in order
    #    (CLI --font-dir / M3_FONT_DIR -> tools/fonts -> Garmin SDK Fonts -> Windows -> macOS -> Linux).
    #    This ensures a local fallback like Roboto-Bold.ttf never shadows a higher-priority CJK or
    #    platform font (e.g. msjhbd.ttc / PingFang.ttc / Bionic_Bold.ttf) while still letting a
    #    matching file placed in tools/fonts/ override the system copy.
    search_dirs = get_search_dirs(extra_dirs=extra_dirs, include_garmin=include_garmin)
    dir_entries_cache: dict[str, tuple[bool, dict[str, str]]] = {}
    for fname in candidates:
        for d in search_dirs:
            norm_d = d.replace("\\", "/")
            recursive = (
                norm_d.startswith("/usr/")
                or norm_d.endswith("/.local/share/fonts")
                or norm_d.endswith("/.fonts")
            )
            if not recursive:
                cached = dir_entries_cache.get(d)
                if cached is None:
                    try:
                        entries = {e.lower(): e for e in os.listdir(d)}
                    except OSError:
                        entries = {}
                    dir_entries_cache[d] = (False, entries)
                else:
                    entries = cached[1]
                hit_name = entries.get(fname.lower())
                if hit_name:
                    full = os.path.join(d, hit_name)
                    if os.path.isfile(full):
                        return full
            else:
                hit = _find_in_dir(d, [fname], recursive=True)
                if hit:
                    return hit

    # 3. Fontconfig fallback (Linux / macOS with fontconfig)
    if fc_patterns:
        fc_hit = _fc_match_lookup(fc_patterns)
        if fc_hit:
            return fc_hit

    # 4. Actionable error message
    cand_list = ", ".join(candidates)
    raise FontNotFoundError(
        f"Unable to locate font for '{role}'.\n"
        f"  Searched filenames : {cand_list}\n"
        f"  Recommended source : {source_hint}\n"
        f"  How to fix         : Place the font in '{PROJECT_FONTS_DIR}', "
        f"or specify --font <path> / --font-dir <dir>, "
        f"or set environment variable M3_FONT_PATH / M3_FONT_DIR."
    )


def resolve_ui_bold_font(font_override: str | None = None, extra_dirs: Sequence[str] | None = None) -> str:
    return resolve_font(
        [
            "segoeuib.ttf",
            "Roboto-Bold.ttf",
            "RobotoCondensed-Bold.ttf",
            "SFNS.ttf",
            "HelveticaNeue.ttc",
            "Arial Bold.ttf",
            "DejaVuSans-Bold.ttf",
            "LiberationSans-Bold.ttf",
            "NotoSans-Bold.ttf",
        ],
        role="UI Bold (Latin)",
        source_hint="Windows Segoe UI Bold, Google Fonts Roboto-Bold.ttf, or DejaVu/Liberation Sans Bold",
        fc_patterns=("sans-serif:bold", "DejaVu Sans:bold", "Noto Sans:bold"),
        font_override=font_override,
        extra_dirs=extra_dirs,
    )


def resolve_ui_regular_font(font_override: str | None = None, extra_dirs: Sequence[str] | None = None) -> str:
    return resolve_font(
        [
            "segoeui.ttf",
            "Roboto-Regular.ttf",
            "Roboto-Bold.ttf",
            "SFNS.ttf",
            "HelveticaNeue.ttc",
            "Arial.ttf",
            "DejaVuSans.ttf",
            "LiberationSans-Regular.ttf",
            "NotoSans-Regular.ttf",
        ],
        role="UI Regular (Latin)",
        source_hint="Windows Segoe UI, Google Fonts Roboto-Regular.ttf, or DejaVu/Liberation Sans",
        fc_patterns=("sans-serif", "DejaVu Sans", "Noto Sans"),
        font_override=font_override,
        extra_dirs=extra_dirs,
    )


def resolve_arc_bold_font(font_override: str | None = None, extra_dirs: Sequence[str] | None = None) -> str:
    return resolve_font(
        [
            "Bionic_Bold.ttf",
            "Roboto-Bold.ttf",
            "segoeuib.ttf",
            "DejaVuSans-Bold.ttf",
            "LiberationSans-Bold.ttf",
            "NotoSans-Bold.ttf",
        ],
        role="Arc Bold (Bionic / Roboto)",
        source_hint="Garmin Connect IQ Fonts (Bionic_Bold.ttf) or tools/fonts/Roboto-Bold.ttf",
        fc_patterns=("sans-serif:bold",),
        font_override=font_override,
        extra_dirs=extra_dirs,
    )


def resolve_cjk_bold_font(font_override: str | None = None, extra_dirs: Sequence[str] | None = None) -> str:
    return resolve_font(
        [
            "msjhbd.ttc",
            "PingFang.ttc",
            "STHeiti Medium.ttc",
            "NotoSansTC-Bold.otf",
            "NotoSansCJK-Bold.ttc",
            "NotoSansCJKtc-Bold.otf",
            "wqy-zenhei.ttc",
            "segoeuib.ttf",
            "Roboto-Bold.ttf",
            "DejaVuSans-Bold.ttf",
        ],
        role="CJK Bold (Traditional Chinese)",
        source_hint="Windows Microsoft JhengHei Bold (msjhbd.ttc), macOS PingFang, or Google Noto Sans CJK TC Bold",
        fc_patterns=("Noto Sans CJK TC:bold", ":lang=zh-tw:bold", "sans-serif:bold"),
        font_override=font_override,
        extra_dirs=extra_dirs,
    )


def resolve_cjk_regular_font(font_override: str | None = None, extra_dirs: Sequence[str] | None = None) -> str:
    return resolve_font(
        [
            "msjh.ttc",
            "PingFang.ttc",
            "STHeiti Light.ttc",
            "NotoSansTC-Regular.otf",
            "NotoSansCJK-Regular.ttc",
            "NotoSansCJKtc-Regular.otf",
            "wqy-zenhei.ttc",
            "segoeui.ttf",
            "Roboto-Regular.ttf",
            "Roboto-Bold.ttf",
            "DejaVuSans.ttf",
        ],
        role="CJK Regular (Traditional Chinese)",
        source_hint="Windows Microsoft JhengHei (msjh.ttc), macOS PingFang, or Google Noto Sans CJK TC",
        fc_patterns=("Noto Sans CJK TC", ":lang=zh-tw", "sans-serif"),
        font_override=font_override,
        extra_dirs=extra_dirs,
    )
