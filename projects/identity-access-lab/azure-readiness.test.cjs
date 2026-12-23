'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {assess, assertTemplate} = require('./azure-readiness.cjs');
const tenantId = '11111111-1111-1111-1111-111111111111';
const subscriptionId = '22222222-2222-2222-2222-222222222222';
const groupObjectId = '33333333-3333-3333-3333-333333333333';
const reader = 'acdd72a7-3385-48ef-bd42-f606fba81ae7';
const scope = '/subscriptions/' + subscriptionId + '/resourceGroups/rg-lab-support';
const roleDefinitionId = '/subscriptions/' + subscriptionId + '/providers/Microsoft.Authorization/roleDefinitions/' + reader;
function fixture() {
  return {
    expected: {tenantId, subscriptionId, groupObjectId, resourceGroup: 'rg-lab-support'},
    account: {tenantId, id: subscriptionId, state: 'Enabled'},
    resourceGroup: {id: scope},
    group: {id: groupObjectId, securityEnabled: true},
    assignments: [{principalId: groupObjectId, principalType: 'Group', roleDefinitionId, scope, condition: null}]
  };
}
for (const [name, change, status] of [
  ['exact Reader', () => {}, 'MATCHED_DIRECT_READER'],
  ['wrong tenant', s => s.account.tenantId = groupObjectId, 'CONTEXT_MISMATCH'],
  ['wrong subscription', s => s.account.id = tenantId, 'CONTEXT_MISMATCH'],
  ['wrong resource group', s => s.resourceGroup.id += '-other', 'CONTEXT_MISMATCH'],
  ['non-security group', s => s.group.securityEnabled = false, 'CONTEXT_MISMATCH'],
  ['wrong group', s => s.group.id = tenantId, 'CONTEXT_MISMATCH'],
  ['unapproved group name', s => s.expected.resourceGroup = 'prod', 'INVALID_EXPECTED_CONTEXT'],
  ['missing reader', s => s.assignments = [], 'READER_ABSENT'],
  ['inherited reader', s => s.assignments[0].scope = '/subscriptions/' + subscriptionId, 'REVIEW_REQUIRED'],
  ['different role', s => s.assignments[0].roleDefinitionId = roleDefinitionId.replace(reader, tenantId), 'REVIEW_REQUIRED'],
  ['conditional reader', s => s.assignments[0].condition = 'condition', 'REVIEW_REQUIRED'],
  ['duplicate reader', s => s.assignments.push(s.assignments[0]), 'REVIEW_REQUIRED'],
  ['extra broader assignment', s => s.assignments.push({...s.assignments[0], scope: '/subscriptions/' + subscriptionId}), 'REVIEW_REQUIRED'],
  ['malformed assignment', s => delete s.assignments[0].condition, 'INVALID_ASSIGNMENTS'],
  ['wrong principal', s => s.assignments[0].principalId = tenantId, 'INVALID_ASSIGNMENTS']
]) {
  test(name, () => {
    const s = fixture();
    change(s);
    const copy = structuredClone(s);
    const result = assess(s);
    assert.equal(result.status, status);
    assert.deepEqual(s, copy);
    assert.doesNotMatch(JSON.stringify(result), /11111111|22222222|33333333/);
  });
}
function arm() {
  const role = "subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '" + reader + "')";
  return {
    $schema: 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#',
    parameters: {groupObjectId: {type: 'string'}},
    resources: [{
      type: 'Microsoft.Authorization/roleAssignments', apiVersion: '2022-04-01',
      name: "[guid(resourceGroup().id, parameters('groupObjectId'), " + role + ")]",
      properties: {principalId: "[parameters('groupObjectId')]", principalType: 'Group', roleDefinitionId: '[' + role + ']'}
    }]
  };
}
test('expected emitted Reader contract', () => assertTemplate(arm()));
for (const [name, change] of [
  ['additional resource', t => t.resources.push({type: 'Microsoft.Compute/virtualMachines'})],
  ['wrong role', t => t.resources[0].properties.roleDefinitionId = tenantId],
  ['broader scope', t => t.resources[0].scope = '/'],
  ['default principal', t => t.parameters.groupObjectId.defaultValue = groupObjectId],
  ['non-group principal', t => t.resources[0].properties.principalType = 'User'],
  ['output', t => t.outputs = {secret: {type: 'string'}}]
]) {
  test('template rejects ' + name, () => {
    const t = arm();
    change(t);
    assert.throws(() => assertTemplate(t));
  });
}
