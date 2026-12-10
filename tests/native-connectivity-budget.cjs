const assert=require('node:assert/strict'),test=require('node:test'),fs=require('node:fs'),vm=require('node:vm');
const source=fs.readFileSync('index.html','utf8');
const nativeSource=fs.readFileSync('ios/App/AppDelegate.swift','utf8');
const start=source.indexOf('const NETWORK_MARKER='),end=source.indexOf('let manualPaused=',start);
const probe=source.slice(source.indexOf('function probeNetwork(){'),source.indexOf('function primeNetworkAudio'));
assert.ok(start>=0&&end>start&&probe.startsWith('function probeNetwork'));
function harness({native=false,delay=0,marker='rush-to-orbit-online-v1',status=true,online=true}={}){
 let time=0,id=0,events=new Map(),requests=0,aborted;
 const nav={onLine:online};
 const setTimer=(fn,ms)=>{const key=++id;events.set(key,{fn,at:time+ms});return key};
 const flush=async()=>{for(let i=0;i<16;i++)await Promise.resolve()};
 async function tick(to){for(;;){const next=[...events].sort((a,b)=>a[1].at-b[1].at)[0];if(!next||next[1].at>to)break;events.delete(next[0]);time=next[1].at;next[1].fn();await flush()}time=to;await flush()}
 const env={window:{rushNativeReachabilityBridge:native},navigator:nav,location:{href:'file:///game/index.html'},URL,AbortController,Date:{now:()=>time},setTimeout:setTimer,clearTimeout:key=>events.delete(key),fetch:(_url,options)=>{requests++;aborted=options.signal;return new Promise(resolve=>{if(delay!==Infinity)setTimer(()=>resolve({ok:status,text:async()=>marker}),delay)})}};
 const h=vm.runInNewContext(source.slice(start,end)+probe+';({probeNetwork,invalidate:()=>{networkEpoch++}})',env);
 let result;const begin=()=>h.probeNetwork().then(ok=>{result=ok;return ok});
 return {begin,tick,invalidate:h.invalidate,nav,result:()=>result,count:()=>requests,aborted:()=>!!aborted?.aborted};
}
test('web still fails closed at the original three-second deadline',async()=>{
 const h=harness({delay:3500});const p=h.begin();await h.tick(3000);
 assert.equal(await p,false);assert.equal(h.aborted(),true);
 await h.tick(3500);assert.equal(h.result(),false);
});
test('native allows a delayed successful verified bridge reply, not a guessed connection',async()=>{
 const h=harness({native:true,delay:3500});const p=h.begin();await h.tick(3000);assert.equal(h.result(),undefined);
 await h.tick(3500);assert.equal(await p,true);assert.equal(h.aborted(),false);assert.equal(h.count(),1);
});
test('native still fails closed at the bounded IPC deadline',async()=>{
 const h=harness({native:true,delay:7000});const p=h.begin();await h.tick(6499);assert.equal(h.result(),undefined);
 await h.tick(6500);assert.equal(await p,false);assert.equal(h.aborted(),true);
 await h.tick(7000);assert.equal(h.result(),false);
});
test('native rejects captive portal, unsuccessful response and post-offline stale success',async()=>{
 for(const opts of [{marker:'portal'},{status:false}]){const h=harness({native:true,delay:3500,...opts});const p=h.begin();await h.tick(3500);assert.equal(await p,false)}
 const h=harness({native:true,delay:3500});const p=h.begin();await h.tick(2000);h.nav.onLine=false;h.invalidate();h.nav.onLine=true;await h.tick(3500);assert.equal(await p,false);
 const offline=harness({native:true,online:false});assert.equal(await offline.begin(),false);assert.equal(offline.count(),0);
});
test('genuine native adapter supplies the marker and keeps HTTPS deadlines and validation',()=>{
 assert.match(nativeSource,/Object\.defineProperty\(window, 'rushNativeReachabilityBridge', \{value: true\}\)/);
 assert.match(nativeSource,/config\.timeoutIntervalForResource = 2\.7/);
 assert.match(nativeSource,/response\?\.url == self\.reachabilityURL/);
 assert.match(nativeSource,/rush-to-orbit-online-v1/);
});
