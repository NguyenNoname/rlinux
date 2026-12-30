#!/usr/bin/env python3
"""Bar theme controller for Quickshell.

Owns the bar-theme.json state file consumed by shared/Theme.qml.

Modes (schema 2):
  theme      full palette from Gruvbox or a Catppuccin flavor
  wallpaper  Gruvbox surfaces + accent sampled from the current wallpaper
  custom     Gruvbox surfaces + accent chosen by hand
"""

from __future__ import annotations

import colorsys
import json
import os
import re
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

HOME = Path.home()
SHELL_DIR = Path(__file__).resolve().parent.parent
STATE_PATH = HOME / ".config/quickshell/generated/bar-theme.json"
CATALOG_PATH = SHELL_DIR / "shared/catppuccin.json"
WALLPAPER_DIR = HOME / "Pictures/Wallpapers"
WALLPAPER_EXTS = {".png", ".jpg", ".jpeg", ".webp"}

BAR_BG = "#1d2021"
GRUVBOX_ACCENT = "#5fb3a1"
DEFAULT_CUSTOM = "#588cb2"
MIN_CONTRAST = 4.5
SCHEMA = 2

THEME_IDS = (
    "gruvbox",
    "catppuccin-latte",
    "catppuccin-frappe",
    "catppuccin-macchiato",
    "catppuccin-mocha",
)

HEX_RE = re.compile(r"^#?([0-9a-fA-F]{6})$")
CATALOG: dict | None = None


def normalize_hex(value: str | None) -> str | None:
    if not isinstance(value, str):
        return None
    match = HEX_RE.fullmatch(value.strip())
    if not match:
        return None
    return "#" + match.group(1).lower()


def luminance(color: str) -> float:
    channels = [int(color[index:index + 2], 16) / 255 for index in (1, 3, 5)]
    linear = [
        value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4
        for value in channels
    ]
    return sum(value * weight for value, weight in zip(linear, (0.2126, 0.7152, 0.0722)))


def contrast(first: str, second: str) -> float:
    bright, dark = sorted((luminance(first), luminance(second)), reverse=True)
    return (bright + 0.05) / (dark + 0.05)


def derive_accent(seed: str, background: str = BAR_BG) -> str:
    """Keep hue/saturation, move lightness until readable on the background."""
    seed = normalize_hex(seed) or "#ffffff"
    if contrast(seed, background) >= MIN_CONTRAST:
        return seed

    hue, lightness, saturation = colorsys.rgb_to_hls(
        *(int(seed[index:index + 2], 16) / 255 for index in (1, 3, 5))
    )

    if luminance(background) > 0.4:
        failing, passing = 0.0, lightness
    else:
        failing, passing = lightness, 1.0

    result = seed
    for _ in range(32):
        candidate = (failing + passing) / 2
        rgb = colorsys.hls_to_rgb(hue, candidate, saturation)
        color = "#%02x%02x%02x" % tuple(round(value * 255) for value in rgb)
        if contrast(color, background) >= MIN_CONTRAST:
            result = color
            if luminance(background) > 0.4:
                failing = candidate
            else:
                passing = candidate
        else:
            if luminance(background) > 0.4:
                passing = candidate
            else:
                failing = candidate
    return result


def load_catalog() -> dict:
    global CATALOG
    if CATALOG is not None:
        return CATALOG
    try:
        data = json.loads(CATALOG_PATH.read_text())
        if isinstance(data, dict) and isinstance(data.get("flavors"), dict):
            CATALOG = data
            return CATALOG
    except (OSError, ValueError):
        pass
    CATALOG = {}
    return CATALOG


def flavor_for(theme_id: str) -> dict | None:
    if not theme_id.startswith("catppuccin-"):
        return None
    key = theme_id[len("catppuccin-"):]
    flavor = load_catalog().get("flavors", {}).get(key)
    return flavor if isinstance(flavor, dict) else None


def default_accent_for(theme_id: str) -> str:
    flavor = flavor_for(theme_id)
    if flavor:
        accents = flavor.get("accents", {})
        default = flavor.get("defaultAccent", "mauve")
        if default in accents:
            value = normalize_hex(accents[default].get("hex"))
            if value:
                return value
    return GRUVBOX_ACCENT


def resolve_accent(seed: str | None, theme_id: str) -> str:
    seed = normalize_hex(seed) or default_accent_for(theme_id)
    flavor = flavor_for(theme_id)
    if flavor:
        for accent in flavor.get("accents", {}).values():
            if normalize_hex(accent.get("hex")) == seed:
                on_base = normalize_hex(accent.get("onBase"))
                if on_base:
                    return on_base
        background = normalize_hex(flavor.get("colors", {}).get("base")) or BAR_BG
    else:
        background = BAR_BG
    return derive_accent(seed, background)


def default_theme_accents() -> dict[str, str]:
    result = {"gruvbox": GRUVBOX_ACCENT}
    for theme_id in THEME_IDS[1:]:
        result[theme_id] = default_accent_for(theme_id)
    return result


def current_wallpaper(state: dict) -> str | None:
    try:
        output = subprocess.run(
            ["awww", "query"], capture_output=True, text=True, timeout=3
        ).stdout
        for line in output.splitlines():
            match = re.search(r"image:\s*(.+?)\s*$", line)
            if match and Path(match.group(1)).is_file():
                return match.group(1)
    except (OSError, subprocess.SubprocessError):
        pass

    stored = state.get("wallpaper")
    if isinstance(stored, str) and Path(stored).is_file():
        return stored

    candidates = [
        path for path in WALLPAPER_DIR.glob("*")
        if path.is_file() and path.suffix.lower() in WALLPAPER_EXTS
    ]
    if not candidates:
        return None
    return str(max(candidates, key=lambda path: path.stat().st_mtime))


def normalize_state(raw: dict | None) -> dict:
    data = raw if isinstance(raw, dict) else {}
    old_schema = int(data.get("schema") or 1)
    old_mode = data.get("mode")

    mode = data.get("mode")
    if mode not in ("theme", "wallpaper", "custom"):
        mode = "wallpaper" if mode == "picker" else "theme"

    theme_id = data.get("theme") if data.get("theme") in THEME_IDS else "gruvbox"
    if mode != "theme":
        theme_id = "gruvbox"

    last_theme = data.get("lastTheme") if data.get("lastTheme") in THEME_IDS else theme_id
    if mode != "theme" and last_theme not in THEME_IDS:
        last_theme = "gruvbox"

    theme_accents = default_theme_accents()
    stored_accents = data.get("themeAccents")
    if isinstance(stored_accents, dict):
        for key, value in stored_accents.items():
            if key in THEME_IDS:
                seed = normalize_hex(value)
                if seed:
                    theme_accents[key] = seed

    raw_accent = normalize_hex(data.get("accent"))
    raw_seed = normalize_hex(data.get("accentSeed"))
    custom_accent = normalize_hex(data.get("customAccent")) or raw_accent or DEFAULT_CUSTOM

    if old_schema < SCHEMA:
        # v1 -> v2
        if old_mode == "picker":
            mode = "wallpaper"
            theme_id = "gruvbox"
            last_theme = "gruvbox"
        else:
            mode = "theme"
            theme_id = "gruvbox"
            last_theme = "gruvbox"
        if raw_accent and normalize_hex(data.get("accent")) == raw_accent:
            custom_accent = raw_accent

    seed = raw_seed or raw_accent or theme_accents.get(theme_id) or default_accent_for(theme_id)

    if mode == "theme":
        if theme_id == "gruvbox":
            accent = raw_accent or GRUVBOX_ACCENT
            if old_schema < SCHEMA:
                accent = GRUVBOX_ACCENT
                seed = GRUVBOX_ACCENT
        else:
            accent = raw_accent or resolve_accent(theme_accents.get(theme_id), theme_id)
    elif mode == "wallpaper":
        accent = raw_accent or resolve_accent(seed, "gruvbox")
    else:
        accent = raw_accent or resolve_accent(custom_accent, "gruvbox")

    if not normalize_hex(accent):
        accent = resolve_accent(seed, theme_id if mode == "theme" else "gruvbox")

    recent: list[str] = []
    stored_recent = data.get("recentAccents")
    if isinstance(stored_recent, list):
        for value in stored_recent:
            value = normalize_hex(value)
            if value and value not in recent:
                recent.append(value)
            if len(recent) >= 8:
                break
    if not recent and mode == "custom":
        recent.append(custom_accent)

    wallpaper = data.get("wallpaper")
    palette = data.get("palette")
    accent_wallpaper = data.get("accentWallpaper")

    bar_bg = data.get("barBg")
    if bar_bg == "black":
        bar_bg = "default"
    if bar_bg not in ("default", "theme"):
        bar_bg = "default"

    bar_preset = data.get("barPreset")
    if bar_preset not in ("old", "island", "utility", "style4"):
        bar_preset = "old"

    try:
        bar_height = int(data.get("barHeight") or 0)
    except (TypeError, ValueError):
        bar_height = 0
    if bar_height < 22 or bar_height > 64:
        bar_height = 0

    style4_frame = data.get("style4Frame")
    if style4_frame not in ("on", "off"):
        style4_frame = "on"

    try:
        style4_icons = int(data.get("style4Icons") or 0)
    except (TypeError, ValueError):
        style4_icons = 0
    if style4_icons < 12 or style4_icons > 22:
        style4_icons = 16

    style4_workspace = data.get("style4Workspace")
    if style4_workspace not in ("knob", "button"):
        style4_workspace = "button"

    return {
        "schema": SCHEMA,
        "mode": mode,
        "theme": theme_id,
        "lastTheme": last_theme,
        "accent": accent,
        "accentSeed": seed,
        "themeAccents": theme_accents,
        "wallpaper": wallpaper if isinstance(wallpaper, str) else "",
        "palette": [normalize_hex(color) for color in palette if normalize_hex(color)]
            if isinstance(palette, list) else [],
        "accentWallpaper": accent_wallpaper if isinstance(accent_wallpaper, str) else "",
        "customAccent": custom_accent,
        "recentAccents": recent,
        "barBg": bar_bg,
        "barHeight": bar_height,
        "barPreset": bar_preset,
        "style4Frame": style4_frame,
        "style4Icons": style4_icons,
        "style4Workspace": style4_workspace,
        "style": "expressive",
    }


def read_state() -> dict:
    try:
        data = json.loads(STATE_PATH.read_text())
    except (OSError, ValueError):
        data = {}
    return normalize_state(data if isinstance(data, dict) else {})


def write_state(state: dict) -> None:
    STATE_PATH.parent.mkdir(parents=True, exist_ok=True)
    state = normalize_state(state)
    state["schema"] = SCHEMA
    state["updatedAt"] = datetime.now(timezone.utc).isoformat(timespec="seconds")
    payload = json.dumps(state, indent=2) + "\n"
    temporary = STATE_PATH.with_name(f"{STATE_PATH.name}.{os.getpid()}.tmp")
    try:
        temporary.write_text(payload)
        os.replace(temporary, STATE_PATH)
    finally:
        temporary.unlink(missing_ok=True)


def extract_palette(image: Path) -> list[str]:
    from colorthief import ColorThief

    colors = ColorThief(str(image)).get_palette(color_count=5, quality=5)
    return ["#%02x%02x%02x" % tuple(color) for color in colors]


def saturation(color: str) -> float:
    red, green, blue = (int(color[index:index + 2], 16) / 255 for index in (1, 3, 5))
    return colorsys.rgb_to_hsv(red, green, blue)[1]


def brightness(color: str) -> float:
    return sum(int(color[index:index + 2], 16) ** 2 for index in (1, 3, 5))


def pick_vivid(palette: list[str]) -> str:
    if not palette:
        return GRUVBOX_ACCENT
    vivid = [color for color in palette if saturation(color) >= 0.2]
    return max(vivid or palette, key=lambda color: brightness(color) * (0.5 + saturation(color)))


def refresh_palette(state: dict, wallpaper: str, apply_accent: bool) -> None:
    palette = extract_palette(Path(wallpaper))
    state["wallpaper"] = wallpaper
    state["palette"] = palette
    if apply_accent:
        seed = pick_vivid(palette)
        state["mode"] = "wallpaper"
        state["theme"] = "gruvbox"
        state["accentSeed"] = seed
        state["accent"] = derive_accent(seed, BAR_BG)
        state["accentWallpaper"] = wallpaper


def push_recent(state: dict, color: str) -> None:
    recent = [normalize_hex(value) for value in state.get("recentAccents", [])]
    recent = [value for value in recent if value and value != color]
    state["recentAccents"] = [color] + recent[:7]


def fail(message: str, code: int = 1) -> None:
    print(f"bar-theme: {message}", file=sys.stderr)
    raise SystemExit(code)


def cmd_init() -> None:
    state = read_state()
    wallpaper = current_wallpaper(state)
    if wallpaper and not state.get("wallpaper"):
        try:
            refresh_palette(state, wallpaper, apply_accent=False)
        except Exception as error:  # keep init usable even if extraction fails
            print(f"bar-theme: palette init skipped: {error}", file=sys.stderr)
    write_state(state)
    print(json.dumps(state))


def cmd_extract(image: str) -> None:
    wallpaper = Path(image).expanduser().resolve()
    if not wallpaper.is_file():
        fail(f"wallpaper not found: {wallpaper}")

    state = read_state()
    try:
        refresh_palette(state, str(wallpaper), apply_accent=(state["mode"] == "wallpaper"))
    except Exception as error:
        fail(f"could not read palette: {error}")
    if state["mode"] == "wallpaper":
        state["accentWallpaper"] = str(wallpaper)
    write_state(state)


def cmd_set_theme(theme_id: str) -> None:
    if theme_id not in THEME_IDS:
        fail("theme must be gruvbox or catppuccin-{latte,frappe,macchiato,mocha}", 2)
    if theme_id.startswith("catppuccin-") and flavor_for(theme_id) is None:
        fail("catppuccin catalog missing; reinstall shared/catppuccin.json")

    state = read_state()
    state["mode"] = "theme"
    state["theme"] = theme_id
    state["lastTheme"] = theme_id
    seed = state["themeAccents"].get(theme_id) or default_accent_for(theme_id)
    state["themeAccents"][theme_id] = seed
    state["accentSeed"] = seed
    state["accent"] = resolve_accent(seed, theme_id)
    write_state(state)


def cmd_set_theme_accent(value: str) -> None:
    seed = normalize_hex(value)
    if not seed:
        fail("accent must be #RRGGBB", 2)

    state = read_state()
    theme_id = state["lastTheme"] if state["lastTheme"] in THEME_IDS else "gruvbox"
    state["mode"] = "theme"
    state["theme"] = theme_id
    state["themeAccents"][theme_id] = seed
    state["accentSeed"] = seed
    state["accent"] = resolve_accent(seed, theme_id)
    write_state(state)


def cmd_set_wallpaper_accent(value: str) -> None:
    seed = normalize_hex(value)
    if not seed:
        fail("accent must be #RRGGBB", 2)

    state = read_state()
    state["mode"] = "wallpaper"
    state["theme"] = "gruvbox"
    state["accentSeed"] = seed
    state["accent"] = derive_accent(seed, BAR_BG)
    state["accentWallpaper"] = current_wallpaper(state) or state.get("wallpaper", "")
    write_state(state)


def cmd_set_custom_accent(value: str) -> None:
    seed = normalize_hex(value)
    if not seed:
        fail("accent must be #RRGGBB", 2)

    state = read_state()
    state["mode"] = "custom"
    state["theme"] = "gruvbox"
    state["accentSeed"] = seed
    state["accent"] = derive_accent(seed, BAR_BG)
    state["customAccent"] = seed
    push_recent(state, seed)
    write_state(state)


def cmd_set_accent(value: str) -> None:
    state = read_state()
    if state["mode"] == "theme":
        cmd_set_theme_accent(value)
    else:
        cmd_set_custom_accent(value)


def cmd_auto() -> None:
    state = read_state()
    wallpaper = current_wallpaper(state)
    if not wallpaper:
        fail("no wallpaper found; set one first")
    try:
        refresh_palette(state, wallpaper, apply_accent=True)
    except Exception as error:
        fail(f"could not read palette: {error}")
    write_state(state)


def cmd_custom_from_wallpaper() -> None:
    state = read_state()
    wallpaper = current_wallpaper(state) or state.get("wallpaper", "")
    if not wallpaper:
        fail("no wallpaper found; set one first")
    try:
        refresh_palette(state, wallpaper, apply_accent=False)
    except Exception as error:
        fail(f"could not read palette: {error}")
    palette = state.get("palette") or []
    if not palette:
        fail("could not read colors from wallpaper")
    seed = pick_vivid(palette)
    state["mode"] = "custom"
    state["theme"] = "gruvbox"
    state["accentSeed"] = seed
    state["accent"] = derive_accent(seed, BAR_BG)
    state["customAccent"] = seed
    push_recent(state, seed)
    write_state(state)


def cmd_set_mode(mode: str) -> None:
    if mode == "gruvbox":
        cmd_set_theme("gruvbox")
        return
    if mode != "picker":
        fail("mode must be gruvbox or picker", 2)

    state = read_state()
    wallpaper = current_wallpaper(state)
    if not wallpaper:
        fail("no wallpaper found; set one first")
    state["mode"] = "wallpaper"
    state["theme"] = "gruvbox"
    try:
        refresh_palette(state, wallpaper, apply_accent=True)
    except Exception as error:
        fail(f"could not read palette: {error}")
    write_state(state)


def cmd_set_bar_bg(mode: str) -> None:
    if mode == "black":
        mode = "default"
    if mode not in ("default", "theme"):
        fail("bar background must be default or theme", 2)
    state = read_state()
    state["barBg"] = mode
    write_state(state)


def cmd_set_bar_preset(preset: str) -> None:
    if preset not in ("old", "island", "utility", "style4"):
        fail("bar preset must be old, island, utility or style4", 2)
    state = read_state()
    state["barPreset"] = preset
    if preset == "style4":
        state["barHeight"] = 24
    write_state(state)


def cmd_set_bar_height(value: str) -> None:
    try:
        height = int(value)
    except (TypeError, ValueError):
        fail("bar height must be a number between 22 and 64", 2)
    if height < 22 or height > 64:
        fail("bar height must be between 22 and 64", 2)
    state = read_state()
    state["barHeight"] = height
    write_state(state)


def cmd_set_style4_frame(mode: str) -> None:
    if mode not in ("on", "off"):
        fail("style4 frame must be on or off", 2)
    state = read_state()
    state["style4Frame"] = mode
    write_state(state)


def cmd_set_style4_icons(value: str) -> None:
    try:
        size = int(value)
    except (TypeError, ValueError):
        fail("style4 icon size must be a number between 12 and 22", 2)
    if size < 12 or size > 22:
        fail("style4 icon size must be between 12 and 22", 2)
    state = read_state()
    state["style4Icons"] = size
    write_state(state)


def cmd_set_style4_workspace(mode: str) -> None:
    if mode not in ("knob", "button"):
        fail("style4 workspace style must be knob or button", 2)
    state = read_state()
    state["style4Workspace"] = mode
    write_state(state)


def cmd_palette(image: str) -> None:
    wallpaper = Path(image).expanduser().resolve()
    if not wallpaper.is_file():
        fail(f"wallpaper not found: {wallpaper}")
    try:
        palette = extract_palette(wallpaper)
    except Exception as error:
        fail(f"could not read palette: {error}")
    print(json.dumps({"wallpaper": str(wallpaper), "palette": palette, "vivid": pick_vivid(palette)}))


def cmd_status() -> None:
    print(json.dumps(read_state()))


def main() -> None:
    if len(sys.argv) < 2:
        fail(
            "usage: bar-theme.py "
            "{init|extract|status|palette|set-theme|set-theme-accent|"
            "set-wallpaper-accent|set-custom-accent|set-mode|set-accent|"
            "set-bar-bg|set-bar-preset|set-bar-height|set-style4-frame|"
            "set-style4-icons|set-style4-workspace|auto|custom-from-wallpaper} ...",
            2,
        )

    command = sys.argv[1]
    argument = sys.argv[2] if len(sys.argv) > 2 else ""

    if command == "init":
        cmd_init()
    elif command == "extract":
        if not argument:
            fail("extract needs an image path", 2)
        cmd_extract(argument)
    elif command == "palette":
        if not argument:
            fail("palette needs an image path", 2)
        cmd_palette(argument)
    elif command == "status":
        cmd_status()
    elif command == "set-theme":
        if not argument:
            fail("set-theme needs a theme id", 2)
        cmd_set_theme(argument)
    elif command == "set-theme-accent":
        cmd_set_theme_accent(argument)
    elif command == "set-wallpaper-accent":
        cmd_set_wallpaper_accent(argument)
    elif command == "set-custom-accent":
        cmd_set_custom_accent(argument)
    elif command == "set-mode":
        cmd_set_mode(argument)
    elif command == "set-accent":
        cmd_set_accent(argument)
    elif command == "set-bar-bg":
        if not argument:
            fail("set-bar-bg needs default or theme", 2)
        cmd_set_bar_bg(argument)
    elif command == "set-bar-preset":
        if not argument:
            fail("set-bar-preset needs old, island, utility or style4", 2)
        cmd_set_bar_preset(argument)
    elif command == "set-bar-height":
        if not argument:
            fail("set-bar-height needs a number between 22 and 64", 2)
        cmd_set_bar_height(argument)
    elif command == "set-style4-frame":
        if not argument:
            fail("set-style4-frame needs on or off", 2)
        cmd_set_style4_frame(argument)
    elif command == "set-style4-icons":
        if not argument:
            fail("set-style4-icons needs a number between 12 and 22", 2)
        cmd_set_style4_icons(argument)
    elif command == "set-style4-workspace":
        if not argument:
            fail("set-style4-workspace needs knob or button", 2)
        cmd_set_style4_workspace(argument)
    elif command == "auto":
        cmd_auto()
    elif command == "custom-from-wallpaper":
        cmd_custom_from_wallpaper()
    else:
        fail(f"unknown command: {command}", 2)


if __name__ == "__main__":
    main()
