import pytest

from nix_structure import format_source, load_parser

parser = load_parser()


def run(source: str) -> str:
    return format_source(parser, source.encode()).decode()


@pytest.mark.parametrize(
    ("source", "expected"),
    [
        pytest.param(
            "{ b = 1; inherit z y; imports = [ ]; a = 2; }",
            "{\nimports = [ ];\ninherit y z;\na = 2;\nb = 1;\n}",
            id="sorts keys, imports first",
        ),
        pytest.param("{ a = { b = 1; }; }", "{ a.b = 1; }", id="single key"),
        pytest.param(
            "{ a = { b = { c = 1; }; }; }", "{ a.b.c = 1; }", id="nested single keys"
        ),
        pytest.param(
            "{ a.c = 1; a.b = 2; }",
            "{\na = {\nb = 2;\nc = 1;\n};\n}",
            id="shared parent",
        ),
        pytest.param(
            "{ a = { c = 1; }; a.b.d = 2; a.b.e = 3; }",
            "{\na = {\nb = {\nd = 2;\ne = 3;\n};\nc = 1;\n};\n}",
            id="shared parent, mixed",
        ),
        pytest.param(
            "{\n  b = 1; # one\n\n  # about a\n  a = 2;\n  # end\n}",
            "{\n# about a\na = 2;\nb = 1; # one\n# end\n}",
            id="comments follow their key",
        ),
        pytest.param(
            "{\n  a = {\n    # why\n    b = 1;\n  };\n}",
            "{\n# why\na.b = 1;\n}",
            id="comment of a single key",
        ),
        pytest.param(
            "{ c, a ? 1, ... }@args: a", "{ a ? 1, c, ... }@args: a", id="arguments"
        ),
    ],
)
def test_structure(source, expected):
    assert run(source) == expected
    assert run(expected) == expected


@pytest.mark.parametrize(
    "source",
    [
        "{ a = rec { b = 1; }; }",
        "{ a = { inherit b; }; }",
        "{ a = { }; }",
        "let b = 1; a = { c = [ 2 1 ]; }.c; in b",
        "{ ${a}.b = 1; ${c}.b = 2; }".replace("; $", ";\n$")
        .replace("{ $", "{\n$")
        .replace("2; }", "2;\n}"),
        "{ a = ''\n    ${b}\n  c\n''; }".replace("{ a", "{\na").replace("; }", ";\n}"),
        "{ a = ; }",
    ],
)
def test_unchanged(source):
    assert run(source) == source
