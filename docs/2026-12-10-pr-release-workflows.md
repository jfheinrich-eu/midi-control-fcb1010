# Pull request release workflows

Date: 2026-12-10

## Operator workflow

1. Open a PR targeting `main`. The auto-label workflow sets `skip-release` unless one of the four release labels is already present. No release label also means no release.
2. To release the **Cubase MIDI Remote driver**, remove `skip-release` and apply exactly one of `major release`, `minor release`, or `patch release` (the existing repository label spellings).
3. Set the PR title to the desired GitHub release name before merging. A push to `main` triggers the release workflow. The workflow reads the associated PR's current title and labels from GitHub at lookup time, not from a snapshot of the merge. Leave them unchanged until the release decision has run. It calculates the next stable driver tag from existing `vMAJOR.MINOR.PATCH` tags, validates the pushed commit, and uses that exact commit for the release ZIP and tag. Conflicting labels fail visibly and prevent publication.
4. Check the Create MIDI Remote Release run and the release asset `midi-control-fcb1010.zip`. Re-running a completed release for the same merge checks the existing asset instead of publishing a second version. If a tag exists but its release or asset is incomplete, inspect it and recover manually; the workflow deliberately does not bump again or overwrite a release.

The existing manual driver ZIP workflow remains available for releases published directly on GitHub, including older tags. Automated PR releases attach their own ZIP before publishing, because using `GITHUB_TOKEN` to publish does not start another release-triggered workflow. There is no Marketplace upload in either workflow. The VS Code extension has its own manifest version and release process; an extension-only PR should retain `skip-release`. Existing tags and releases are not altered by this change.

The pushed commit must be the recorded merge commit of exactly one merged PR targeting this repository's `main`. Direct pushes without a matching PR, deletions, and force pushes cannot create a release. Merge release PRs individually so each release candidate is the tip of its own push. An ambiguous lookup or API failure prevents publication and fails the run. The workflow does not use a pull request ref to check out code.

## Changed files and rationale

- `.github/workflows/pr-auto-label.yml`: use a metadata-only base-context workflow; write permission is limited to PRs. Surface permission errors and label conflicts instead of hiding them.
- `.github/labels.yml`: track the existing major and minor release labels alongside patch and skip.
- `.github/workflows/create-midi-remote-release.yml`: respond to a push to `main`, check out its exact SHA, and use read-only permissions to look up the associated PR. This removes the PR-derived checkout highlighted by CodeQL in PR #27. Publish from a separate job with no checkout. Serialize version decisions, refuse a merge older than or unrelated to the latest driver tag, and reserve the exact tag before publishing.
- `scripts/release-policy.js`, `scripts/validate-release-policy.js`, and `Makefile`: version and label rules with repeatable offline verification.
- `scripts/package-midi-remote.py`: build the driver ZIP for the PR workflow; keep the existing manual workflow compatible with historical tags.
- `.github/PULL_REQUEST_TEMPLATE.md`: document the PR controls where the release decision is made.

## Validation

- Local: the PR association tests cover the exact pushed commit, draft/open or unmerged PRs, a different base or repository, paginated results, no match, ambiguity, and skipped force pushes or deletions.
- Local: `make check`, `git diff --check`, Actionlint v1.7.12 (excluding only its false positive for GitHub's documented `concurrency.queue` key), and a dry run of the release decision and ZIP packaging without calling release APIs.
- Simulated the publish commands with an isolated fake GitHub CLI: verified the exact merge SHA, PR title as a literal argument, ZIP attachment, successful rerun, and refusal to continue on an incomplete release.
- The dry run is not an end-to-end GitHub Actions result. Confirm the label and no-release behavior with a normal throwaway PR after these workflows are merged. Verify a real publish only on the next intentionally opted-in driver release.
