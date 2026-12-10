'use strict';

const { execFileSync } = require('node:child_process');
const { appendFileSync, readFileSync } = require('node:fs');

const STABLE_DRIVER_TAG = /^v(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/;
const RELEASE_LABELS = new Map([
    ['major release', 0],
    ['minor release', 1],
    ['patch release', 2],
    ['skip-release', null]
]);

/**
 * @param {string[]} tags
 * @returns {string | undefined}
 */
function latestDriverTag(tags) {
    return tags.filter((tag) => STABLE_DRIVER_TAG.test(tag)).sort((left, right) => {
        const leftParts = versionParts(left);
        const rightParts = versionParts(right);
        const differingIndex = leftParts.findIndex((part, index) => part !== rightParts[index]);
        if (differingIndex < 0) return 0;
        return leftParts[differingIndex] > rightParts[differingIndex] ? -1 : 1;
    })[0];
}

/** @param {string} tag */
function versionParts(tag) {
    return tag.slice(1).split('.').map((part) => BigInt(part));
}

/**
 * @typedef {{ state?: string, merged_at?: string | null, merge_commit_sha?: string,
 *   base?: { ref?: string, repo?: { full_name?: string } },
 *   labels?: { name: string }[], title?: string }} AssociatedPullRequest
 */

/**
 * @param {{ ref?: string, after?: string, deleted?: boolean, forced?: boolean }} push
 * @param {AssociatedPullRequest[][]} pages
 * @param {{ sha: string, repository: string }} context
 * @returns {AssociatedPullRequest | null}
 */
function findMergedPullRequest(push, pages, { sha, repository }) {
    if (push.ref !== 'refs/heads/main' || push.after !== sha || push.deleted || push.forced) {
        return null;
    }
    if (!Array.isArray(pages) || !pages.every(Array.isArray)) {
        throw new Error('Unexpected shape of the associated pull requests response.');
    }
    const matching = pages.flat().filter((pullRequest) =>
        pullRequest.state === 'closed' && Boolean(pullRequest.merged_at) &&
        pullRequest.merge_commit_sha === sha && pullRequest.base?.ref === 'main' &&
        pullRequest.base.repo?.full_name === repository
    );
    if (matching.length > 1) throw new Error('Ambiguous merged pull request for the pushed commit.');
    return matching[0] ?? null;
}

/**
 * @param {AssociatedPullRequest | null} pullRequest
 * @param {{ tags: string[], tagsAtMerge: string[] }} repository
 * @returns {{ tag: string, existing: boolean } | null}
 */
function planRelease(pullRequest, { tags, tagsAtMerge }) {
    if (!pullRequest) return null;

    const names = new Set((pullRequest.labels ?? []).map(({ name }) => name.toLowerCase()));
    const selected = [...names].filter((name) => RELEASE_LABELS.has(name));
    if (selected.length > 1) {
        throw new Error('Conflicting release labels: keep one release label and remove skip-release when opting in.');
    }
    const bumpIndex = RELEASE_LABELS.get(selected[0]);
    if (bumpIndex == null) return null;

    const existing = latestDriverTag(tagsAtMerge);
    if (existing) return { tag: existing, existing: true };

    const latest = latestDriverTag(tags);
    if (!latest) throw new Error('No stable MIDI Remote driver tag found; initialize the baseline manually.');
    const next = versionParts(latest).map((part, index) => {
        if (index < bumpIndex) return part;
        return index === bumpIndex ? part + 1n : 0n;
    });
    return { tag: 'v' + next.join('.'), existing: false };
}

/** @param {string[]} args */
function readTags(args) {
    return execFileSync('git', ['tag', ...args], { encoding: 'utf8' }).trim().split(/\r?\n/);
}

if (require.main === module) {
    const push = JSON.parse(readFileSync(process.env.GITHUB_EVENT_PATH, 'utf8'));
    const pages = JSON.parse(readFileSync(process.argv[2], 'utf8'));
    const pullRequest = findMergedPullRequest(push, pages, {
        sha: process.env.GITHUB_SHA,
        repository: process.env.GITHUB_REPOSITORY
    });
    const tags = readTags([]);
    const plan = planRelease(pullRequest, { tags, tagsAtMerge: readTags(['--points-at', 'HEAD']) });
    if (plan && !plan.existing) {
        try {
            execFileSync('git', ['merge-base', '--is-ancestor', latestDriverTag(tags), 'HEAD']);
        } catch {
            throw new Error('Merge does not include the latest driver tag; do not release an older or unrelated commit.');
        }
    }
    if (plan) {
        const title = pullRequest?.title;
        if (typeof title !== 'string' || !title.trim() || /[\r\n]/.test(title)) {
            throw new Error('Release requires a non-empty, single-line pull request title.');
        }
        appendFileSync(process.env.GITHUB_OUTPUT, `tag=${plan.tag}\nexisting=${plan.existing}\ntitle=${title}\n`);
        console.log(`Driver release plan: ${plan.tag} (existing: ${plan.existing})`);
    } else {
        console.log(pullRequest ? 'No driver release requested.' : 'No merged pull request matched the pushed commit.');
    }
}

module.exports = { findMergedPullRequest, planRelease };
