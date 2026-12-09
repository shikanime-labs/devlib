from types import SimpleNamespace

from gitlint_sks import NoSelfCoAuthor, TitlePlainImperative, TrailerDedup


def commit(title, body, author_name="Shikanime Deva", author_email="s@e.studio"):
    return SimpleNamespace(
        author_name=author_name,
        author_email=author_email,
        message=SimpleNamespace(title=title, body=body.splitlines()),
    )


def test_clean_commit_passes():
    c = commit(
        "Align the claims",
        "Body.\n\nSigned-off-by: A <a@e.studio>\nCo-authored-by: X <x@e.studio>",
        author_name="A",
        author_email="a@e.studio",
    )
    assert TitlePlainImperative().validate(c) == []
    assert TrailerDedup().validate(c) == []
    assert NoSelfCoAuthor().validate(c) == []


def test_repeated_related_lines_are_not_flagged():
    c = commit("Align the claims", "Body.\n\nRelated: a\nRelated: b")
    assert TrailerDedup().validate(c) == []


def test_duplicated_sign_off_is_flagged():
    c = commit("Align the claims", "Body.\n\nSigned-off-by: A <a@e.studio>\nSigned-off-by: B <b@e.studio>")
    violations = TrailerDedup().validate(c)
    assert len(violations) == 1
    assert "signed-off-by" in violations[0].message


def test_duplicated_co_author_is_flagged():
    c = commit("Align the claims", "Body.\n\nCo-authored-by: X <x@e.studio>\nCo-authored-by: Y <y@e.studio>")
    violations = TrailerDedup().validate(c)
    assert len(violations) == 1
    assert "co-authored-by" in violations[0].message


def test_conventional_prefix_is_flagged():
    c = commit("fix: force nfs v4.0", "Body.")
    assert TitlePlainImperative().validate(c) != []


def test_lowercase_title_is_flagged():
    c = commit("align the claims", "Body.")
    assert TitlePlainImperative().validate(c) != []


def test_self_co_author_is_flagged():
    c = commit(
        "Align the claims",
        "Body.\n\nCo-authored-by: Shikanime Deva <s@e.studio>",
    )
    assert NoSelfCoAuthor().validate(c) != []


def test_other_co_author_passes():
    c = commit("Align the claims", "Body.\n\nCo-authored-by: X <x@e.studio>")
    assert NoSelfCoAuthor().validate(c) == []
