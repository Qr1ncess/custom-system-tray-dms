"""Find freedesktop theme icons without changing the shell's global Qt theme."""

import argparse
import configparser
import json
import os
from pathlib import Path
import re


IMAGE_TYPES = (".png", ".svg", ".xpm")
NAME = re.compile(r"[A-Za-z0-9_.+-]+")
MONO_SUFFIXES = ("-symbolic", "-mono", "-monochrome", "_mono", "_monochrome",
                 "-tray-mono", "_tray_mono")
MONO_NAME = re.compile(r"[-_](?:symbolic|mono|monochrome)(?:[-_](?:light|dark))?$", re.I)


def safe_name(name):
    return NAME.fullmatch(name) and name not in {".", ".."}


def icon_roots():
    home = Path.home()
    data_home = Path(os.environ.get("XDG_DATA_HOME") or home / ".local/share")
    data_dirs = (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
    shares = [data_home, *(Path(directory) for directory in data_dirs if directory),
              data_home / "flatpak/exports/share", Path("/var/lib/flatpak/exports/share")]
    shares = list(dict.fromkeys(path for path in shares if path.is_absolute()))
    bases = list(dict.fromkeys([home / ".icons", *(path / "icons" for path in shares)]))
    return bases, [*bases, *(path / "pixmaps" for path in shares)]


def read_index(directories):
    for directory in directories:
        parser = configparser.ConfigParser(interpolation=None, strict=False)
        try:
            with (directory / "index.theme").open(encoding="utf-8-sig") as index:
                parser.read_file(index)
            if "Icon Theme" in parser:
                return parser
        except (OSError, UnicodeError, configparser.Error):
            continue
    return None


def installed_themes(bases):
    themes = {}
    for base in bases:
        try:
            directories = list(base.iterdir())
        except OSError:
            continue
        for directory in directories:
            if not safe_name(directory.name) or directory.name in themes:
                continue
            index = read_index([directory])
            if index is not None:
                themes[directory.name] = index["Icon Theme"]
    return sorted(name for name, info in themes.items()
                  if (info.get("Directories") or info.get("ScaledDirectories"))
                  and info.get("Hidden", "").strip().lower() != "true")


def entries(value):
    return [part.strip() for part in value.split(",") if part.strip()]


def directory_rank(section, size, scale):
    try:
        nominal = section.getint("Size", fallback=0)
        factor = section.getint("Scale", fallback=1)
        kind = section.get("Type", "Threshold")
        if kind == "Fixed":
            minimum = maximum = nominal
        elif kind == "Scalable":
            minimum = section.getint("MinSize", fallback=nominal)
            maximum = section.getint("MaxSize", fallback=nominal)
        else:
            threshold = section.getint("Threshold", fallback=2)
            minimum, maximum = nominal - threshold, nominal + threshold
    except (TypeError, ValueError):
        return None
    if nominal < 1 or factor < 1 or minimum > maximum:
        return None
    if factor == scale and minimum <= size <= maximum:
        return (0, 0)
    pixels = size * scale
    return (1, max(minimum * factor - pixels, pixels - maximum * factor, 0))


def find_file(directories, name):
    names = [name] if Path(name).suffix in IMAGE_TYPES else []
    names.extend(name + extension for extension in IMAGE_TYPES)
    for directory in directories:
        for filename in names:
            path = directory / filename
            if path.is_file():
                return path
    return None


def ranked_directories(index, directories, size, scale, app_icons_only=False):
    info = index["Icon Theme"]
    subdirs = dict.fromkeys(entries(info.get("Directories", "")) +
                            entries(info.get("ScaledDirectories", "")))
    ranked = []
    for subdir in subdirs:
        path = Path(subdir)
        if path.is_absolute() or ".." in path.parts or subdir not in index:
            continue
        section = index[subdir]
        if app_icons_only and section.get("Context") != "Applications" and path.name != "apps":
            continue
        rank = directory_rank(section, size, scale)
        if rank is not None:
            ranked.append((rank, path))
    ranked.sort(key=lambda entry: entry[0])
    return (directory / path for _, path in ranked for directory in directories)


def theme_indexes(theme, bases):
    visited = set()

    def visit(current):
        if not safe_name(current) or current in visited:
            return
        visited.add(current)
        directories = [base / current for base in bases]
        index = read_index(directories)
        if index is None:
            return
        yield index, directories
        for parent in entries(index["Icon Theme"].get("Inherits", "")):
            if parent != "hicolor":
                yield from visit(parent)

    yield from visit(theme)
    yield from visit("hicolor")


def find_themed_icon(theme, bases, name, size, scale):
    for index, directories in theme_indexes(theme, bases):
        match = find_file(ranked_directories(index, directories, size, scale), name)
        if match:
            return match
    return None


def catalog(theme, query, bases):
    if not safe_name(theme):
        return []
    words = query.casefold().split()
    results = {}
    for index, directories in theme_indexes(theme, bases):
        for directory in ranked_directories(index, directories, 32, 1):
            try:
                with os.scandir(directory) as icons:
                    for icon in icons:
                        name, extension = os.path.splitext(icon.name)
                        if extension not in IMAGE_TYPES or name in results:
                            continue
                        if all(word in name.casefold() for word in words) and icon.is_file():
                            results[name] = Path(icon.path)
            except OSError:
                continue

    def order(name):
        path = results[name]
        group = path.parent.name.lower()
        prefix = " ".join(words)
        return (
            bool(prefix) and not name.casefold().startswith(prefix),
            group not in {"panel", "status", "apps"},
            name.casefold(),
        )

    return [{"name": name, "url": results[name].as_uri()}
            for name in sorted(results, key=order)[:60]]


def find_application_alias(directories, names):
    matches = {name.casefold(): {} for name in names}
    for directory in directories:
        try:
            with os.scandir(directory) as icons:
                for icon in icons:
                    stem, suffix = os.path.splitext(icon.name)
                    if suffix not in IMAGE_TYPES or not safe_name(stem):
                        continue
                    parts = stem.casefold().split(".")
                    alias = parts[-1] if len(parts) >= 3 else stem.casefold()
                    if alias in matches and icon.is_file():
                        matches[alias].setdefault(stem.casefold(), Path(icon.path))
        except OSError:
            continue
    for candidates in matches.values():
        if len(candidates) == 1:
            return next(iter(candidates.values()))
    return None


def find_monochrome_icon(indexes, tray_name, names, size, scale):
    candidates = []
    for name in (tray_name, *names):
        if not safe_name(name):
            continue
        stem = Path(name).stem if Path(name).suffix in IMAGE_TYPES else name
        if MONO_NAME.search(stem):
            candidates.append(name)
        else:
            candidates.extend(stem + suffix for suffix in MONO_SUFFIXES)
    candidates = list(dict.fromkeys(candidates))
    for index, directories in indexes:
        ranked = tuple(ranked_directories(index, directories, size, scale))
        for candidate in candidates:
            match = find_file(ranked, candidate)
            if match:
                return match
    return None


def lookup(theme, name, size, scale, app_directory, bases, loose, app_names=(),
           prefer_monochrome=False):
    if size < 1 or scale < 1:
        return None
    names = list(dict.fromkeys(candidate for value in app_names if safe_name(value)
                               for candidate in (value, value.lower())))
    if theme:
        indexes = tuple(theme_indexes(theme, bases))
        if prefer_monochrome:
            match = find_monochrome_icon(indexes, name, names, size, scale)
            if match:
                return match
        for index, directories in indexes:
            if names:
                app_dirs = tuple(ranked_directories(index, directories, size, scale, app_icons_only=True))
                for candidate in names:
                    match = find_file(app_dirs, candidate)
                    if match:
                        return match
                match = find_application_alias(app_dirs, names)
                if match:
                    return match
            if safe_name(name):
                match = find_file(ranked_directories(index, directories, size, scale), name)
                if match:
                    return match
    if not safe_name(name):
        return None
    if app_directory and Path(app_directory).is_absolute():
        directory = Path(app_directory)
        match = find_file([directory], name)
        if match:
            return match
        index = read_index([directory])
        if index is not None:
            match = find_file(ranked_directories(index, [directory], size, scale), name)
            if match:
                return match
        match = find_themed_icon("hicolor", [directory], name, size, scale)
        if match:
            return match
    return find_file(loose, name) if theme else None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list")
    browse = commands.add_parser("catalog")
    browse.add_argument("theme")
    browse.add_argument("query")
    find = commands.add_parser("lookup")
    find.add_argument("--prefer-monochrome", action="store_true")
    find.add_argument("theme")
    find.add_argument("name")
    find.add_argument("size", type=int)
    find.add_argument("scale", type=int)
    find.add_argument("app_directory")
    find.add_argument("app_names", nargs="*")
    args = parser.parse_args()
    bases, loose = icon_roots()
    if args.command == "list":
        print(json.dumps(installed_themes(bases)))
    elif args.command == "catalog":
        print(json.dumps(catalog(args.theme, args.query, bases)))
    else:
        path = lookup(args.theme, args.name, args.size, args.scale, args.app_directory,
                      bases, loose, args.app_names, args.prefer_monochrome)
        if path:
            print(path.as_uri())


if __name__ == "__main__":
    main()
