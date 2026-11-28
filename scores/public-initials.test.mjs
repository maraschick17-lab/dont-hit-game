import test from 'node:test';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {publicInitials} from './public-initials.mjs';
import {createBoard} from './server.js';
import {stageScoreBounds} from './score-limits.mjs';

test('public display masks known tokens, substitutions and malformed legacy values', () => {
  for (const value of ['ASS','A55','4SS','KKK','KYS','88','148','<A>','abc','',null,17,'ABCD']) {
    assert.equal(publicInitials(value), 'RTO');
  }
  for (const value of ['WEB','IOS','QA1','ABC','A','17','RTO','J8']) assert.equal(publicInitials(value),value);
});

test('HTTP masking preserves old rows, exact retries, conflicts and ordering', async t => {
  const legacy={id:randomUUID(),initials:'A55',points:999999,milliseconds:120000};
  const rows=new Map([[legacy.id,legacy]]);
  const ordered=()=>[...rows.values()].sort((a,b)=>b.points-a.points||a.milliseconds-b.milliseconds||a.id.localeCompare(b.id));
  const db={async query(sql,args){
    if(sql.startsWith('CREATE '))return {rows:[]};
    if(sql.startsWith('INSERT INTO campaign_scores')){
      const [id,initials,points,milliseconds]=args;
      if(!rows.has(id))rows.set(id,{id,initials,points,milliseconds});
      return {rows:[]};
    }
    if(sql.startsWith('SELECT position'))return {rows:ordered().map((r,i)=>({...r,position:i+1})).filter(r=>r.id===args[0])};
    if(sql.startsWith('SELECT initials'))return {rows:ordered().slice(0,25).map(({initials,points,milliseconds})=>({initials,points,milliseconds}))};
    throw Error('unexpected query');
  }};
  const server=await createBoard(db);
  await new Promise((ok,no)=>{server.once('error',no);server.listen(0,'127.0.0.1',ok)});
  t.after(()=>new Promise(ok=>server.close(ok)));
  const endpoint='http://127.0.0.1:'+server.address().port+'/scores';
  const send=body=>fetch(endpoint,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
  const stages=Array.from({length:4},(_,stage)=>({stage,ms:30000,score:stageScoreBounds(stage,30000).min+10}));
  const run={id:randomUUID(),initials:'KKK',stages};
  const first=await send(run);assert.equal(first.status,200);
  assert.deepEqual(await first.json(),{position:2});
  const retry=await send(run);assert.equal(retry.status,200);assert.deepEqual(await retry.json(),{position:2});
  assert.equal((await send({...run,initials:'RTO'})).status,409);
  const clean={...run,id:randomUUID(),initials:'ABC',stages:stages.map((s,i)=>({...s,score:s.score+(i===0?10:0)}))};
  assert.equal((await send(clean)).status,200);
  const result=await fetch(endpoint);assert.equal(result.status,200);
  const list=await result.json();
  assert.deepEqual(list.map(r=>r.initials),['RTO','ABC','RTO']);
  assert.deepEqual(list.map(r=>r.points),ordered().map(r=>r.points));
  assert.ok(list.every(r=>Object.keys(r).sort().join(',')==='initials,milliseconds,points'));
  assert.equal(rows.get(legacy.id).initials,'A55');
  assert.equal(rows.get(run.id).initials,'KKK');
  assert.equal(rows.size,3);
});
