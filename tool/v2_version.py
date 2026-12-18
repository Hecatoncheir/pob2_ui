"""Подставляет номер тега в версию Flutter внутри рабочей копии CI."""

from pathlib import Path
import re
import sys

NUMBER = r"(?:[2-9]|[1-9][0-9]+)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)"
SUFFIX = r"(?:-(?:dev|rc)\.[1-9][0-9]*)?"
PUBSPEC_VERSION = re.compile(rf"^version: ({NUMBER}{SUFFIX})\+([0-9]+)$", re.M)


def tagged_pubspec(source, tag):
    if not re.fullmatch(rf"v{NUMBER}{SUFFIX}", tag):
        raise ValueError(f"Некорректный тег PoB II: {tag}")
    result, count = PUBSPEC_VERSION.subn(lambda match: f"version: {tag[1:]}+{match[2]}", source)
    if count != 1:
        raise ValueError("В pubspec.yaml нужна одна версия в формате x.y.z+build")
    return result


if __name__ == "__main__":
    path = Path(__file__).resolve().parents[1] / "pubspec.yaml"
    path.write_text(tagged_pubspec(path.read_text(encoding="utf-8"), sys.argv[1]), encoding="utf-8")
