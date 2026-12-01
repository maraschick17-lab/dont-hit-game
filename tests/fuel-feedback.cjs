const {test}=require('node:test'),assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const html=fs.readFileSync('index.html','utf8');
const marker="if(o.type==='coin'){let v=o.value||1;";
const end="}else if(stageProgress<27){crash();return}";
const start=html.indexOf(marker),stop=html.indexOf(end,start);
assert(start>=0&&stop>start,'actual campaign fuel collision block found');
const pickup=html.slice(start+"if(o.type==='coin'){".length,stop);
function campaign(stage,combo,value,stageProgress=12,fuel=40){
 const events=[],particles=[];
 const ctx={stage,combo,value,stageProgress,fuel,coinRun:0,score:0,elapsed:10,comboUntil:0,H:844,
   o:{lane:1,y:123,value},particles,laneX:()=>42,
   sound:v=>events.push(['sound',v]),pop:()=>assert.fail('routine fuel pickup flashed a message')};
 vm.runInNewContext(pickup,ctx);
 const v=value||1,streak=combo+1,mult=streak>=8?5:streak>=5?3:streak>=3?2:1;
 assert.equal(ctx.fuel,stageProgress>=27?Math.min(fuel,(30-stageProgress)*12):Math.min(100,fuel+17));
 assert.equal(ctx.combo,streak);assert.equal(ctx.comboUntil,16);
 assert.equal(ctx.coinRun,v);assert.equal(ctx.score,15*v*mult);assert.equal(ctx.o.y,944);
 assert.deepEqual(events,[['sound',v]]);assert.equal(particles.length,v===5?14:7);
}
test('all four stages: fuel and combo economy unchanged with no routine flashing text',()=>{
 for(let stage=0;stage<4;stage++)for(let combo of [0,1,2,3,4,6,7,8])for(let value of [1,5])campaign(stage,combo,value);
});
test('fuel cap and protected finish drain unchanged',()=>{campaign(0,0,1,12,96);campaign(3,7,1,28,40)});
test('Endless fuel cell retains gauge, score, sound and particles without a toast',()=>{
 const a=html.indexOf('for(const c of e.cells){c.y+=speed*dt;'),b=html.indexOf('e.cells=e.cells.filter',a);
 assert(a>=0&&b>a,'actual Endless fuel collision block found');
 const calls=[],e={score:0,cells:[{lane:1,y:500}]};
 const ctx={e,fuel:40,speed:300,dt:1/60,py:505,px:1,H:844,laneX:()=>100,
   orbitBurst:(...args)=>calls.push(['burst',...args]),sound:v=>calls.push(['sound',v]),
   pop:()=>assert.fail('Endless fuel pickup flashed a message')};
 vm.runInNewContext(html.slice(a,b),ctx);
 assert.equal(ctx.fuel,66.25);assert.equal(e.score,20);assert.equal(e.cells[0].y,944);
 assert.equal(calls.length,2);assert.deepEqual(calls[1],['sound',1]);
});
test('meaningful close calls, out-of-fuel and approaching-fuel warning remain',()=>{
 assert(html.includes("pop('CLOSE CALL! +12')"));assert(html.includes("pop('OUT OF FUEL!')"));
 assert(html.includes("ctx.fillText(upcoming.value===5?'5× FUEL':'FUEL'"));
 assert(html.includes("ctx.fillText('FUEL ▼'"));
});
