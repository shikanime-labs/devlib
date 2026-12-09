import re

from gitlint.rules import CommitRule, RuleViolation

CONVENTIONAL_PREFIX = re.compile(r"^[a-z0-9]+(\([^)]*\))?:\s")
IDENTITY_TRAILERS = ("signed-off-by", "co-authored-by")


class TitlePlainImperative(CommitRule):
    id = "SK1"
    name = "sk-title-plain-imperative"

    def validate(self, commit):
        title = commit.message.title
        if CONVENTIONAL_PREFIX.match(title):
            return [RuleViolation(self.id, "Title uses a conventional-commit prefix", title)]
        if title and title[0].isalpha() and not title[0].isupper():
            return [RuleViolation(self.id, "Title must start capitalized", title)]
        return []


class TrailerDedup(CommitRule):
    id = "SK2"
    name = "sk-trailer-dedup"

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


class NoSelfCoAuthor(CommitRule):
    id = "SK3"
    name = "sk-no-self-coauthor"

    def validate(self, commit):
        author = f"{commit.author_name} <{commit.author_email}>".lower()
        for line in commit.message.body:
            if line.lower().startswith("co-authored-by:") and line.lower().endswith(author):
                return [RuleViolation(self.id, "Body contains a self 'Co-authored-by' trailer", line)]
        return []
