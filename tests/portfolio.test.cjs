// Static checks for the GitHub Pages portfolio. No external dependencies.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');

const root = path.resolve(__dirname, '..', 'docs');
const html = fs.readFileSync(path.join(root, 'index.html'), 'utf8');
const css = fs.readFileSync(path.join(root, 'styles.css'), 'utf8');
const js = fs.readFileSync(path.join(root, 'script.js'), 'utf8');

new vm.Script(js, { filename: 'docs/script.js' });
assert.match(html, /<html[^>]+lang="es"/i, 'Missing Spanish language');
assert.match(html, /<meta[^>]+name="viewport"/i, 'Missing viewport');
assert.match(html, /<main\b/i, 'Missing main landmark');
assert.match(html, /<nav\b/i, 'Missing navigation');
assert.ok(css.trim().length > 100, 'Stylesheet is empty');

const ids = [...html.matchAll(/\bid="([^"]+)"/g)].map(match => match[1]);
assert.equal(new Set(ids).size, ids.length, 'Duplicate HTML ids');
const knownIds = new Set(ids);
for (const [, target] of html.matchAll(/\bhref="#([^"]+)"/g)) {
  assert.ok(knownIds.has(target), 'Broken internal anchor: #' + target);
}
for (const [, target] of html.matchAll(/\b(?:src|href)="([^"]+)"/g)) {
  if (/^(?:https?:|mailto:|tel:|#|data:)/i.test(target)) continue;
  const local = target.split(/[?#]/)[0];
  if (!local) continue;
  assert.ok(fs.existsSync(path.resolve(root, local)), 'Missing local asset: ' + local);
}
assert.match(html, /id="terminal-form"/, 'Terminal form missing');
assert.match(html, /id="terminal-output"/, 'Terminal output missing');
assert.match(js, /textContent\s*=\s*value/, 'Terminal output must use textContent');
assert.doesNotMatch(js, /\b(?:eval|Function)\s*\(/, 'Dynamic code execution is not allowed');
console.log('Portfolio checks passed: JS syntax, HTML structure, anchors, assets and terminal safeguards.');
