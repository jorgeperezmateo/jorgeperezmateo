'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {assessDevice} = require('./device-readiness.cjs');
const tenant = '11111111-1111-1111-1111-111111111111';
const fixture = [
  '| Device State |', 'AzureAdJoined : YES', 'EnterpriseJoined : NO',
  'DomainJoined : NO', 'Device Name : JPM-MDM1',
  '| Device Details |', 'DeviceAuthStatus : SUCCESS',
  '| Tenant Details |', 'TenantId : ' + tenant,
  'MdmUrl : https://enrollment.example.test/discovery',
  'SettingsUrl : fictitious-private-value',
  '| Diagnostic Data |', 'TenantId : irrelevant'
].join('\r\n');
for (const [label, raw, expected, status] of [
  ['correct cloud-only device', fixture, tenant, 'ENTRA_JOIN_MATCHED'],
  ['wrong tenant', fixture, '22222222-2222-2222-2222-222222222222', 'WRONG_TENANT'],
  ['invalid expected tenant', fixture, 'not-a-guid', 'INVALID_EXPECTED_CONTEXT'],
  ['wrong device', fixture.replace('JPM-MDM1','JORGE'), tenant, 'WRONG_DEVICE'],
  ['domain joined', fixture.replace('DomainJoined : NO','DomainJoined : YES'), tenant, 'NOT_CLOUD_ONLY_PILOT'],
  ['not joined', fixture.replace('AzureAdJoined : YES','AzureAdJoined : NO'), tenant, 'NOT_ENTRA_JOINED'],
  ['impossible flags', fixture.replace('EnterpriseJoined : NO','EnterpriseJoined : YES'), tenant, 'INVALID_CAPTURE'],
  ['missing flag', fixture.replace('DomainJoined : NO',''), tenant, 'INVALID_CAPTURE'],
  ['failed authentication', fixture.replace('SUCCESS','FAILED'), tenant, 'DEVICE_AUTH_UNVERIFIED'],
  ['missing authentication', fixture.replace('DeviceAuthStatus : SUCCESS',''), tenant, 'DEVICE_AUTH_UNVERIFIED'],
  ['no MDM metadata', fixture.replace('https://enrollment.example.test/discovery',''), tenant, 'MDM_CONFIGURATION_MISSING'],
  ['insecure MDM metadata', fixture.replace('https://','http://'), tenant, 'INVALID_CAPTURE'],
  ['duplicate field', fixture.replace('DomainJoined : NO','DomainJoined : NO\nDomainJoined : YES'), tenant, 'INVALID_CAPTURE'],
  ['tenant only in wrong section', fixture.replace('TenantId : ' + tenant,''), tenant, 'INVALID_CAPTURE'],
  ['empty capture', '', tenant, 'INVALID_CAPTURE']
]) {
  test(label, () => {
    const result = assessDevice(raw, expected);
    assert.equal(result.status,status);
    assert.doesNotMatch(JSON.stringify(result), /11111111|fictitious-private|example\.test/);
    if (status === 'ENTRA_JOIN_MATCHED') {
      assert.equal(result.intuneEnrollment, 'UNVERIFIED');
      assert.equal(result.compliance, 'UNVERIFIED');
    }
  });
}
test('non-pilot device cannot be selected', () => {
  assert.equal(assessDevice(fixture,tenant,'JORGE').status,'INVALID_EXPECTED_CONTEXT');
});
