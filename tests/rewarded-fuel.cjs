const assert=require('node:assert/strict'),test=require('node:test'),fs=require('node:fs'),vm=require('node:vm');
const source=fs.readFileSync('index.html','utf8');
const fn=source.slice(source.indexOf('function offerRunContinuation('),source.indexOf('// Moving traffic uses world-forward speed'));
function harness(reply){
 const e={rocks:[],shots:[],rockTimer:0,opportunity:{pending:false,earned:false,used:false}},buttons=[],choice={disabled:false};
 let clock=0,nextTimer=0;const timers=new Map();
 const create=()=>({isConnected:true,setAttribute(){},addEventListener(){},getBoundingClientRect(){return {height:44,top:20,bottom:64}},hidden:false,disabled:false});
 choice.addEventListener=(event,fn)=>{choice.onChoice=fn};
 const ctx={endless:e,running:false,networkTask:null,fuel:0,H:844,playerPos:1,playerY:.78,playerLane:1,stage:0,campaignRecovery:{freeUsed:false,assisted:false},dailyCampaign:null,objects:[],particles:[],spawn:0,controls:{style:{}},panel:{style:{display:'flex'}},performance:{now:()=>clock},setInterval(fn){const id=++nextTimer;timers.set(id,fn);return id},clearInterval(id){timers.delete(id)},requestAnimationFrame(){},orbitLoop(){},loop(){},engineStart(){},audio:null,window:{innerHeight:844,rushNativeRewarded:{showFuel:async()=>typeof reply==='function'?reply():reply}},document:{visibilityState:'visible',createElement:create},box:{querySelector(){return null},append(...nodes){buttons.push(...nodes)},querySelectorAll(){return [choice,...buttons.filter(x=>x.id)]}},gateStart(fn){fn()},console};
 vm.createContext(ctx);vm.runInContext(fn,ctx);
 const tick=ms=>{for(let i=0;i<ms;i+=200){clock+=200;for(const fn of [...timers.values()])fn()}};
 const button=(id='rewardedFuel')=>buttons.find(x=>x.id===id);
 return {ctx,e,buttons,choice,tick,button};
}
function next(h){for(const b of h.buttons)b.isConnected=false;h.buttons.length=0;h.ctx.running=false;h.ctx.panel.style.display='flex';h.e.opportunity={pending:false,earned:false,used:false};}
test('cancel, unavailable, consent denial or invalid response never grants; free choice restored',async()=>{for(const result of [false,null,1,'true',()=>{throw Error('no fill')}]){const h=harness(result);h.ctx.offerRewardedFuel(h.e);await h.buttons.find(x=>x.id==='rewardedFuel'||x.id==='rewardedCrash').onclick();assert.equal(h.ctx.fuel,0);assert.equal(h.e.assisted,undefined);assert.equal(h.choice.disabled,false);assert.equal(h.e.opportunity.earned,false)}});
test('two earned rewards in same run; duplicate pending taps and resume cannot grant twice',async()=>{let count=0,resolve;const h=harness(()=>{count++;return new Promise(r=>resolve=r)});for(let i=1;i<=2;i++){h.ctx.fuel=0;h.ctx.offerRewardedFuel(h.e);const b=h.button(),p=b.onclick();await b.onclick();assert.equal(count,i);resolve(true);await p;assert.equal(h.ctx.fuel,40);assert.equal(h.e.assisted,true);assert.equal(h.ctx.running,false);assert.equal(b.textContent,'RESUME ASSISTED FLIGHT');b.onclick();assert.equal(h.ctx.running,true);h.ctx.fuel=12;h.ctx.running=false;b.onclick();assert.equal(h.ctx.fuel,12);assert.equal(h.ctx.running,false);next(h)}});
test('every orbit crash requires a completed ad',async()=>{let calls=0;const h=harness(()=>{calls++;return true});for(let i=1;i<=2;i++){h.ctx.fuel=20;h.ctx.offerOrbitCrashRecovery(h.e);assert.equal(h.buttons.find(x=>x.id==='rewardedFuel'||x.id==='rewardedCrash').id,'rewardedCrash');await h.buttons.find(x=>x.id==='rewardedFuel'||x.id==='rewardedCrash').onclick();assert.equal(calls,i);assert.equal(h.e.assisted,true);assert.equal(h.ctx.fuel,40);assert.equal(h.ctx.running,false);h.buttons.find(x=>x.id==='rewardedFuel'||x.id==='rewardedCrash').onclick();assert.equal(h.ctx.running,true);next(h)}});
test('first campaign crash requires a completed ad; decline preserves restart',async()=>{const h=harness(false);h.ctx.endless=null;h.ctx.fuel=15;h.ctx.offerCampaignRecovery(false,false);assert.equal(h.buttons.find(x=>x.id==='rewardedFuel'||x.id==='rewardedCrash').id,'rewardedCrash');await h.buttons.find(x=>x.id==='rewardedFuel'||x.id==='rewardedCrash').onclick();assert.equal(h.ctx.campaignRecovery.assisted,false);assert.equal(h.ctx.running,false);assert.equal(h.ctx.fuel,15);assert.equal(h.choice.disabled,false)});
test('stale provider response cannot carry to another run',async()=>{let done;const h=harness(()=>new Promise(r=>done=r));h.ctx.offerRewardedFuel(h.e);const p=h.buttons.find(x=>x.id==='rewardedFuel'||x.id==='rewardedCrash').onclick();h.ctx.endless={};done(true);await p;assert.equal(h.ctx.fuel,0);assert.equal(h.e.assisted,undefined)});
test('assisted orbit cannot update records or earn milestone cosmetics',()=>{const r=source.match(/function rememberOrbit\(\)\{[^\n]+/)[0];let saved=0;const ctx={endless:{assisted:true},save(){saved++}};vm.createContext(ctx);vm.runInContext(r,ctx);ctx.rememberOrbit();assert.equal(saved,0)});
test('assisted campaign unlocks but cannot submit scores; fresh start resets flags',()=>{assert.match(source,/else if\(!campaignQualifies\(campaign,campaignRecovery\)\)\{save\('rto_endless_unlocked_v1',true\);box.innerHTML='<h1>ORBIT ACHIEVED — ASSISTED/);assert.match(source,/else\{window.rememberCampaign\(campaign\);campaignVictory\(final\)\}/);assert.match(source,/function start\(\)\{gateStart\(\(\)=>\{dailyCampaign=null;campaign=\[\];campaignRecovery=\{freeUsed:false,assisted:false,failed:false\}/);assert(source.includes('FREE NEW RUN'));assert(source.includes('Fuel Credits: '));assert(!/🪙|GOLDEN IDIOT| coins[ ·)]|Coins:/.test(source))});
test('web without provider gets no free recovery or fake ad offer',()=>{const h=harness(false);h.ctx.window={};h.ctx.offerRewardedFuel(h.e);assert.equal(h.buttons.length,0);h.ctx.offerOrbitCrashRecovery(h.e);assert.equal(h.buttons.length,0)});

test('every crash countdown begins once only after visible opt-out time',async()=>{
 let calls=0;const h=harness(()=>{calls++;return true});
 h.ctx.offerOrbitCrashRecovery(h.e);
 h.ctx.panel.style.display='none';h.tick(8000);assert.equal(calls,0);
 h.ctx.panel.style.display='flex';h.ctx.document.visibilityState='hidden';h.tick(8000);assert.equal(calls,0);
 h.ctx.document.visibilityState='visible';h.ctx.window.innerHeight=50;h.tick(8000);assert.equal(calls,0);
 h.ctx.window.innerHeight=844;h.tick(4800);assert.equal(calls,0);
 h.tick(200);await new Promise(setImmediate);assert.equal(calls,1);
 h.tick(15000);await new Promise(setImmediate);assert.equal(calls,1);
 assert.equal(h.e.opportunity.earned,true);assert.equal(h.ctx.fuel,40);
 h.button('rewardedCrash').onclick();next(h);h.ctx.offerOrbitCrashRecovery(h.e);
 h.tick(5000);await new Promise(setImmediate);assert.equal(calls,2);
});
test('skip and other free choices cancel countdown and never grant reward',async()=>{
 for(const choose of [h=>h.button('skipCrashAd').onclick(),h=>h.choice.onChoice()]){
  let calls=0;const h=harness(()=>{calls++;return true});h.ctx.offerOrbitCrashRecovery(h.e);
  h.tick(1000);choose(h);h.tick(10000);await new Promise(setImmediate);
  assert.equal(calls,0);assert.equal(h.ctx.fuel,0);assert.equal(h.e.opportunity.earned,false);
  assert.equal(h.choice.disabled,false);
 }
});
test('automatic no-fill requests once and remains freely restartable',async()=>{
 let calls=0;const h=harness(()=>{calls++;return false});h.ctx.offerOrbitCrashRecovery(h.e);
 h.tick(5000);await new Promise(setImmediate);h.tick(10000);await new Promise(setImmediate);
 assert.equal(calls,1);assert.equal(h.ctx.fuel,0);assert.equal(h.choice.disabled,false);
 assert.equal(h.button('rewardedCrash').disabled,false);
});
test('daily crash allows assisted recovery but never updates daily records',async()=>{
 const h=harness(true);h.ctx.endless=null;h.ctx.dailyCampaign='2026-12-09';
 h.ctx.offerCampaignRecovery(false,false);h.tick(5000);await new Promise(setImmediate);
 assert.equal(h.ctx.campaignRecovery.assisted,true);
 assert.match(source,/function dailyVictory\(\)\{if\(campaignRecovery.assisted\)/);
 assert.match(source,/not eligible for daily records/);
});
