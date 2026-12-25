from types import SimpleNamespace

from gitlint_shikanime import (
    AuthorNoSelfCoAuthor,
    BodyNoSquashArtifacts,
    BodyProseLineLength,
    BodyTrailerBlockPosition,
    BodyTrailerDedup,
    BodyTrailerShape,
    TitlePlainImperative,
)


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
    assert BodyTrailerDedup().validate(c) == []
    assert AuthorNoSelfCoAuthor().validate(c) == []
    assert BodyTrailerShape().validate(c) == []
    assert BodyTrailerBlockPosition().validate(c) == []
    assert BodyNoSquashArtifacts().validate(c) == []


def test_repeated_related_lines_are_not_flagged():
    c = commit("Align the claims", "Body.\n\nRelated: a\nRelated: b")
    assert BodyTrailerDedup().validate(c) == []


def test_duplicated_sign_off_is_flagged():
    c = commit("Align the claims", "Body.\n\nSigned-off-by: A <a@e.studio>\nSigned-off-by: B <b@e.studio>")
    violations = BodyTrailerDedup().validate(c)
    assert len(violations) == 1
    assert "signed-off-by" in violations[0].message


def test_duplicated_co_author_is_flagged():
    c = commit("Align the claims", "Body.\n\nCo-authored-by: X <x@e.studio>\nCo-authored-by: Y <y@e.studio>")
    violations = BodyTrailerDedup().validate(c)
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
    assert AuthorNoSelfCoAuthor().validate(c) != []


def test_other_co_author_passes():
    c = commit("Align the claims", "Body.\n\nCo-authored-by: X <x@e.studio>")
    assert AuthorNoSelfCoAuthor().validate(c) == []


def test_malformed_trailer_shape_is_flagged():
    c = commit("Align the claims", "Body.\n\nSigned-off-by: no-email-here")
    assert BodyTrailerShape().validate(c) != []


def test_wellformed_trailer_shape_passes():
    c = commit("Align the claims", "Body.\n\nSigned-off-by: A <a@e.studio>")
    assert BodyTrailerShape().validate(c) == []


def test_prose_after_trailer_is_flagged():
    c = commit("Align the claims", "Body.\n\nSigned-off-by: A <a@e.studio>\nTrailing notes here.")
    assert BodyTrailerBlockPosition().validate(c) != []


def test_label_trailer_after_identity_trailer_passes():
    c = commit("Align the claims", "Body.\n\nRelated: a\nSigned-off-by: A <a@e.studio>")
    assert BodyTrailerBlockPosition().validate(c) == []


def test_jj_separator_is_flagged():
    c = commit("Align the claims", "Body.\n\n---------\n\nOld description.")
    assert BodyNoSquashArtifacts().validate(c) != []


def test_lone_star_bullet_is_flagged():
    c = commit("Align the claims", "Body.\n\n*\n\nOld description.")
    assert BodyNoSquashArtifacts().validate(c) != []


def test_81_column_prose_line_is_flagged():
    c = commit("Align the claims", "Body.")
    assert BodyProseLineLength().validate("x" * 81, c) != []


def test_80_column_prose_line_passes():
    c = commit("Align the claims", "Body.")
    assert BodyProseLineLength().validate("x" * 80, c) == []


def test_fleet_sign_off_line_passes():
    c = commit("Align the claims", "Body.")
    line = "Signed-off-by: YoRHa Operator <243783539+yorha-operator@users.noreply.github.com>"
    assert len(line) == 81
    assert BodyProseLineLength().validate(line, c) == []


def test_over_80_co_author_line_passes():
    c = commit("Align the claims", "Body.")
    line = "Co-authored-by: YoRHa Operator <243783539+yorha-operator@users.noreply.github.com>"
    assert len(line) == 82
    assert BodyProseLineLength().validate(line, c) == []
