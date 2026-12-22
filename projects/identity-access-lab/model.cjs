'use strict';
// A deterministic teaching model; NOT an authorization engine or an Azure client.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');

function validate(m) {
  assert.equal(m.domain, 'jpm-lab.test');
  assert.equal(m.rootOu, 'JPM-Lab');
  assert.deepEqual(m.organizationalUnits, ['Users', 'Groups', 'Workstations']);
  assert.ok(Array.isArray(m.groups) && m.groups.length > 0);
  assert.ok(m.groups.every(g => /^LAB-[A-Za-z0-9-]{1,15}$/.test(g)));
  assert.equal(new Set(m.groups.map(g => g.toLowerCase())).size, m.groups.length);
  assert.ok(Array.isArray(m.users) && m.users.length > 0);
  const names = m.users.map(u => u.name);
  assert.ok(names.every(n => /^lab-[a-z0-9-]{1,15}$/.test(n)));
  assert.equal(new Set(names).size, names.length);
  assert.ok(m.users.every(u => u.enabled === false && (u.group === null || m.groups.includes(u.group))));
  assert.ok(!names.some(n => m.groups.some(g => g.toLowerCase() === n)));
  assert.ok(Array.isArray(m.azure.assignments));
  const assignments = new Set();
  for (const a of m.azure.assignments) {
    assert.ok(m.groups.includes(a.group));
    assert.equal(a.role, 'Reader');
    assert.match(a.scope, /^rg-lab-[a-z0-9-]+$/);
    const key = a.group + '/' + a.scope;
    assert.ok(!assignments.has(key), 'duplicate assignment');
    assignments.add(key);
  }
  return m;
}

// Hypothetical Entra group memberships mirror the fixture only for this simulation.
// Disabled AD users need not correspond to enabled Entra users; no sync is assumed.
function modeledAccess(m, user, scope, operation) {
  validate(m);
  const principal = m.users.find(u => u.name === user);
  if (!principal || !principal.group || operation !== 'control-plane-read') return false;
  return m.azure.assignments.some(a => a.group === principal.group && a.scope === scope);
}
function plan(m) {
  validate(m);
  return {
    domain: m.domain,
    rootOu: m.rootOu,
    organizationalUnits: m.organizationalUnits,
    groups: m.groups,
    disabledUsers: m.users.map(u => u.name),
    directMemberships: m.users.filter(u => u.group).map(u => ({ user: u.name, group: u.group })),
    hypotheticalAzureAssignments: m.azure.assignments
  };
}
if (require.main === module) {
  const m = JSON.parse(fs.readFileSync(path.join(__dirname, 'manifest.json'), 'utf8'));
  process.stdout.write(JSON.stringify(plan(m), null, 2) + '\n');
}
module.exports = { validate, plan, modeledAccess };
