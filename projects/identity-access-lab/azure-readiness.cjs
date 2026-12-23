'use strict';

const fs = require('node:fs');
const assert = require('node:assert/strict');

const reader = 'acdd72a7-3385-48ef-bd42-f606fba81ae7';
const guid = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const same = (a, b) => typeof a === 'string' && typeof b === 'string' &&
  a.toLowerCase() === b.toLowerCase();

function assess(snapshot) {
  const {expected: e, account, resourceGroup, group, assignments} = snapshot ?? {};
  if (!e || ![e.tenantId, e.subscriptionId, e.groupObjectId].every(v => typeof v === 'string' && guid.test(v)) ||
      !['rg-lab-support', 'rg-lab-monitoring'].includes(e.resourceGroup)) {
    return {status: 'INVALID_EXPECTED_CONTEXT'};
  }
  const scope = '/subscriptions/' + e.subscriptionId + '/resourceGroups/' + e.resourceGroup;
  if (!same(account?.tenantId, e.tenantId) || !same(account?.id, e.subscriptionId) ||
      account.state !== 'Enabled' || !same(resourceGroup?.id, scope) ||
      !same(group?.id, e.groupObjectId) || group.securityEnabled !== true) {
    return {status: 'CONTEXT_MISMATCH'};
  }
  if (!Array.isArray(assignments) || assignments.some(a => !a ||
    !same(a.principalId, e.groupObjectId) || a.principalType !== 'Group' ||
    typeof a.roleDefinitionId !== 'string' || typeof a.scope !== 'string' ||
    !(a.condition === null || typeof a.condition === 'string'))) {
    return {status: 'INVALID_ASSIGNMENTS'};
  }
  const role = '/subscriptions/' + e.subscriptionId + '/providers/Microsoft.Authorization/roleDefinitions/' + reader;
  const matching = assignments.filter(a => same(a.scope, scope) &&
    same(a.roleDefinitionId, role) && a.condition === null).length;
  const unexpected = assignments.length - matching;
  const status = unexpected || matching > 1 ? 'REVIEW_REQUIRED' :
    matching === 1 ? 'MATCHED_DIRECT_READER' : 'READER_ABSENT';
  return {status, matching, unexpected};
}

function assertTemplate(template) {
  assert.match(template.$schema, /\/2019-04-01\/deploymentTemplate\.json#$/);
  assert.deepEqual(Object.keys(template.parameters), ['groupObjectId']);
  assert.equal(template.parameters.groupObjectId.type, 'string');
  assert.equal(Object.hasOwn(template.parameters.groupObjectId, 'defaultValue'), false);
  assert.equal(template.resources.length, 1);
  const [resource] = template.resources;
  assert.equal(resource.type, 'Microsoft.Authorization/roleAssignments');
  assert.equal(resource.apiVersion, '2022-04-01');
  assert.deepEqual(Object.keys(resource).sort(), ['apiVersion', 'name', 'properties', 'type']);
  assert.deepEqual(Object.keys(resource.properties).sort(), ['principalId', 'principalType', 'roleDefinitionId']);
  assert.equal(resource.properties.principalId, "[parameters('groupObjectId')]");
  assert.equal(resource.properties.principalType, 'Group');
  const roleExpression = "[subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '" + reader + "')]";
  assert.equal(resource.properties.roleDefinitionId, roleExpression);
  assert.equal(resource.name, "[guid(resourceGroup().id, parameters('groupObjectId'), " + roleExpression.slice(1, -1) + ")]");
  assert.equal(Object.keys(template.outputs ?? {}).length, 0);
}

if (require.main === module) {
  try {
    const [mode, file, ...extra] = process.argv.slice(2);
    if (extra.length || !['--snapshot', '--template'].includes(mode) || !file) throw new Error();
    const data = JSON.parse(fs.readFileSync(file === '-' ? 0 : file, 'utf8'));
    if (mode === '--template') {
      assertTemplate(data);
      console.log('PASS: offline Reader template contract');
    } else {
      const result = assess(data);
      console.log(JSON.stringify(result));
      if (result.status !== 'MATCHED_DIRECT_READER') process.exitCode = 1;
    }
  } catch {
    console.error('FAIL: invalid input or template contract');
    process.exitCode = 1;
  }
}
module.exports = {assess, assertTemplate};
