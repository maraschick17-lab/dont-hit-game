// Actual mobile UI with candidate-only state instrumentation. No production HTTP.
const assert=require('node:assert/strict'),fs=require('node:fs'),{chromium,devices}=require('playwright');
const html=fs.readFileSync('index.html','utf8'),board=fs.readFileSync('leaderboard.js','utf8');
const marker='draw()})();';
assert.equal(html.split(marker).length,2);
const source=html.replace(marker,"window.__pauseQA={state:()=>({running,manualPaused,networkPaused,stage,elapsed,stageProgress,fuel,score,roadOffset,playerPos,targetPos,objects:objects.map(o=>({...o})),orbit:endless&&{time:endless.time,distance:endless.distance,score:endless.score},campaign:campaign.map(x=>x.stage),qualifies:campaignQualifies(campaign,campaignRecovery)}),safe:()=>{objects=[];spawn=100},complete:()=>{stageProgress=30},collision:()=>{fuel=20;crash(false)}};draw()})();");
(async()=>{const browser=await chromium.launch({executablePath:process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH,headless:true,args:['--autoplay-policy=no-user-gesture-required']});
try{for(const device of ['iPhone 13','iPhone SE']){
 const context=await browser.newContext({...devices[device],defaultBrowserType:'chromium'}),page=await context.newPage(),errors=[],external=[];
 page.on('pageerror',e=>errors.push(String(e)));
 await page.addInitScript(()=>{Object.defineProperty(window,'rushScoreMode',{value:'offline'});window.rushNativeRewarded={showFuel:async()=>true};});
 await page.route('**/*',route=>{const u=new URL(route.request().url());if(u.origin!=='http://127.0.0.1:4173'){external.push(u.href);return route.abort()}
 if(u.pathname==='/')return route.fulfill({contentType:'text/html',body:source});
 if(u.pathname==='/leaderboard.js')return route.fulfill({contentType:'application/javascript',body:board});
 if(u.pathname==='/reachability.txt')return route.fulfill({body:'rush-to-orbit-online-v1'});
 return route.abort()});
 const tap=async id=>{await page.locator(id).waitFor({state:'visible'});await page.locator(id).tap()};
 const state=()=>page.evaluate(()=>window.__pauseQA.state());
 const running=()=>page.waitForFunction(()=>window.__pauseQA.state().running&&!window.__pauseQA.state().manualPaused&&!window.__pauseQA.state().networkPaused);
 const paused=async()=>{await tap('#pauseGame');await page.locator('#resumeGame').waitFor({state:'visible'});assert((await state()).manualPaused);const before=await state();await page.waitForTimeout(300);assert.deepEqual(await state(),before,'manual pause freezes every observed simulation field');return before};
 const resume=async()=>{await tap('#resumeGame');await running();await page.locator('#pauseGame').waitFor({state:'visible'})};
 const finish=async()=>{await page.evaluate(()=>window.__pauseQA.complete());await page.locator('#nextstage').waitFor({state:'visible'})};
 await page.goto('http://127.0.0.1:4173/');
 assert(await page.locator('#endlessLocked').isVisible());assert.equal(await page.locator('#endless').count(),0);
 assert.equal(await page.locator('[data-scores]').isVisible(),false);
 // Simulate a real legacy save, including earned cosmetics and unrelated records.
 await page.evaluate(()=>{localStorage.setItem('rto_endless_unlocked_v1','true');localStorage.setItem('dh_bank','123');localStorage.setItem('dh_owned','[true,true,false,false]');localStorage.setItem('rto_campaign_records_v1','{"score":1234,"finishes":1,"seconds":120}')});
 await page.reload();assert(await page.locator('#endless').isVisible());
 await tap('#garage');assert.match(await page.locator('#box').innerText(),/Fuel Credits: 123/);assert.match(await page.locator('#box').innerText(),/RED ROCKET — OWNED/);
 assert.equal(await page.evaluate(()=>JSON.parse(localStorage.getItem('rto_campaign_records_v1')).score),1234);
 assert.equal(await page.evaluate(()=>localStorage.getItem('rto_endless_perfect_v1')),null);
 await page.evaluate(()=>localStorage.clear());await page.reload();
 await tap('#play');await running();await page.evaluate(()=>window.__pauseQA.safe());
 await paused();await tap('#exitGame');await tap('#stayPaused');assert((await state()).manualPaused);await resume();
 await paused();await tap('#exitGame');await tap('#confirmExit');assert.equal((await state()).running,false);assert(await page.locator('#endlessLocked').isVisible());assert(await page.locator('#go').isVisible());
 await tap('#go');await running();await page.evaluate(()=>window.__pauseQA.collision());
 await tap('#rewardedCrash');await page.getByText('RESUME ASSISTED RUN',{exact:true}).waitFor();await tap('#rewardedCrash');await running();await page.evaluate(()=>window.__pauseQA.safe());await paused();await resume();
 for(let i=0;i<4;i++){assert.equal((await state()).stage,i);await finish();if(i<3){await tap('#nextstage');await running()}}
 assert.match(await page.locator('#box h1').innerText(),/ASSISTED/);
 assert.equal(await page.evaluate(()=>localStorage.getItem('rto_endless_unlocked_v1')),'true');assert.equal(await page.evaluate(()=>localStorage.getItem('rto_endless_perfect_v1')),null);assert(await page.locator('#endless').isVisible());
 await tap('#nextstage');await running();
 for(let i=0;i<4;i++){assert.equal((await state()).stage,i);await page.evaluate(()=>window.__pauseQA.safe());await paused();await resume();await finish();if(i<3){assert.match(await page.locator('#box').innerText(),new RegExp('Perfect run: '+(i+1)+' / 4'));await tap('#nextstage');await running()}}
 assert((await state()).qualifies);assert.equal(await page.evaluate(()=>localStorage.getItem('rto_endless_unlocked_v1')),'true');assert.equal(await page.evaluate(()=>localStorage.getItem('rto_endless_perfect_v1')),'true');
 assert.equal(await page.locator('[data-scores]').isVisible(),false);
 await tap('#endless');await running();await paused();await resume();await paused();await tap('#exitGame');await tap('#confirmExit');
 assert.equal((await state()).running,false);assert(await page.locator('#endless').isVisible());
 await page.reload();assert(await page.locator('#endless').isVisible());assert.equal(await page.locator('[data-scores]').isVisible(),false);
 await tap('#daily');await tap('#dailyStart');await running();await paused();await resume();await paused();await tap('#exitGame');await tap('#confirmExit');
 assert(await page.locator('#endless').isVisible());assert.equal(await page.evaluate(()=>localStorage.getItem('dh_pending_campaign')),null);
 assert.deepEqual(errors,[]);assert.deepEqual(external,[]);
 console.log(device+': pause/resume, confirmed exit, assisted unlock, four-stage perfect unlock, persistence, daily/endless pause and offline score isolation passed');
 await context.close();
}}finally{await browser.close()}})().catch(e=>{console.error(e);process.exitCode=1});
