'use strict';

const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { planRelease } = require('./release-policy');

const repository = {
    tags: ['v1.9.9', 'v1.10.3', 'v9.0.0-rc.1', 'uno2-language-v2.0.0'],
    tagsAtMerge: []
};
const event = (...names) => ({
    action: 'closed',
    pull_request: { merged: true, base: { ref: 'main' }, labels: names.map((name) => ({ name })) }
});

for (const [label, tag] of [
    ['Major Release', 'v2.0.0'],
    ['minor release', 'v1.11.0'],
    ['PATCH RELEASE', 'v1.10.4']
]) {
    assert.deepEqual(planRelease(event(label), repository), { tag, existing: false });
}
assert.equal(planRelease(event(), repository), null);
assert.equal(planRelease(event('skip-release'), repository), null);
assert.equal(planRelease(event('documentation'), repository), null);
assert.throws(() => planRelease(event('skip-release', 'Patch Release'), repository), /Conflicting/);
assert.throws(() => planRelease(event('Minor Release', 'Major Release'), repository), /Conflicting/);
for (const override of [{ merged: false }, { base: { ref: 'develop' } }]) {
    const payload = event('Patch Release');
    Object.assign(payload.pull_request, override);
    assert.equal(planRelease(payload, repository), null);
}
assert.equal(planRelease({ ...event('Patch Release'), action: 'opened' }, repository), null);
assert.deepEqual(planRelease(event('Patch Release'), {
    ...repository, tagsAtMerge: ['v1.10.4', 'uno2-language-v2.0.0']
}), { tag: 'v1.10.4', existing: true });
assert.throws(() => planRelease(event('Patch Release'), { tags: [], tagsAtMerge: [] }), /baseline/);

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
