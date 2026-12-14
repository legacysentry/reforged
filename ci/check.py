import os
import re
import subprocess
import sys


def docs_only(base, head):
    if not base or not base.strip("0"):
        return False
    diff = subprocess.run(
        ["git", "diff", "--no-renames", "--name-only", "-z", base, head, "--"],
        stdout=subprocess.PIPE,
    )
    paths = diff.stdout.rstrip(b"\0").split(b"\0")
    return diff.returncode == 0 and all(
        path in (b"README.md", b"README.ru.md", b"CHANGELOG.md")
        or re.fullmatch(rb"docs/[^/]+\.(md|webp)", path)
        for path in paths
    )


if __name__ == "__main__":
    title = os.getenv("TITLE", "")
    if os.environ["EVENT"] == "pull_request" and not re.fullmatch(
        r"(feat|fix|perf|build|chore|ci|docs|refactor|revert|style|test)(\([\w./-]+\))?!?: \S.*", title
    ):
        sys.exit("Use a Conventional Commit PR title, e.g. feat(ui): add a scoreboard")
    with open(os.environ["GITHUB_OUTPUT"], "a") as out:
        print("build=" + str(not docs_only(os.environ["BASE"], os.environ["HEAD"])).lower(), file=out)
