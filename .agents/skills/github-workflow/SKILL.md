---
name: github-workflow
description: Use when naming GitHub branches, writing Conventional Commits, or opening and updating PRs.
---

# GitHub development workflow

Bring changes into `main` through a PR.

## Start the work

- Check the current branch, working tree, and open PRs. Reuse the task's branch or PR.
- Name new development branches `<type>/<short-name>` using the Conventional Commit type for the change. Use lowercase
  words separated by hyphens in the short name, as in `feat/add-cli`, `fix/release-tag`, or `docs/clarify-installation`.
  Follow the project's allowed commit types when it defines them.
- Start from the latest available remote `main` or the project's configured base. Preserve local edits and staging.
  Transfer only task changes from a stale or unrelated branch. Use a separate worktree if it helps isolate them.
- Keep the diff focused and aim for fewer than 400 changed lines. If it grows too large, propose splitting the work
  into stacked PRs.
- Review staged changes and use Conventional Commits, such as `docs: clarify skill installation`.
  [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/)

## Open or update the PR

- Before pushing, run fast local checks when available, including linters, type checks, and relevant unit tests.
  Fix failures locally. Leave heavy end-to-end tests and full-suite matrix builds to GitHub CI.
- When asked to submit, push the work branch and open or update a PR into `main` or the configured base. Keep the
  branch names expected by bots, such as Release Please, and use the same PR review and merge process.
- Use `gh pr create` to open a PR and `gh pr edit` to update it. For large changes or early feedback, you can open
  a draft with `gh pr create --draft`.
- Use a Conventional Commit title so squash merges keep the change type. Preserve any breaking-change footer in the
  resulting commit. Use the repository's PR template or the default below, and link any related issue.
- Confirm the PR target, diff, and available checks. Fix failures within scope. Report pending GitHub checks or reviews
  only in the handoff. Follow the repository's merge policy and leave merging to the maintainer unless asked to merge.

### Default PR body

```markdown
## What and why changed?

<!-- Say what changed and why. Link the issue if there is one. -->

## How was it checked?

<!-- List the checks you ran and their results. If you skipped a check, say why. -->

## How can I check it?

<!-- Give a command or a few steps and say what to expect. Omit this section if the checks above are enough. -->
```

## Enforce the policy on GitHub

When asked to enforce the policy, inspect the existing rulesets. Set **Require a pull request before merging** on
`main` for everyone expected to use a PR. Keep the review policy and require only CI checks confirmed to report on
the target branch. Scope naming rules to development branches and verify they allow the branch names used by
Release Please and other configured bots before enabling them.
[GitHub ruleset configuration](https://docs.github.com/en/rest/repos/rules#create-a-repository-ruleset)
