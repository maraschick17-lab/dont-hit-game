const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');

const source=fs.readFileSync('ios/App/AppDelegate.swift','utf8');
const traceSource=source.match(/\/\/ QA_NETWORK_TRACE_BEGIN([\s\S]*?)\/\/ QA_NETWORK_TRACE_END/)[1].trim();
const marker='file:///App/Web/reachability.txt?check=private-query-value';

function harness(fetch,report) {
  const events=[];
  const window=Object.assign(new EventTarget(),{fetch,location:{href:'file:///App/Web/index.html'},navigator:{onLine:true}});
  const document=Object.assign(new EventTarget(),{hidden:false});
  const install=vm.runInNewContext('('+traceSource+')',{window,document,URL,Date});
  install(report||((event)=>events.push(event)));
  return {window,document,events};
}

test('observing a delayed successful native probe preserves promise, arguments and unread response',async()=>{
  let resolve,seen;
  const original=new Promise(r=>{resolve=r});
  const h=harness(function(...args){seen={receiver:this,args};return original});
  const options={method:'GET',signal:new AbortController().signal};
  const result=h.window.fetch(marker,options);
  assert.equal(result,original);
  assert.equal(seen.receiver,h.window);
  assert.equal(seen.args[0],marker);
  assert.equal(seen.args[1],options);
  assert.equal(options.signal.aborted,false);
  const response=new Response('rush-to-orbit-online-v1');
  resolve(response);
  assert.equal(await result,response);
  assert.equal(response.bodyUsed,false);
  assert.deepEqual(h.events.map(e=>e.event),['probe-start','probe-response']);
  assert.equal(h.events[1].detail,'ok');
  assert.equal(JSON.stringify(h.events).includes('private-query-value'),false);
  for(const event of h.events)assert.deepEqual(Object.keys(event).sort(),['at','detail','event','probe']);
});

test('a real abort and native rejection remain an abort, never a supplied success',async()=>{
  let reject;
  const original=new Promise((_,r)=>{reject=r});
  const h=harness(()=>original);
  const controller=new AbortController();
  const result=h.window.fetch(marker,{signal:controller.signal});
  assert.equal(result,original);
  controller.abort();
  const failure=new DOMException('Aborted','AbortError');
  reject(failure);
  await assert.rejects(result,error=>error===failure);
  assert.deepEqual(h.events.map(e=>e.event),['probe-start','probe-abort','probe-rejection']);
  assert.equal(h.events.at(-1).detail,'AbortError');
});

test('unrelated fetches and synchronous failures retain their original behavior',async()=>{
  const response=new Response('ordinary');
  const original=Promise.resolve(response);
  const h=harness(()=>original);
  assert.equal(h.window.fetch('https://example.invalid/scores'),original);
  await original;
  assert.equal(h.events.length,0);
  const failure=new TypeError('original fetch failure');
  const bad=harness(()=>{throw failure});
  assert.throws(()=>bad.window.fetch(marker),error=>error===failure);
  assert.deepEqual(bad.events.map(e=>e.event),['probe-start','probe-rejection']);
});

test('logging failures and path/visibility observation cannot change transport or page state',async()=>{
  const response=new Response('unchanged');
  const original=Promise.resolve(response);
  const silent=harness(()=>original,()=>{throw new Error('diagnostic unavailable')});
  assert.equal(silent.window.fetch(marker),original);
  assert.equal(await original,response);
  const h=harness(()=>Promise.resolve(response));
  h.window.dispatchEvent(new Event('offline'));
  h.window.dispatchEvent(new Event('online'));
  h.document.hidden=true;
  h.document.dispatchEvent(new Event('visibilitychange'));
  assert.deepEqual(h.events.map(e=>e.event),['window-offline','window-online','visibility']);
  assert.equal(h.window.navigator.onLine,true);
  assert.equal(h.document.hidden,true);
});
