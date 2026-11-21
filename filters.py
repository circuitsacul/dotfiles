"""Jinja filters for the dotfile templates (loaded through `filter_file` in config.yaml).

They let one dotfile be derived from another: capture the source with
`{%@@ set base @@%}{%@@ include '...' @@%}{%@@ endset @@%}`, parse it, tweak it and
serialise it again. Serialisers return text without a trailing newline.
"""

import io
import json
import tomllib

import tomli_w
from ruamel.yaml import YAML


def _yaml():
    yaml = YAML(typ="safe", pure=True)
    yaml.default_flow_style = False
    yaml.sort_base_mapping_type_on_output = False
    yaml.width = 4096
    return yaml


def from_toml(text):
    return tomllib.loads(text)


def to_toml(data):
    return tomli_w.dumps(data).rstrip("\n")


def from_yaml(text):
    return _yaml().load(text)


def to_yaml(data):
    out = io.StringIO()
    _yaml().dump(data, out)
    return out.getvalue().rstrip("\n")


def set_path(data, dotted, value):
    """Set data[a][b][c] for dotted "a.b.c", creating tables as needed; returns data."""
    node = data
    *parents, leaf = dotted.split(".")
    for key in parents:
        node = node.setdefault(key, {})
    node[leaf] = value
    return data


def reject_containing(items, needle, attr=None):
    """Drop the items that mention needle: in item[attr] if given, else anywhere in the item."""

    def haystack(item):
        return item[attr] if attr is not None else json.dumps(item)

    return [item for item in items if needle not in haystack(item)]


def shquote(value):
    """Single-quote value for a POSIX shell."""
    return "'" + str(value).replace("'", "'\\''") + "'"
