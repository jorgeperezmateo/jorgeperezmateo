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


assert.match(html, /id="casos"/, 'Recruiter case overview missing');
assert.match(html, /Experiencia profesional<\/h3>/, 'Professional experience distinction missing');
assert.match(html, /Práctica en laboratorios<\/h3>/, 'Lab distinction missing');
assert.equal((html.match(/class="panel case"/g) || []).length, 4, 'Expected exactly four featured cases');
assert.match(html, /155,17 GiB/, 'Missing verified incident metric');
assert.match(html, /actions\/runs\/50999876867/, 'Missing historical Kubernetes integration run');
assert.match(html, /Estado final 3\/3 réplicas disponibles/, 'Missing Kubernetes validation scope');
const slugs = ['monitoring-lab', 'ansible-lab', 'terraform-lab', 'windows-it-automation', 'it-systems-lab', 'identity-access-lab', 'windows-enterprise-lab', 'kubernetes-lab', 'linux-security-lab', 'backup-recovery-lab', 'intune-endpoint-management', 'azure-sysadmin-lab'];
const displayed = [...html.matchAll(/data-project="([^"]+)"/g)].map(match => match[1]);
assert.deepEqual([...displayed].sort(), [...slugs].sort(), 'Each published project must appear exactly once');
const repoRoot = path.resolve(root, '..');
const base = 'https://github.com/jorgeperezmateo/jorgeperezmateo/';
for (const slug of slugs) {
  assert.ok(html.includes(base + 'tree/main/projects/' + slug), 'Missing project code link: ' + slug);
  assert.ok(fs.existsSync(path.join(repoRoot, 'projects', slug, 'README.md')), 'Missing project README: ' + slug);
}
for (const [, target] of html.matchAll(/\bhref="([^"]+)"/g)) {
  if (!target.startsWith(base)) continue;
  const relative = target.slice(base.length).split('#')[0];
  const repoPath = relative.replace(/^(?:tree|blob)\/main\//, '').replace(/^actions\/workflows\//, '.github/workflows/');
  if (repoPath !== relative) {
    assert.ok(fs.existsSync(path.join(repoRoot, repoPath)), 'Broken repository link: ' + repoPath);
  }
}
for (const tag of html.matchAll(/<a\b[^>]*target="_blank"[^>]*>/g)) {
  assert.match(tag[0], /rel="[^"]*noopener[^"]*"/, 'External link opens without noopener');
}

// Execute terminal behavior with a minimal DOM test double, without network or dependencies.
const elements = new Map();
for (const id of ['year', 'terminal-form', 'terminal-command', 'terminal-output']) {
  elements.set(id, { children: [], value: '', textContent: '', scrollHeight: 55,
    appendChild(node) { this.children.push(node); },
    replaceChildren() { this.children = []; },
    addEventListener(type, cb) { assert.equal(type, 'submit'); this.submit = cb; }
  });
}
const document = {
  getElementById(id) { return elements.get(id); },
  createElement(tag) { assert.equal(tag, 'p'); return { textContent: '', className: '' }; }
};
vm.runInNewContext(js, { document, Date }, { filename: 'docs/script.js' });
const form = elements.get('terminal-form');
const input = elements.get('terminal-command');
const output = elements.get('terminal-output');
let prevented = false;
function submit(command) {
  input.value = command;
  prevented = false;
  form.submit({ preventDefault() { prevented = true; } });
  assert.equal(prevented, true);
  assert.equal(input.value, '');
  return output.children.map(node => node.textContent);
}
assert.match(submit(' HELP ').join('\n'), /whoami/);
assert.match(submit('whoami').join('\n'), /Jorge Pérez Mateo/);
assert.match(submit('skills').join('\n'), /Terraform/);
const results = submit('projects').join('\n');
for (const title of ['Observabilidad HTTP y Windows', 'Gestión de configuración Linux', 'Infraestructura como código local', 'Windows IT Automation Toolkit', 'Sistemas y diagnóstico de redes', 'Identidades: Active Directory y Azure RBAC', "Infraestructura empresarial Windows", "Kubernetes: despliegue y recuperación", "Auditoría de seguridad Linux", "Copias y recuperación verificada", "JPM IT Lab: Intune y Entra ID"]) {
  assert.ok(results.includes(title), 'Missing terminal project: ' + title);
}
assert.match(submit('contact').join('\n'), /LinkedIn/);
for (const cmd of ['unknown', 'constructor', '__proto__', '<img src=x onerror=alert(1)>']) {
  assert.match(submit(cmd).at(-1), /Comando no disponible/);
}
assert.equal(output.scrollTop, output.scrollHeight);
assert.deepEqual(submit('clear'), []);
assert.deepEqual(submit('   '), []);
console.log('Portfolio checks passed: structure, anchors, assets, twelve project links, workflow links, safe terminal behavior and unknown commands.');

// English entry point: language switch, twelve projects, links and scope.
const english = fs.readFileSync(path.join(root, 'en.html'), 'utf8');
assert.match(english, /<html[^>]+lang="en"/);
assert.match(html, /href="en.html" lang="en" hreflang="en"/);
assert.match(english, /href="index.html" lang="es" hreflang="es"/);
assert.deepEqual([...english.matchAll(/data-project="([^"]+)"/g)].map(m=>m[1]).sort(), [...slugs].sort());
const enIds=[...english.matchAll(/\bid="([^"]+)"/g)].map(m=>m[1]);
assert.equal(new Set(enIds).size,enIds.length);
for(const [,target] of english.matchAll(/\bhref="#([^"]+)"/g)) assert.ok(enIds.includes(target),'Broken English anchor: '+target);
for(const slug of slugs) assert.ok(english.includes(base+'tree/main/projects/'+slug));
assert.match(english,/AD DS validated in Hyper-V; Azure deployment pending/);
assert.match(english,/Functional Hyper-V validation, 23 Dec 2026/);
assert.match(english,/3 running VMs tested; 3 identities tested; 2 files restored/);
assert.match(html,/Validación funcional en Hyper-V · 23\/12\/2026/);
assert.match(html,/3 VMs operativas · 3 identidades probadas · 2 archivos restaurados/);
assert.match(html,/AD DS validado en Hyper-V · Azure pendiente/);
assert.ok(results.includes('Infraestructura empresarial Windows — 3 VMs en Hyper-V'));
assert.match(english,/final 3\/3 available/);
assert.match(english,/Synthetic fixture tests/);
assert.match(english,/2\/2 matching SHA-256 hashes; corruption detected/);
assert.match(html,/2\/2 hashes idénticos · corrupción detectada/);
assert.match(english,/Local and CI validation; fictitious data/);
console.log('English portfolio checks passed.');

// Intune case study: real portal evidence, no claims of independent root-cause verification.
assert.match(html, /0x80072ee7/);
assert.match(english, /0x80072ee7/);
assert.match(html, /12 laboratorios y proyectos públicos/);
assert.match(english, /12 public projects and labs/);
assert.ok(fs.existsSync(path.join(repoRoot, 'projects', 'intune-endpoint-management', 'README.en.md')));
assert.match(english, /README\.en\.md/);

// Recruiter-facing order: the four anchor projects come first on both pages.
const featuredProjects = ['windows-enterprise-lab', 'intune-endpoint-management', 'ansible-lab', 'monitoring-lab'];
for (const page of [html, english]) {
  assert.deepEqual([...page.matchAll(/data-project="([^"]+)"/g)].slice(0,4).map(m=>m[1]), featuredProjects);
}
for (const slug of featuredProjects) assert.ok(fs.existsSync(path.join(repoRoot, 'projects', slug, 'README.en.md')), 'Missing English case study: ' + slug);

// Azure case is distinct from offline identity and local Terraform labs.
assert.match(html, /Azure SysAdmin con Terraform/);
assert.match(english, /Azure SysAdmin with Terraform/);
assert.ok(results.includes('Azure SysAdmin con Terraform — plan sin drift y 11 recursos destruidos comunicados'));
assert.ok(fs.existsSync(path.join(repoRoot, 'projects', 'azure-sysadmin-lab', 'README.en.md')));

// Azure case: static publication checks, not a Terraform/provider validation.
const azureDir = path.join(repoRoot, 'projects', 'azure-sysadmin-lab');
const azureNames = fs.readdirSync(azureDir);
for (const name of ['main.tf', 'variables.tf', 'outputs.tf', '.terraform.lock.hcl', '.gitignore', 'terraform.tfvars.example']) {
  assert.ok(azureNames.includes(name), 'Missing Azure source: ' + name);
}
assert.ok(!azureNames.some(name => /^(?:\.terraform|terraform\.tfstate(?:\..*)?|terraform\.tfvars|tfplan)$|\.(?:pem|key|pub|tfplan)$/i.test(name)), 'Local Terraform artifacts must not be published');
const azureSource = fs.readFileSync(path.join(azureDir, 'main.tf'), 'utf8');
assert.equal((azureSource.match(/^resource\s+"/gm) || []).length, 11);
assert.match(azureSource, /public_ip_address_id\s*=\s*azurerm_public_ip\.vm_pip\.id/);
assert.match(azureSource, /vm_agent_platform_updates_enabled\s*=\s*true/);
assert.match(azureSource, /source_address_prefix\s*=\s*var\.allowed_ssh_ip/);
assert.match(fs.readFileSync(path.join(azureDir, 'terraform.tfvars.example'), 'utf8'), /<TU_IP_PUBLICA>\/32/);
