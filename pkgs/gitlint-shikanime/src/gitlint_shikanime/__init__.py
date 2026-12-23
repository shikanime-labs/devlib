import re

from gitlint.rules import CommitMessageBody, CommitRule, LineRule, RuleViolation

CONVENTIONAL_PREFIX = re.compile(r"^[a-z0-9]+(\([^)]*\))?:\s")
IDENTITY_TRAILERS = ("signed-off-by", "co-authored-by")
TRAILER_SHAPE = re.compile(r"^[A-Za-z][\w-]*: .+ <[^>]+>\s*$")
RECOGNIZED_TRAILER = re.compile(r"^[A-Za-z][\w-]*: ")
SQUASH_ARTIFACTS = re.compile(r"^[-=*]{3,}\s*$")


class TitlePlainImperative(CommitRule):
    id = "ST1"
    name = "title-plain-imperative"

    def validate(self, commit):
        title = commit.message.title
        if CONVENTIONAL_PREFIX.match(title):
            return [RuleViolation(self.id, "Title uses a conventional-commit prefix", title)]
        if title and title[0].isalpha() and not title[0].isupper():
            return [RuleViolation(self.id, "Title must start capitalized", title)]
        return []


class BodyTrailerDedup(CommitRule):
    id = "SB1"
    name = "body-trailer-dedup"

    def validate(self, commit):
        counts = {}
        for line in commit.message.body:
            key = line.split(":", 1)[0].strip().lower()
            if key in IDENTITY_TRAILERS:
                counts[key] = counts.get(key, 0) + 1
        return [
            RuleViolation(self.id, f"Body has {count} '{key}' trailers, exactly 1 allowed", key)
            for key, count in sorted(counts.items())
            if count > 1
        ]


class AuthorNoSelfCoAuthor(CommitRule):
    id = "SA1"
    name = "author-no-self-coauthor"

    def validate(self, commit):
        author = f"{commit.author_name} <{commit.author_email}>".lower()
        for line in commit.message.body:
            if line.lower().startswith("co-authored-by:") and line.lower().endswith(author):
                return [RuleViolation(self.id, "Body contains a self 'Co-authored-by' trailer", line)]
        return []


class BodyTrailerShape(CommitRule):
    id = "SB2"
    name = "body-trailer-shape"

    def validate(self, commit):
        return [
            RuleViolation(self.id, "Identity trailer is not 'Key: Name <email>'", line)
            for line in commit.message.body
            if line.lower().startswith(IDENTITY_TRAILERS) and not TRAILER_SHAPE.match(line)
        ]


class BodyTrailerBlockPosition(CommitRule):
    id = "SB3"
    name = "body-trailer-block-position"

    def validate(self, commit):
        body = commit.message.body
        started = False
        for line in body:
            if line.lower().startswith(IDENTITY_TRAILERS):
                started = True
            elif started and line.strip() and not RECOGNIZED_TRAILER.match(line):
                return [
                    RuleViolation(
                        self.id,
                        "Identity trailers must be the last block: prose after a trailer",
                        line,
                    )
                ]
        return []


class BodyNoSquashArtifacts(CommitRule):
    id = "SB4"
    name = "body-no-squash-artifacts"

    def validate(self, commit):
        return [
            RuleViolation(self.id, "Body contains a jj/squash separator artifact", line)
            for line in commit.message.body
            if SQUASH_ARTIFACTS.match(line) or line.strip() == "*"
        ]


class BodyProseLineLength(LineRule):
    id = "SB5"
    name = "body-prose-line-length"
    target = CommitMessageBody
    max_length = 80

    def validate(self, line, _commit):
        if line.lower().startswith(IDENTITY_TRAILERS):
            return []
        if len(line) > self.max_length:
            return [
                RuleViolation(
                    self.id,
                    f"Body prose line exceeds max length ({len(line)}>{self.max_length})",
                    line,
                )
            ]
        return []
