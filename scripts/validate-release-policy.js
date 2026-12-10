'use strict';

const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { findMergedPullRequest, planRelease } = require('./release-policy');

const repository = {
    tags: ['v1.9.9', 'v1.10.3', 'v9.0.0-rc.1', 'uno2-language-v2.0.0'],
    tagsAtMerge: []
};
const context = { sha: 'a'.repeat(40), repository: 'example-owner/example-repo' };
const push = { ref: 'refs/heads/main', after: context.sha, deleted: false, forced: false };
const mergedPullRequest = (...names) => ({
    state: 'closed',
    merged_at: '2026-12-10T12:00:00Z',
    merge_commit_sha: context.sha,
    base: { ref: 'main', repo: { full_name: context.repository } },
    labels: names.map((name) => ({ name })),
    title: 'Driver release test'
});
const plan = (...names) => planRelease(findMergedPullRequest(push, [[mergedPullRequest(...names)]], context), repository);

for (const [label, tag] of [
    ['Major Release', 'v2.0.0'],
    ['minor release', 'v1.11.0'],
    ['PATCH RELEASE', 'v1.10.4']
]) {
    assert.deepEqual(plan(label), { tag, existing: false });
}
assert.equal(plan(), null);
assert.equal(plan('skip-release'), null);
assert.equal(plan('documentation'), null);
assert.throws(() => plan('skip-release', 'Patch Release'), /Conflicting/);
assert.throws(() => plan('Minor Release', 'Major Release'), /Conflicting/);
const candidate = mergedPullRequest('Patch Release');
const unrelated = { ...candidate, merge_commit_sha: 'b'.repeat(40) };
assert.equal(findMergedPullRequest(push, [[unrelated], [candidate]], context), candidate);
for (const override of [
    { state: 'open' }, { merged_at: null }, { merge_commit_sha: unrelated.merge_commit_sha },
    { base: { ...candidate.base, ref: 'develop' } },
    { base: { ...candidate.base, repo: { full_name: 'fork/example-repo' } } }
]) {
    assert.equal(findMergedPullRequest(push, [[{ ...candidate, ...override }]], context), null);
}
for (const override of [{ ref: 'refs/heads/dev' }, { after: unrelated.merge_commit_sha }, { deleted: true }, { forced: true }]) {
    assert.equal(findMergedPullRequest({ ...push, ...override }, [[candidate]], context), null);
}
assert.equal(planRelease(findMergedPullRequest(push, [[]], context), repository), null);
assert.throws(() => findMergedPullRequest(push, [[candidate], [candidate]], context), /Ambiguous/);
assert.throws(() => findMergedPullRequest(push, { message: 'Unexpected response' }, context), /Unexpected shape/);
assert.deepEqual(planRelease(candidate, {
    ...repository, tagsAtMerge: ['v1.10.4', 'uno2-language-v2.0.0']
}), { tag: 'v1.10.4', existing: true });
assert.throws(() => planRelease(candidate, { tags: [], tagsAtMerge: [] }), /baseline/);

const workflow = readFileSync('.github/workflows/pr-auto-label.yml', 'utf8');
const inlineScript = workflow.split('          script: |\n')[1];
assert.ok(inlineScript, 'The metadata-only auto-label script must be present.');
const AsyncFunction = Object.getPrototypeOf(async () => {}).constructor;
const autoLabel = new AsyncFunction('github', 'context', 'core', inlineScript);

/**
 * @param {string} action
 * @param {string[]} names
 * @param {boolean} failWrite
 */
async function runAutoLabel(action, names, failWrite = false) {
    const added = [];
    const errors = [];
    await autoLabel({
        paginate: async (_method, input) => {
            assert.equal(input.issue_number, 14);
            return names.map((name) => ({ name }));
        },
        rest: { issues: {
            listLabelsOnIssue() {},
            async addLabels(input) {
                if (failWrite) throw new Error('Permission denied');
                added.push(...input.labels);
            }
        } }
    }, {
        repo: { owner: 'example-owner', repo: 'example-repo' },
        issue: { number: 14 },
        payload: { action }
    }, { setFailed: (error) => errors.push(error) });
    return { added, errors };
}

async function testAutoLabel() {
    assert.deepEqual(await runAutoLabel('opened', ['documentation']), { added: ['skip-release'], errors: [] });
    assert.deepEqual(await runAutoLabel('reopened', []), { added: ['skip-release'], errors: [] });
    assert.deepEqual(await runAutoLabel('opened', ['Minor Release']), { added: [], errors: [] });
    assert.deepEqual(await runAutoLabel('opened', ['skip-release']), { added: [], errors: [] });
    assert.deepEqual(await runAutoLabel('unlabeled', []), { added: [], errors: [] });
    assert.equal((await runAutoLabel('labeled', ['skip-release', 'patch release'])).errors.length, 1);
    await assert.rejects(runAutoLabel('opened', [], true), /Permission denied/);
    console.log('Release planning and PR label checks passed.');
}

testAutoLabel().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
