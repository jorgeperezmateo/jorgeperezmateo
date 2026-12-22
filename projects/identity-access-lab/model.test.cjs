'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const m = require('./manifest.json');
const { validate, plan, modeledAccess } = require('./model.cjs');
const clone = () => structuredClone(m);
test('fixture has three OUs, two groups, three disabled users, two memberships', () => {
  const p = plan(m);
  assert.equal(p.organizationalUnits.length, 3);
  assert.equal(p.groups.length, 2);
  assert.equal(p.disabledUsers.length, 3);
  assert.equal(p.directMemberships.length, 2);
});
test('plan is deterministic and does not change fixture', () => {
  const original = JSON.stringify(m);
  assert.deepEqual(plan(m), plan(m));
  assert.equal(JSON.stringify(m), original);
});
test('helpdesk and monitoring can model read only in their assigned resource groups', () => {
  assert.equal(modeledAccess(m, 'lab-ana', 'rg-lab-support', 'control-plane-read'), true);
  assert.equal(modeledAccess(m, 'lab-luis', 'rg-lab-monitoring', 'control-plane-read'), true);
  assert.equal(modeledAccess(m, 'lab-ana', 'rg-lab-monitoring', 'control-plane-read'), false);
  assert.equal(modeledAccess(m, 'lab-guest', 'rg-lab-support', 'control-plane-read'), false);
  assert.equal(modeledAccess(m, 'unknown', 'rg-lab-support', 'control-plane-read'), false);
});
test('write, delete, data-plane read and access assignments are denied in model', () => {
  for (const operation of ['write', 'delete', 'data-plane-read', 'role-assignment-write']) {
    assert.equal(modeledAccess(m, 'lab-ana', 'rg-lab-support', operation), false);
  }
});
test('rejects broad scopes and privileged roles', () => {
  for (const change of [{role:'Owner'}, {role:'Contributor'}, {scope:'/subscriptions/example'}, {scope:'*'}]) {
    const bad = clone(); Object.assign(bad.azure.assignments[0], change);
    assert.throws(() => validate(bad));
  }
});
test('rejects other domains, enabled users, unknown groups, duplicates and unsafe identifiers', () => {
  const changes = [
    x => x.domain = 'example.com',
    x => x.users[0].enabled = true,
    x => x.users[0].group = 'Domain Admins',
    x => x.users[1].name = x.users[0].name,
    x => x.groups.push('lab-helpdesk'),
    x => x.users[0].name = 'lab-foo,OU=Other',
    x => x.azure.assignments.push(x.azure.assignments[0])
  ];
  for (const mutate of changes) { const bad = clone(); mutate(bad); assert.throws(() => validate(bad)); }
});
