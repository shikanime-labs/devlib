"""Put Nix attribute sets in one canonical structure.

In every attribute set:

- `imports` comes first, then `inherit`, then the other keys in order;
- a set that holds a single key is written as a path (`a.b = 1;`);
- keys that share a parent are written as one set (`a = { b = 1; c = 2; };`);
- no blank line separates two keys.

Inherited names and function arguments are sorted too. Lists and `let`
bindings keep their order. Layout is left to nixfmt, which runs afterwards.
"""

import ctypes
import os
import sys
import warnings
from dataclasses import dataclass, field

from tree_sitter import Language, Parser

SETS = ("attrset_expression", "rec_attrset_expression")


@dataclass
class Item:
    """A binding or an inherit, with the comments that belong to it."""

    path: list[str]
    value: "Set | str"
    before: list[str] = field(default_factory=list)
    after: str = ""


@dataclass
class Set:
    items: list[Item]
    opening: str = "{"
    header: str = ""
    footer: list[str] = field(default_factory=list)

    @property
    def mergeable(self) -> bool:
        return self.opening == "{" and not self.header and not self.footer


def load_parser() -> Parser:
    library = ctypes.CDLL(os.environ["NIX_STRUCTURE_GRAMMAR"])
    library.tree_sitter_nix.restype = ctypes.c_void_p
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", DeprecationWarning)
        return Parser(Language(library.tree_sitter_nix()))


def unquote(key: str) -> str:
    return key[1:-1] if key.startswith('"') else key


def is_static(key: str) -> bool:
    return "${" not in key


def sort_key(item: Item) -> tuple:
    if not item.path:
        return (1, item.value)
    if item.path == ["imports"]:
        return (0,)
    return (2, [unquote(key) for key in item.path])


class Formatter:
    def __init__(self, source: bytes):
        self.source = source

    def text(self, node) -> str:
        return self.source[node.start_byte : node.end_byte].decode()

    def render(self, node) -> str:
        """Return the source of a node with every set inside it normalised."""
        if node.type in SETS:
            return self.render_set(self.parse_set(node))
        if node.type == "formals":
            return self.render_formals(node)
        if node.type == "inherited_attrs":
            return self.render_names(node)
        parts = []
        position = node.start_byte
        for child in node.children:
            parts.append(self.source[position : child.start_byte].decode())
            parts.append(self.render(child))
            position = child.end_byte
        parts.append(self.source[position : node.end_byte].decode())
        return "".join(parts)

    def render_names(self, node) -> str:
        if any(child.type == "comment" for child in node.children):
            return self.text(node)
        names = [self.text(child) for child in node.named_children]
        return " ".join(sorted(names, key=unquote))

    def render_formals(self, node) -> str:
        if any(child.type == "comment" for child in node.children):
            return self.text(node)
        formals = sorted(
            (child for child in node.children if child.type == "formal"),
            key=lambda child: self.text(child.child_by_field_name("name")),
        )
        parts = [self.render(child) for child in formals]
        if any(child.type == "ellipses" for child in node.children):
            parts.append("...")
        # nixfmt keeps the arguments on several lines when they already are.
        multiline = "\n" in self.text(node)
        separator = ",\n" if multiline else ", "
        edge = "\n" if multiline else " "
        return "{" + edge + separator.join(parts) + edge + "}"

    def parse_set(self, node) -> Set:
        result = Set([], "rec {" if node.type.startswith("rec") else "{")
        children = []
        for child in node.children:
            children += child.children if child.type == "binding_set" else [child]
        comments = []
        previous = None
        for child in children:
            if child.type == "comment":
                same_line = (
                    previous is not None
                    and previous.end_point[0] == child.start_point[0]
                )
                if same_line and previous.type == "{":
                    result.header = self.text(child)
                elif same_line and result.items and not comments:
                    result.items[-1].after += " " + self.text(child)
                else:
                    comments.append(self.text(child))
                    continue
            elif child.is_named:
                item = self.parse_item(child)
                item.before = comments
                comments = []
                result.items.append(item)
            previous = child
        result.footer = comments
        return self.normalise(result)

    def parse_item(self, node) -> Item:
        if node.type != "binding":
            return Item([], self.render(node))
        attrpath = node.child_by_field_name("attrpath")
        expression = node.child_by_field_name("expression")
        path = [self.text(child) for child in attrpath.named_children]
        if any(child.type == "comment" for child in node.children + attrpath.children):
            # Keep a binding with comments between its tokens as it is.
            equals = next(child for child in node.children if child.type == "=")
            lead = self.source[attrpath.end_byte : equals.start_byte]
            middle = self.source[equals.end_byte : expression.start_byte]
            tail = self.source[expression.end_byte : node.end_byte - 1]
            value = (lead + middle).decode() + self.render(expression) + tail.decode()
            return Item(path, value.strip() + "\n")
        if expression.type in SETS:
            return Item(path, self.parse_set(expression))
        return Item(path, self.render(expression))

    def normalise(self, value: Set) -> Set:
        value.items = [self.collapse(item) for item in self.group(value.items)]
        value.items.sort(key=sort_key)
        return value

    def group(self, items: list[Item]) -> list[Item]:
        """Gather the keys that share a parent in one set."""
        shared: dict[str, list[Item]] = {}
        for item in items:
            if item.path and is_static(item.path[0]):
                shared.setdefault(unquote(item.path[0]), []).append(item)
        result = []
        done = set()
        for item in items:
            key = unquote(item.path[0]) if item.path else None
            members = shared.get(key, [])
            if len(members) < 2 or not all(
                len(member.path) > 1
                or (
                    isinstance(member.value, Set)
                    and member.value.mergeable
                    and not member.after
                )
                for member in members
            ):
                result.append(item)
                continue
            if key in done:
                continue
            done.add(key)
            children = []
            for member in members:
                if len(member.path) > 1:
                    children.append(
                        Item(member.path[1:], member.value, member.before, member.after)
                    )
                    continue
                if member.value.items:
                    member.value.items[0].before = (
                        member.before + member.value.items[0].before
                    )
                children += member.value.items
            result.append(Item(item.path[:1], self.normalise(Set(children))))
        return result

    def collapse(self, item: Item) -> Item:
        """Write a set that holds a single key as a path."""
        value = item.value
        if (
            item.path
            and isinstance(value, Set)
            and value.mergeable
            and len(value.items) == 1
            and value.items[0].path
            and not (item.after and value.items[0].after)
        ):
            child = value.items[0]
            return Item(
                item.path + child.path,
                child.value,
                item.before + child.before,
                item.after or child.after,
            )
        return item

    def render_set(self, value: Set) -> str:
        if not value.items and not value.header and not value.footer:
            return value.opening + " }"
        lines = [value.opening + (" " + value.header if value.header else "")]
        for item in value.items:
            lines += item.before
            lines.append(self.render_item(item) + item.after)
        lines += value.footer
        separator = "\n"
        if len(value.items) == 1 and len(lines) == 2:
            separator = " " if "\n" not in lines[1] else "\n"
        return separator.join([*lines, "}"])

    def render_item(self, item: Item) -> str:
        if not item.path:
            return item.value
        value = item.value
        if isinstance(value, Set):
            value = self.render_set(value)
        return ".".join(item.path) + " = " + value + ";"


def format_source(parser: Parser, source: bytes) -> bytes:
    tree = parser.parse(source)
    if tree.root_node.has_error:
        # nixfmt reports the syntax error.
        return source
    start, end = tree.root_node.start_byte, tree.root_node.end_byte
    body = Formatter(source).render(tree.root_node).encode()
    return source[:start] + body + source[end:]


def main() -> None:
    parser = load_parser()
    for path in sys.argv[1:]:
        with open(path, "rb") as file:
            source = file.read()
        result = format_source(parser, source)
        if result != source:
            with open(path, "wb") as file:
                file.write(result)
