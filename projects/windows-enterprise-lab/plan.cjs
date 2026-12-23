'use strict';
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');

function readFixture() {
  const read = p => JSON.parse(fs.readFileSync(path.join(__dirname, p), 'utf8'));
  return { lab: read('manifest.json'), identity: read('../identity-access-lab/manifest.json') };
}

// Closed, offline model of the disposable lab. Never configures network, AD or SMB.
function buildPlan(lab, identity) {
  assert.equal(lab.domain, 'jpm-lab.test');
  assert.equal(identity.domain, lab.domain);
  assert.equal(lab.netbios, 'JPM-LAB');
  assert.equal(lab.network, '192.168.77.0/24');
  assert.equal(lab.gateway, null);
  const expected = [
    ['JPM-DC1', 'domain-controller', '192.168.77.10', 4],
    ['JPM-FS1', 'file-server', '192.168.77.20', 4],
    ['JPM-CL1', 'client', '192.168.77.30', 8]
  ];
  assert.deepEqual(lab.hosts.map(h => [h.name, h.role, h.ip, h.ramGiB]), expected);
  assert.ok(lab.hosts.every(h => h.dns === '192.168.77.10'));
  assert.equal(new Set(lab.hosts.map(h => h.ip)).size, 3);
  assert.equal(lab.share.name, 'JPM-TeamData');
  assert.equal(lab.share.path, 'C:\\JPM-Lab-TeamData');
  assert.equal(lab.share.encrypt, true);
  assert.deepEqual(lab.share.permissions, {'LAB-Helpdesk':'modify','LAB-Observability':'read'});
  assert.deepEqual([...identity.groups].sort(), ['LAB-Helpdesk','LAB-Observability'].sort());
  assert.equal(identity.rootOu, 'JPM-Lab');
  assert.ok(identity.organizationalUnits.includes('Workstations'));
  assert.deepEqual(identity.users.map(u => [u.name,u.group,u.enabled]), [
    ['lab-ana','LAB-Helpdesk',false], ['lab-luis','LAB-Observability',false], ['lab-guest',null,false]
  ]);
  assert.equal(lab.gpo.name, 'JPM-Lab-Workstation-Lock');
  assert.equal(lab.gpo.target, 'OU=Workstations,OU=JPM-Lab,DC=jpm-lab,DC=test');
  assert.equal(lab.gpo.inactivitySeconds, 300);

  // Intended effective access for the temporary interactive exercise ONLY.
  // Disabled users cannot log on; no real token/ACL evaluation is performed.
  const access = identity.users.map(u => {
    const role = Object.hasOwn(lab.share.permissions, u.group) ? lab.share.permissions[u.group] : 'none';
    return {user:u.name, accountEnabled:u.enabled, exerciseAccess:role,
      exerciseRead:role !== 'none', exerciseWrite:role === 'modify'};
  });
  return {domain:lab.domain, network:lab.network, hosts:lab.hosts,
    vmRamGiB:lab.hosts.reduce((sum,h)=>sum+h.ramGiB,0), access, share:lab.share, gpo:lab.gpo,
    status:'offline plan only; real AD, GPO, SMB and recovery pending'};
}
if (require.main === module) {
  const {lab,identity}=readFixture();
  process.stdout.write(JSON.stringify(buildPlan(lab,identity),null,2)+'\n');
}
module.exports={readFixture,buildPlan};
