const assert=require('node:assert/strict'),{test}=require('node:test'),fs=require('node:fs');
const html=fs.readFileSync('index.html','utf8');
function makeSimulation(html){
 const destinations=html.slice(html.indexOf('const ORBIT_DESTINATIONS'),html.indexOf('let endless=null;'));
 const label=html.slice(html.indexOf('function orbitDestination'),html.indexOf('function rememberOrbit'));
 const code=html.slice(html.indexOf('function startEndless(){'),html.indexOf('function orbitPlanet'));
 return new Function('seed','mode','lane','H','turbo','limit','startDistance=0',`
 let v=seed,Math=Object.create(globalThis.Math);Math.random=()=>((v=(Math.imul(v,1664525)+1013904223)>>>0)/4294967296);
 ${destinations}${label}
 let frameRequest=0,endless=null,running=false,stage=0,campaign=[],pid=null,tx=null,playerLane=1,playerPos=1,targetPos=1,playerY=.78,targetY=.78,combo=0,roadOffset=0,speed=340,fuel=100,elapsed=0,audio=null,last=0;
 const panel={style:{}},controls={style:{}},performance={now:()=>0};function orbitUnlocked(){return true}function gateStart(action){action()}function rememberOrbit(){}function orbitSound(){}function sound(){}function laneX(x){return x}function requestAnimationFrame(){}function engineStart(){}function orbitLoop(){}
 ${code}
 startEndless();playerPos=targetPos=lane;pid=turbo?1:null;endless.distance=startDistance;endless.region=orbitDestination(startDistance);endless.label=orbitLabel(endless.region,startDistance);
 let seenCells=new Map(), count=0; let reason='',steps=0,collected=0,prior=100,heavy=false,light=false,route=[],seen=new Set();
 while(!reason&&steps++<60*limit){
  let e=endless;
  // Imperfect player deliberately misses every fifth distinct incoming cell.
  if(mode==='imperfect'){const c=e.cells.filter(c=>c.y<H*playerY-20).sort((a,b)=>b.y-a.y)[0];if(c){if(!seenCells.has(c))seenCells.set(c,++count);if(seenCells.get(c)%5!==0)targetPos=c.lane;}}
  if(mode==='straddle')targetPos=.5;
  if(mode==='skilled'){const c=e.cells.filter(c=>c.y<H*playerY-20).sort((a,b)=>b.y-a.y)[0];if(c)targetPos=c.lane;}
  if(mode==='ordinary'&&steps%180===0)targetPos=(targetPos+1)%3;
  playerPos+=(targetPos-playerPos)*(1-Math.exp(-22/60));
  reason=orbitStep(1/60);if(fuel>prior+.1)collected++;prior=fuel;
  for(const c of e.cells){if(!seen.has(c)){seen.add(c);route.push(c.lane)} if(c.y<H*playerY-35&&e.rocks.some(r=>r.lane===c.lane&&r.y<H*playerY+45))throw Error('fuel lane obstructed');}
  heavy||=e.rocks.some(r=>r.max>1);light||=e.rocks.some(r=>r.max===1);
 }
 return {time:Math.round(endless.time),distance:Math.round(endless.distance),reason:reason||'cap',collected,fuel:Math.round(fuel),destroyed:endless.destroyed,heavy,light,route};`);
}
const run=makeSimulation(html);
test('Each destination has bounded wave parameters and only chooses available lanes',()=>{
 const defs=html.slice(html.indexOf('const ORBIT_DESTINATIONS'),html.indexOf('let endless=null;'));
 const laneFn=html.slice(html.indexOf('function orbitWaveLane'),html.indexOf('function orbitStep'));
 const {destinations,waves,choose}=new Function(defs+laneFn+';return {destinations:ORBIT_DESTINATIONS,waves:ORBIT_WAVES,choose:orbitWaveLane}')();
 assert.equal(waves.length,destinations.length);assert.equal(new Set(waves.map(w=>w.name)).size,waves.length);
 for(const w of waves){assert(w.rate>=.9&&w.rate<=1.1);assert(Math.abs(w.armor)<=.15);for(const choices of [[],[0],[1],[2],[0,2],[0,1],[1,2]])for(let i=0;i<12;i++){
  const lane=choose(choices,w.pattern,i,.41);assert(choices.length?choices.includes(lane):lane===null);
 }}
 for(const d of destinations)for(const turbo of [false,true]){
  const skilled=run(42,'skilled',1,844,turbo,90,d.at);
  const passive=[0,1,2].map(l=>run(42,'passive',l,844,turbo,90,d.at));
  assert(skilled.time>=80,JSON.stringify({d:d.name,skilled}));assert(skilled.time>Math.max(...passive.map(p=>p.time)),JSON.stringify({d:d.name,skilled,passive}));
  console.log(JSON.stringify({destination:d.name,turbo,skilled:skilled.time,passive:passive.map(p=>p.time)}));
 }
});
test('Endless route requires active steering and preserves reachable fuel',()=>{
 for(const h of [667,844])for(const turbo of [false,true])for(const seed of [1,2,7,42,2026]){
  const passive=[0,1,2].map(l=>run(seed,'passive',l,h,turbo,300));
  const ordinary=run(seed,'ordinary',1,h,turbo,300);
  const skill=run(seed,'skilled',1,h,turbo,300);
  for(const p of passive){assert(p.time<100,JSON.stringify(p));assert.notEqual(p.reason,'cap');}
  assert(skill.time>=240,JSON.stringify(skill));assert(skill.time>2*Math.max(...passive.map(p=>p.time)));
  assert(skill.collected>=60);assert(skill.heavy&&skill.light);assert(skill.destroyed>0);
  assert(skill.route.every((l,i)=>!i||Math.abs(l-skill.route[i-1])===1));
  console.log(JSON.stringify({h,turbo,seed,passive:passive.map(p=>p.time),ordinary:ordinary.time,skilled:skill.time}));
 }
});
test('stage finish copy and restart destination',()=>{assert(!html.includes('bonus coins'));assert(html.includes('Next destination:'));assert(html.includes('FLY AGAIN'));});

test('Distance fuel tuning preserves skilled free play and creates natural missed-pickup consequences',()=>{
 const newBurn='const burn=Math.min(pid!==null?6.45:6.65,(pid!==null?4.8:5.6)+difficulty*.85+.8*Math.min(1,e.distance/180));';
 const oldBurn='const burn=(pid!==null?4.8:5.6)+difficulty*.85;';
 assert.equal(html.split(newBurn).length,2);
 const baseline=makeSimulation(html.replace(newBurn,oldBurn).replace('fuel-dt*burn*1.25*','fuel-dt*burn*').replace('fuel+26.25','fuel+21'));
 // Both late-game burn ceilings stay below ideal 21 / 3.1 pickup throughput.
 assert(6.65<21/3.1 && 6.45<6.65);
 let turboBefore=0,turboAfter=0;
 for(const h of [667,844])for(const turbo of [false,true])for(const seed of [1,2,7,42,2026]){
  const skill=run(seed,'skilled',1,h,turbo,300);
  const long=run(seed,'skilled',1,h,turbo,600);
  const before=baseline(seed,'imperfect',1,h,turbo,300);
  const after=run(seed,'imperfect',1,h,turbo,300);
  const straddle=run(seed,'straddle',1,h,turbo,300);
  assert.equal(skill.reason,'cap',JSON.stringify({h,turbo,seed,skill}));
  assert.notEqual(long.reason,'OUT OF FUEL',JSON.stringify({h,turbo,seed,long}));
  assert(straddle.time<100 && straddle.reason!=='cap');
  assert(after.time<=before.time,JSON.stringify({h,turbo,seed,before,after}));
  if(turbo){turboBefore+=Number(before.reason==='OUT OF FUEL');turboAfter+=Number(after.reason==='OUT OF FUEL');}
  console.log(JSON.stringify({h,turbo,seed,skilled:skill.time,skilledLong:long.time,skilledLongReason:long.reason,priorImperfect:before.time,priorReason:before.reason,tunedImperfect:after.time,tunedReason:after.reason,straddle:straddle.time}));
 }
 assert.equal(turboBefore,0);
 assert(turboAfter>=7,'Imperfect turbo play should naturally run out on most tested seeds, not all collision paths');
});

test('20% smaller effective Endless reserve preserves a feasible skilled free route',()=>{
 const previous=makeSimulation(html.replace('fuel-dt*burn*1.25*','fuel-dt*burn*').replace('fuel+26.25','fuel+21'));
 let passiveBefore=0,passiveAfter=0,ordinaryBefore=0,ordinaryAfter=0;
 for(const h of [667,844])for(const turbo of [false,true])for(const seed of [1,2,7,42,2026]){
  assert.equal(run(seed,'skilled',1,h,turbo,300).reason,'cap');
  passiveBefore+=previous(seed,'passive',1,h,turbo,300).time;
  passiveAfter+=run(seed,'passive',1,h,turbo,300).time;
  ordinaryBefore+=previous(seed,'ordinary',1,h,turbo,300).time;
  ordinaryAfter+=run(seed,'ordinary',1,h,turbo,300).time;
 }
 assert(passiveAfter<passiveBefore*.85);
 assert(ordinaryAfter<ordinaryBefore*.85);
 console.log(JSON.stringify({passiveBefore,passiveAfter,ordinaryBefore,ordinaryAfter,scenarios:20}));
});
