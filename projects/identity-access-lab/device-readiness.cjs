'use strict';

const fs = require('node:fs');
const guid = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
const sections = {
  'Device State': ['AzureAdJoined', 'EnterpriseJoined', 'DomainJoined', 'Device Name'],
  'Device Details': ['DeviceAuthStatus'],
  'Tenant Details': ['TenantId', 'MdmUrl']
};

// Accept only documented fields in their own sections. Never echo raw input.
function parseStatus(raw) {
  if (typeof raw !== 'string' || raw.length > 1000000) throw new Error('Invalid capture');
  const result = {};
  let section = '';
  for (const line of raw.split(/\r?\n/)) {
    const header = /^\s*\|\s*([^|]+?)\s*\|\s*$/.exec(line);
    if (header) { section = header[1].trim(); continue; }
    const field = /^\s*([^:]+?)\s*:\s*(.*?)\s*$/.exec(line);
    if (!field || !Object.hasOwn(sections, section) || !sections[section].includes(field[1])) continue;
    if (Object.hasOwn(result, field[1])) throw new Error('Duplicate field');
    result[field[1]] = field[2];
  }
  return result;
}

function assessDevice(raw, expectedTenant, expectedDevice = 'JPM-MDM1') {
  if (typeof expectedTenant !== 'string' || !guid.test(expectedTenant) ||
      expectedDevice !== 'JPM-MDM1') return { status: 'INVALID_EXPECTED_CONTEXT' };
  let s;
  try { s = parseStatus(raw); } catch { return {status: 'INVALID_CAPTURE'}; }
  const flags = [s.AzureAdJoined, s.EnterpriseJoined, s.DomainJoined];
  if (!flags.every(v => ['YES', 'NO'].includes(v)) ||
      (s.AzureAdJoined === 'YES' && s.EnterpriseJoined === 'YES')) {
    return { status: 'INVALID_CAPTURE' };
  }
  if (s['Device Name']?.toUpperCase() !== expectedDevice) return {status: 'WRONG_DEVICE'};
  if (s.DomainJoined === 'YES' || s.EnterpriseJoined === 'YES') {
    return {status: 'NOT_CLOUD_ONLY_PILOT'};
  }
  if (s.AzureAdJoined === 'NO') return {status: 'NOT_ENTRA_JOINED'};
  if (!s.TenantId || !guid.test(s.TenantId)) return {status: 'INVALID_CAPTURE'};
  if (s.TenantId.toLowerCase() !== expectedTenant.toLowerCase()) return {status: 'WRONG_TENANT'};
  if (s.DeviceAuthStatus !== 'SUCCESS') return {status: 'DEVICE_AUTH_UNVERIFIED'};
  if (typeof s.MdmUrl !== 'string' || !s.MdmUrl) return {status: 'MDM_CONFIGURATION_MISSING'};
  try {
    const url = new URL(s.MdmUrl);
    if (url.protocol !== 'https:' || url.username || url.password) throw new Error();
  } catch { return {status: 'INVALID_CAPTURE'}; }
  // An MDM URL is discovery metadata only, not proof of enrollment.
  return {status: 'ENTRA_JOIN_MATCHED', intuneEnrollment: 'UNVERIFIED', compliance: 'UNVERIFIED'};
}

if (require.main === module) {
  try {
    if (process.argv.length !== 2) throw new Error();
    const result = assessDevice(fs.readFileSync(0, 'utf8'), process.env.JPM_EXPECTED_TENANT);
    console.log(JSON.stringify(result));
    if (result.status !== 'ENTRA_JOIN_MATCHED') process.exitCode = 1;
  } catch {
    console.error('FAIL: unable to inspect status');
    process.exitCode = 1;
  }
}
module.exports = {assessDevice};
