#!/usr/bin/env node
/**
 * Agent scope check. Fails a pull request when an agent changes files outside
 * the paths assigned to it in docs/agents/scopes.json.
 *
 * Agent branches are named  agent/<agent-id>/<topic>.
 * Other branches (owner, Supervisor) are not scope-checked; they still need review.
 *
 *   node scripts/check-agent-scope.js <base-ref> <head-branch-name>
 *   node scripts/check-agent-scope.js --self-test
 */
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');

function globToRe(g) {
  let r = '';
  for (let i = 0; i < g.length; i++) {
    const c = g[i];
    if (c === '*') {
      if (g[i + 1] === '*') { r += '.*'; i++; if (g[i + 1] === '/') i++; }
      else r += '[^/]*';
    } else if ('.+?^${}()|[]\\'.includes(c)) r += '\\' + c;
    else r += c;
  }
  return new RegExp('^' + r + '$');
}
const matches = (globs, file) => globs.some((g) => globToRe(g).test(file));
const agentFromBranch = (b) => { const m = /^agent\/([a-z0-9-]+)\//.exec(b || ''); return m ? m[1] : null; };

/** files: [{status:'A'|'M'|'D'|'R', path}] -> list of violation strings */
function check(scopes, agent, files) {
  const out = [];
  const def = scopes.agents[agent];
  if (!def) return [`Unknown agent "${agent}". Add it to docs/agents/scopes.json (owner only).`];
  const allow = [...def.allow, ...(scopes.common_allow || []).map((g) => g.replace('{agent}', agent))];
  for (const f of files) {
    const file = f.path;
    let blocked = false;
    for (const rule of scopes.forbidden_for_agents || []) {
      if (matches([rule.glob], file) && !(rule.except || []).includes(agent)) {
        out.push(`${file}: forbidden for agents${rule.except && rule.except.length ? ` (only ${rule.except.join(', ')})` : ' (owner only)'}`);
        blocked = true; break;
      }
    }
    if (blocked) continue;
    if (!matches(allow, file)) { out.push(`${file}: outside the scope of ${agent}`); continue; }
    if (f.status === 'D' && /^__tests__\//.test(file) && !['owner-api', 'test-automation'].includes(agent)) {
      out.push(`${file}: deleting tests is not allowed for ${agent}`);
    }
  }
  return out;
}

function git(args) { return execFileSync('git', args, { encoding: 'utf8' }); }

function main() {
  const [base, head] = process.argv.slice(2);
  const scopes = JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'docs', 'agents', 'scopes.json'), 'utf8'));
  const agent = agentFromBranch(head);
  const range = `${base}..HEAD`;
  const trailers = [...git(['log', '--format=%B', range]).matchAll(/^Agent:\s*([a-z0-9-]+)\s*$/gim)].map((m) => m[1]);
  if (!agent) {
    if (trailers.length) { console.error(`Commits carry "Agent: ${[...new Set(trailers)].join(', ')}" but the branch is "${head}". Agent work must use agent/<id>/<topic>.`); process.exit(1); }
    console.log(`Branch "${head}" is not an agent branch: scope check skipped (review still required).`); return;
  }
  const bad = trailers.filter((t) => t !== agent);
  if (bad.length) { console.error(`Commit trailer(s) "Agent: ${[...new Set(bad)].join(', ')}" do not match the branch agent "${agent}".`); process.exit(1); }
  const files = git(['diff', '--name-status', base, 'HEAD']).trim().split('\n').filter(Boolean)
    .map((l) => { const p = l.split('\t'); return { status: p[0][0], path: p[p.length - 1] }; });
  const v = check(scopes, agent, files);
  if (v.length) { console.error(`Scope check FAILED for ${agent}:\n - ${v.join('\n - ')}`); process.exit(1); }
  console.log(`Scope check passed for ${agent}: ${files.length} file(s).`);
}

function selfTest() {
  const assert = require('assert');
  const sc = { agents: { a: { allow: ['routes/x.js', 'services/**'] }, 'db-migrations': { allow: ['migrations/**'] } },
    common_allow: ['docs/agents/reports/{agent}/**'],
    forbidden_for_agents: [{ glob: '.env*', except: [] }, { glob: 'migrations/**', except: ['db-migrations'] }] };
  const c = (ag, ...p) => check(sc, ag, p.map((x) => (typeof x === 'string' ? { status: 'M', path: x } : x)));
  assert.deepStrictEqual(c('a', 'routes/x.js', 'services/deep/y.js', 'docs/agents/reports/a/r.md'), []);
  assert.strictEqual(c('a', 'routes/other.js').length, 1);
  assert.strictEqual(c('a', 'migrations/1.sql').length, 1);
  assert.deepStrictEqual(c('db-migrations', 'migrations/1.sql'), []);
  assert.strictEqual(c('a', '.env').length, 1);
  assert.strictEqual(c('a', 'docs/agents/reports/b/r.md').length, 1);
  assert.strictEqual(c('nobody', 'x').length, 1);
  assert.strictEqual(agentFromBranch('agent/f06-economy-gamification/fix-xp'), 'f06-economy-gamification');
  assert.strictEqual(agentFromBranch('feat/x'), null);
  console.log('self-test ok');
}

if (require.main === module) { if (process.argv[2] === '--self-test') selfTest(); else main(); }
module.exports = { globToRe, check, agentFromBranch };
