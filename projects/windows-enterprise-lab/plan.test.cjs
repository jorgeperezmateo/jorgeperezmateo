'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {readFixture,buildPlan}=require('./plan.cjs');
function plan(mutator=()=>{}) {
  const {lab,identity}=readFixture(); mutator(lab,identity);
  return buildPlan(lab,identity);
}
test('three isolated machines, 16 GiB assigned, DNS only on DC',()=>{
  const p=plan(); assert.equal(p.hosts.length,3); assert.equal(p.vmRamGiB,16);
  assert.ok(p.hosts.every(h=>h.dns==='192.168.77.10'));
});
test('disabled fixture and intended access: modify, read, reject',()=>{
  const p=plan(); assert.deepEqual(p.access.map(x=>[x.exerciseRead,x.exerciseWrite]),[[true,true],[true,false],[false,false]]);
  assert.ok(p.access.every(x=>!x.accountEnabled));
});
test('rejects alternate domain, network and gateway',()=>{
  for(const mutator of [l=>l.domain='corp.example',l=>l.gateway='192.168.77.1',l=>l.network='10.0.0.0/24'])
    assert.throws(()=>plan(mutator));
});
test('rejects duplicated IP, wrong DNS or machine role',()=>{
  for(const mutator of [l=>l.hosts[1].ip=l.hosts[0].ip,l=>l.hosts[2].dns='8.8.8.8',l=>l.hosts[1].role='domain-controller'])
    assert.throws(()=>plan(mutator));
});
test('rejects broader permissions, another path and unencrypted share',()=>{
  for(const mutator of [l=>l.share.permissions.Everyone='modify',l=>l.share.path='C:\\Users',l=>l.share.encrypt=false])
    assert.throws(()=>plan(mutator));
});
test('rejects root/domain controller policy links',()=>{
  for(const target of ['DC=jpm-lab,DC=test','OU=Domain Controllers,DC=jpm-lab,DC=test'])
    assert.throws(()=>plan(l=>l.gpo.target=target));
});
test('rejects enabled user or unplanned privileged group',()=>{
  assert.throws(()=>plan((l,i)=>i.users[0].enabled=true));
  assert.throws(()=>plan((l,i)=>i.groups.push('Domain Admins')));
});
