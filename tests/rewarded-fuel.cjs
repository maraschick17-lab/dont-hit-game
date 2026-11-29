const assert=require('node:assert/strict'),test=require('node:test'),fs=require('node:fs'),vm=require('node:vm');
const source=fs.readFileSync('index.html','utf8');
const fn=source.slice(source.indexOf('function offerRewardedFuel('),source.indexOf('// Moving traffic uses world-forward speed'));
function harness(reply){
 const e={rocks:[]},buttons=[],choice={disabled:false},ctx={endless:e,running:false,networkTask:null,fuel:0,window:{rushNativeRewarded:{showFuel:async()=>reply}},document:{createElement:()=>({isConnected:true,setAttribute(){}})},box:{append(...nodes){buttons.push(...nodes)},querySelectorAll(){return [choice,...buttons.filter(x=>x.id)]}},gateStart(){},console};
 vm.createContext(ctx);vm.runInContext(fn,ctx);ctx.offerRewardedFuel(e);return {ctx,e,buttons,choice};
}
test('no reward on cancellation, failure, or a nonboolean response',async()=>{for(const result of [false,null,1,'true']){const h=harness(result);await h.buttons[0].onclick();assert.equal(h.ctx.fuel,0);assert.equal(h.e.assisted,undefined);assert.equal(h.choice.disabled,false)}});
test('real success marks assisted, grants 40%, and does not immediately resume',async()=>{const h=harness(true);await h.buttons[0].onclick();assert.equal(h.ctx.fuel,40);assert.equal(h.e.assisted,true);assert.equal(h.ctx.running,false);assert.equal(h.buttons[0].textContent,'RESUME ASSISTED FLIGHT');h.ctx.offerRewardedFuel(h.e);assert.equal(h.buttons.length,2)});
test('assisted runs cannot update ordinary records or earn milestone cosmetics',()=>{const r=source.match(/function rememberOrbit\(\)\{[^\n]+/)[0];let saved=0;const ctx={endless:{assisted:true},save(){saved++}};vm.createContext(ctx);vm.runInContext(r,ctx);ctx.rememberOrbit();assert.equal(saved,0)});
test('web or unavailable native provider has no offer',()=>{const h=harness(false);h.ctx.window={};h.ctx.offerRewardedFuel(h.e);assert.equal(h.buttons.length,2)});
