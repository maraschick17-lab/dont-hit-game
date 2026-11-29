const assert=require('node:assert/strict'),test=require('node:test'),fs=require('node:fs'),vm=require('node:vm');
const source=fs.readFileSync('index.html','utf8');
const start=source.indexOf('const read='),end=source.indexOf('let campaign',start);
function harness(native,local){return vm.runInNewContext(source.slice(start,end)+';({read,save})',{window:{rushNativeGameSave:native},localStorage:local,JSON});}
test('native persistent value takes priority and changes reach the native store',()=>{
 const values=new Map([['rto_endless_unlocked_v1','true']]);
 const native={get:k=>values.get(k),set:(k,v)=>values.set(k,v)};
 const local={getItem:()=>{throw Error('ephemeral origin')},setItem:()=>{throw Error('ephemeral origin')}};
 const h=harness(native,local);
 assert.equal(h.read('rto_endless_unlocked_v1',false),true);
 h.save('dh_mute',true);assert.equal(values.get('dh_mute'),'true');
 assert.equal(harness(native,local).read('dh_mute',false),true);
});
test('legacy local save is imported without overriding a native value',()=>{
 const values=new Map(),old=new Map([['dh_best','42']]);
 const native={get:k=>values.get(k),set:(k,v)=>values.set(k,v)};
 const local={getItem:k=>old.get(k)??null,setItem:(k,v)=>old.set(k,v)};
 const h=harness(native,local);assert.equal(h.read('dh_best',0),42);assert.equal(values.get('dh_best'),'42');
 h.save('dh_best',44);assert.equal(h.read('dh_best',0),44);assert.equal(old.get('dh_best'),'44');
});
test('web-only save and default continue working',()=>{
 const values=new Map(),h=harness(undefined,{getItem:k=>values.get(k)??null,setItem:(k,v)=>values.set(k,v)});
 assert.equal(h.read('dh_mute',false),false);h.save('dh_mute',true);assert.equal(h.read('dh_mute',false),true);
});
test('scoreboard opens with Back as autofocus and keeps Back above inputs',()=>{
 const dialog=source.slice(source.indexOf('<dialog id="scoreboard"'),source.indexOf('<script src="leaderboard.js"'));
 assert.match(dialog,/<button[^>]*data-close autofocus>BACK<\/button>/);
 assert.ok(dialog.indexOf('data-close autofocus')<dialog.indexOf('name="initials"'));
 assert.match(source,/#scoreboard\s*\{position:fixed;/);
 assert.match(source,/#scoreboard \[data-close\]\{position:sticky;top:0;/);
});
