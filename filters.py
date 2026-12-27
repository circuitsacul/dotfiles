# /// script
# requires-python = ">=3.11"
# dependencies = ["tomli-w", "ruamel.yaml"]
# ///

import io
import json
import tomllib
from collections.abc import Iterable
from typing import Any

import tomli_w
from ruamel.yaml import YAML


def _yaml() -> YAML:
    yaml = YAML(typ="safe", pure=True)
    yaml.default_flow_style = False
    yaml.sort_base_mapping_type_on_output = False
    yaml.width = 4096
    return yaml


def from_toml(text: str) -> dict[str, object]:
    return tomllib.loads(text)


def to_toml(data: dict[str, object]) -> str:
    return tomli_w.dumps(data).rstrip("\n")


def from_yaml(text: str) -> object:
    return _yaml().load(text)


def to_yaml(data: object) -> str:
    out = io.StringIO()
    _yaml().dump(data, out)
    return out.getvalue().rstrip("\n")


def set_path(data: Any, path: str, value: object) -> Any:
    """For `path='a.b.c'` set `data[a][b][c] = value`."""

    node = data
    *parents, leaf = path.split(".")
    for key in parents:
        node = node.setdefault(key, {})
    node[leaf] = value
    return data


def reject_field_containing(items: Iterable[Any], field: str, needle: str) -> list[Any]:
    """Drop entries whose named field contains needle."""

    return [item for item in items if needle not in item[field]]


def reject_json_containing(items: Iterable[Any], needle: str) -> list[Any]:
    """Drop entries whose JSON representation contains needle, including nested fields."""

    return [item for item in items if needle not in json.dumps(item)]


def gitquote(value: str) -> str:
    """Double-quote a Git config value using Git's escape sequences."""

    escapes = str.maketrans({'\\': r'\\', '"': r'\"', '\n': r'\n', '\t': r'\t', '\b': r'\b'})
    return '"' + str(value).translate(escapes) + '"'


def shquote(value: str) -> str:
    """Single-quote value for a POSIX shell."""

    return "'" + str(value).replace("'", "'\\''") + "'"


def scmquote(value: str) -> str:
    """Quote a Steel string without converting Unicode paths into JSON escapes."""

    return '"' + value.replace('\\', '\\\\').replace('"', '\\"') + '"'


def luaquote(value: str) -> str:
    """Double-quote a Lua string, preserving Unicode and escaping control characters."""

    escapes = {code: f"\\{code:03d}" for code in (*range(32), 127)}
    escapes.update({ord('"'): r'\"', ord('\\'): r'\\'})
    return '"' + str(value).translate(escapes) + '"'
