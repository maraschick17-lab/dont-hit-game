const assert=require('node:assert/strict'),fs=require('node:fs'),{chromium,devices}=require('playwright');
(async()=>{const browser=await chromium.launch({headless:true});
try{for(const device of ['iPhone 13','iPhone SE']){
 const context=await browser.newContext({...devices[device],defaultBrowserType:'chromium'}),page=await context.newPage(),errors=[];
 context.on('page',p=>p.on('pageerror',e=>errors.push(String(e))));page.on('pageerror',e=>errors.push(String(e)));
 await context.route('**/*',r=>{const u=new URL(r.request().url());if(u.origin!=='http://127.0.0.1:4173')return r.abort();
 const map={'/':['index.html','text/html'],'/privacy.html':['privacy.html','text/html'],'/support.html':['support.html','text/html'],'/leaderboard.js':['leaderboard.js','application/javascript']};
 if(!map[u.pathname])return r.abort();const [f,type]=map[u.pathname];return r.fulfill({contentType:type,body:fs.readFileSync(f,'utf8')});});
 await page.goto('http://127.0.0.1:4173/');
 for(const [name,path,heading] of [['Privacy policy','privacy.html','Privacy policy'],['Support & reports','support.html','Support and reports']]){
 const [popup]=await Promise.all([context.waitForEvent('page'),page.locator('#box').getByRole('link',{name,exact:true}).click()]);
 await popup.waitForLoadState();assert.equal(new URL(popup.url()).pathname,'/'+path);assert.equal(await popup.locator('h1').innerText(),heading);
 assert(await popup.locator('a[href="mailto:mm17studios@outlook.com"]').isVisible());await popup.close();}
 assert(await page.locator('#play').isVisible());
 await page.locator('#garage').click();await page.locator('#back').click();
 assert.equal(await page.locator('#box [data-help-links]').count(),1);
 await page.locator('#box [data-scores]').click();
 assert(await page.locator('#scoreboard').getByRole('link',{name:'Support & reports'}).isVisible());
 assert.deepEqual(errors,[]);await context.close();console.log(device+': support/privacy navigation and report link passed');
}}finally{await browser.close()}})().catch(e=>{console.error(e);process.exitCode=1});
