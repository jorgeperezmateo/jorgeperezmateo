// Conservative repository hygiene checks. Never print suspected secret values.
const fs = require('node:fs');
const cp = require('node:child_process');
const files = cp.execFileSync('git', ['ls-files', '-z'], {encoding:'utf8'}).split('\0').filter(Boolean);
const issues = [];
const forbidden = /(^|\/)(\.env($|\.)|id_rsa|id_ed25519|.*\.(p12|pfx|pem|key)$)/i;
const assignments = /(?:api[_-]?key|client[_-]?secret|access[_-]?token|private[_-]?key)\s*[:=]\s*['"]([^'"]{12,})['"]/ig;
for (const file of files) {
  if (forbidden.test(file)) { issues.push(file + ': sensitive filename tracked'); continue; }
  if (!/\.(?:js|cjs|mjs|json|ya?ml|ps1|md|html|css|txt)$/i.test(file)) continue;
  const stat = fs.statSync(file);
  if (stat.size > 1024 * 1024) continue;
  const content = fs.readFileSync(file, 'utf8');
  if (/-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----/.test(content)) issues.push(file + ': private key marker');
  for (const match of content.matchAll(assignments)) {
    const value = match[1];
    if (/^(?:example|placeholder|replace|your|dummy|test|mock|changeme)/i.test(value)) continue;
    issues.push(file + ': possible hardcoded credential');
  }
}
if (issues.length) {
  for (const issue of [...new Set(issues)]) console.error('::error::' + issue);
  process.exitCode = 1;
} else {
  console.log('Repository hygiene checks passed (' + files.length + ' tracked files checked).');
}
