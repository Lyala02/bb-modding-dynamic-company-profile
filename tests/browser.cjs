// Render production UI with actual native controls and optional current UI scripts.
const fs=require('fs'),path=require('path'),assert=require('assert'),crypto=require('crypto');
const config=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const root=path.resolve(__dirname,'..'),out=path.resolve(config.output),ref=path.join(root,'artifacts/reference/vanilla');
if(!out.startsWith(path.join(root,'artifacts')+path.sep))throw Error('Output escapes DCP');
fs.mkdirSync(out,{recursive:true});
for(const key of ['TEMP','TMP','TMPDIR','LOCALAPPDATA','APPDATA']){const p=path.join(out,key);fs.mkdirSync(p,{recursive:true});process.env[key]=p;}
const {chromium}=require(config.playwright);
const vm=require('vm'),acornContext={exports:{},module:{exports:{}}};
vm.runInNewContext(process.binding('natives')['internal/deps/acorn/acorn/dist/acorn'],acornContext);
const acorn=acornContext.exports;
const source=fs.readFileSync(path.join(root,'mod/ui/mods/dynamic_company_profile/company.js'),'utf8');
const tree=acorn.parse(source,{ecmaVersion:5});
function coherent(node,parent,grandparent){
 if(node.type==='FunctionDeclaration'&&parent&&parent.type!=='Program'&&!(parent.type==='BlockStatement'&&grandparent&&/^(FunctionDeclaration|FunctionExpression)$/.test(grandparent.type)&&grandparent.body===parent))throw Error('Coherent forbids nested block function declarations');
 for(const value of Object.values(node))if(Array.isArray(value)){for(const child of value)if(child&&child.type)coherent(child,node,parent);}else if(value&&value.type)coherent(value,node,parent);
}
coherent(tree,null,null);
const fixture=JSON.parse(fs.readFileSync(path.join(root,'artifacts/fixture.json'),'utf8'));
assert(fixture.Passives&&['None','Experience','All','Turnover'].every(k=>fixture.Passives[k]),'Run the 0.6 backend validator to produce permanent-benefit projections');
// Produced by the pure-state suite through production report/profile projections.
// Reject internal ledgers at the fixture boundary, before any DOM-only checks.
const publicCompanyKeys=['Owner','Score','UID','Name','FateDay','Kind','Status','Gap','Rank','PlayerCredit','Registered','Region','Source','Banner','Employer','Movement','Focus','Standing','News','Captain','History'].sort();
assert(fixture.UI080&&fixture.UI080.Active&&fixture.UI080.Disbanded,'Run the current public UI/API 0.8 suite to produce living-company fixtures');
assert(fixture.Ventures&&fixture.Ventures.Active&&fixture.Ventures.Destroyed&&fixture.Ventures.Cold,'Run the 0.5 backend validator to produce hybrid company fixtures');
assert(fixture.Captains090&&fixture.Captains090.Successor,'Run current captain projection regressions before browser qualification');
for(const state of Object.values(fixture.Captains090).filter(v=>v&&v.Companies))for(const row of state.Companies.Rows){
 assert.deepEqual(Object.keys(row).sort(),publicCompanyKeys,'Captain report contains only public fields');
 if(row.Captain)assert.deepEqual(Object.keys(row.Captain).sort(),['Day','Name','PersonUID','Provenance','Status','Style']);
 for(const entry of row.History||[])assert.deepEqual(Object.keys(entry).sort(),['Day','Kind','Name','PersonUID','PreviousName','PreviousPersonUID','Provenance','Result','Work']);
}
for(const state of Object.values(fixture.Ventures)){
 assert(state.Companies&&Array.isArray(state.Companies.Rows)&&Array.isArray(state.Charters));
 for(const row of state.Companies.Rows)assert.deepEqual(Object.keys(row).sort(),publicCompanyKeys,'A public company report must not expose internal state');
 for(const profile of state.Charters)assert.deepEqual(Object.keys(profile).sort(),['Background','Doctrine','Practice','UID'],'A public profile must contain only the deliberate sidecar');
}
const report={status:'failed',nativeGameplayAccepted:false,completedModes:[],cases:[],errors:[],sourceHashes:{},captureReadiness:[],controlGeometry:[]};
// Local image requests can finish after a tab's text is already measurable.
// Capture only completed assets, including fonts; never mask an unknown error.
const allowedAssetErrors=['http://dcp.test/gfx/ui/banners/banner_missing_test.png'];
async function capture(page,options){
 await page.waitForFunction(()=>{
  const images=Array.from(document.images).filter(image=>image.getAttribute('src'));
  return (!document.fonts||document.fonts.status==='loaded')&&images.every(image=>image.complete);
 },null,{timeout:5000});
 const assets=await page.evaluate(()=>({fonts:document.fonts?document.fonts.status:'unsupported',images:Array.from(document.images).filter(image=>image.getAttribute('src')).map(image=>({src:image.currentSrc||image.src,complete:image.complete,width:image.naturalWidth,height:image.naturalHeight}))}));
 const broken=assets.images.filter(image=>!image.complete||image.width<=0||image.height<=0);
 assert(broken.every(image=>image.complete&&allowedAssetErrors.includes(image.src)),'Capture assets failed: '+path.basename(options.path)+' '+JSON.stringify(broken));
 report.captureReadiness.push({file:path.basename(options.path),images:assets.images.length,fonts:assets.fonts,allowedAssetErrors:broken.map(image=>image.src)});
 await page.screenshot(options);
}
const hash=raw=>crypto.createHash('sha256').update(raw).digest('hex');
function runtimeHashes(dir=path.join(root,'mod')){let hashes={};for(const item of fs.readdirSync(dir,{withFileTypes:true})){const f=path.join(dir,item.name);if(item.isDirectory())Object.assign(hashes,runtimeHashes(f));else hashes[path.relative(root,f).split(path.sep).join('/')]=hash(fs.readFileSync(f));}return hashes;}
report.runtimeHashes=runtimeHashes();
report.fixtureSHA256=hash(fs.readFileSync(path.join(root,'artifacts/fixture.json')));
report.harnessSHA256=hash(fs.readFileSync(__filename));
function harnessSourceHashes(){
 const files=fs.readdirSync(__dirname).filter(name=>name.endsWith('.cjs')).sort();
 return Object.fromEntries(files.map(name=>['tests/'+name,hash(fs.readFileSync(path.join(__dirname,name)))]));
}
report.harnessSourceHashes=harnessSourceHashes();
const origin='http://dcp.test';
async function run(){
 let browser;
 try{
 browser=await chromium.launch({executablePath:config.browser,headless:true,args:['--disable-background-networking','--disable-breakpad','--disable-crash-reporter']});
 for(const mode of (config.surface4k||config.standalone?['standalone']:['standalone','dcd','dcd-ne'])){
  const context=await browser.newContext({viewport:{width:1280,height:720},serviceWorkers:'block'}),page=await context.newPage();
  page.on('pageerror',e=>report.errors.push(mode+': '+e.stack));
  page.on('console',e=>{if(e.type()==='error')report.errors.push(mode+': '+e.text());});
  await page.route('**/*',route=>{
   const u=new URL(route.request().url());let name=decodeURIComponent(u.protocol==='coui:'?u.host+u.pathname:u.pathname).replace(/^\/+/, '');
   if(name==='harness')return route.fulfill({contentType:'text/html',body:'<style>html{font-size:10px}body{margin:0;background:#211c15}.root-screen,.world-screen{position:absolute;left:0;right:0;top:0;bottom:0}</style><div class="root-screen"><div class="world-screen ui-control"><div class="topbar-container"><div class="left-module-container"></div><div class="middle-module-container"></div><div class="right-module-container"></div></div></div></div>'});
   if(name==='gfx/ui/banners/banner_missing_test.png')return route.fulfill({status:200,body:'not an image'});
   let base=name.startsWith('gfx/ui/mods/dynamic_company_profile/')?path.join(root,'mod'):ref;
   if(name.startsWith('mod/')){base=root;}
   const f=path.resolve(base,name);
   if(!f.startsWith(path.resolve(base)+path.sep)||!fs.existsSync(f)){report.errors.push('Missing asset: '+name);return route.fulfill({status:404,body:'Missing'});}
   let raw=fs.readFileSync(f);if(f.endsWith('.css'))raw=Buffer.from(raw.toString().replace(/coui:\/\/(?:data\/)?/g,origin+'/').replace(/@import\s+url\([^)]*H:[^)]*\);/g,''));
   return route.fulfill({body:raw,contentType:({'.css':'text/css','.js':'text/javascript','.png':'image/png','.ttf':'font/ttf'})[path.extname(f)]||'application/octet-stream'});
  });
  await page.goto(origin+'/harness');
  for(const f of ['globals.css','colors.css','controls.css','controls/button.css','controls/list.css','extern/jquery-aciScrollBar/css/aciScrollBar.desk.css','fonts.css','screens/world/world_screen.css','screens/world/controls/world_screen.css','screens/world/modules/world_screen_topbar/world_screen_topbar_options_module.css'])await page.addStyleTag({url:origin+'/ui/'+f});
  for(const f of ['extern/jquery-2.1.4.min.js','extern/velocity.min.js','extern/jquery-aciScrollBar/js/jquery.mousewheel.js','extern/jquery-aciScrollBar/js/jquery.aciScrollBar.js','helper.js','keys.js','controls/button.js','controls/list.js','screens/tooltip/tooltip_identifier.js','screens/tooltip/modules/tooltip_module.js','screens/world/world_screen.js','screens/world/modules/world_screen_topbar/world_screen_topbar_identifiers.js','screens/world/modules/world_screen_topbar/world_screen_topbar_options_module.js'])await page.addScriptTag({path:path.join(ref,'ui',f)});
  await page.evaluate(data=>{
   window.Constants={BROWSER_MODE:false};window.Asset={};window.Path={GFX:'http://dcp.test/gfx/'};
   window.Screens={};window.registerScreen=function(name,s){Screens[name]=s;};
   window.tooltipResult=null;window.nativeTooltip=new TooltipModule();nativeTooltip.mSQHandle='tooltip';
   nativeTooltip.hideTileTooltip=function(){};nativeTooltip.hideUITooltip=function(){clearTimeout(this.mShowUITooltipTimer);window.tooltipResult=null;};
   nativeTooltip.showTooltip=function(element,data){this.notifyBackendQueryTooltipData(data,function(result){window.tooltipResult=result;});};
   Screens.Tooltip={isConnected:function(){return true;},getModule:function(){return nativeTooltip;}};
   window.pending=[];window.delay=false;window.detailDelay=false;window.detailReplies=[];window.nativeDetail=null;window.nativePops=0;window.fixture=data;window.companyCase='Active';window.companyReport=null;window.companyResponses=[];
   window.SQ={call:function(handle,method,args,callback){
    if(method==='DCP_onCompanyPressed'){Screens.CompanyProfileScreen.show({Summary:fixture.Summary,OpenToken:10});return;}
    if(method==='onClose'){Screens.CompanyProfileScreen.hide();return;}
    if(method==='onCompanyDetailOpen'){
     var reply=Object.assign({Accepted:true},args);nativeDetail=Object.assign({},args);
     if(detailDelay)detailReplies.push(function(){callback(reply);});else callback(reply);return;
    }
    if(method==='onCompanyDetailClose'){
     if(nativeDetail&&nativeDetail.Epoch===args.Epoch&&nativeDetail.OpenToken===args.OpenToken&&nativeDetail.Serial===args.Serial){var closed=nativeDetail;nativeDetail=null;nativePops++;Screens.CompanyProfileScreen.onCompanyDetailClosed(closed);}
     if(callback)callback(true);return;
    }
    if(method==='onCompanies'){
     var living=companyCase.indexOf('Living')===0,hybrid=companyCase==='Hybrid'||companyCase==='HybridCold',sample=living?fixture.UI080[args.Filter==='destroyed'?'Destroyed':args.Filter==='disbanded'?'Disbanded':args.Filter==='unknown'?'Unknown':companyCase.slice(6)||'Active']:hybrid?fixture.Ventures[args.Filter==='destroyed'?'Destroyed':companyCase==='HybridCold'?'Cold':'Active']:null;
     if(companyCase.indexOf('Captain')===0)sample=fixture.Captains090[companyCase.slice(7)];
     var base=sample?sample.Companies:fixture.Companies[companyCase==='Empty'?'Empty':args.Filter==='active'?companyCase:args.Filter==='destroyed'?'Destroyed':'Unknown'];
     var c=JSON.parse(JSON.stringify(base)),rows=living&&(args.Filter==='disbanded'||args.Filter==='unknown')?sample.Rows:!sample&&args.Filter==='destroyed'&&companyCase!=='Empty'?fixture.Companies.DestroyedRows:c.Rows;
     c.Rows=rows.slice(args.Page*25,args.Page*25+25);c.Page=args.Page;c.Filter=args.Filter;if(companyReport!==null)c.ReportID=companyReport;
     var answer={Epoch:args.Epoch,OpenToken:args.OpenToken,Request:args.Request,Companies:c,Charters:sample?JSON.parse(JSON.stringify(sample.Charters)):companyCase==='Charters'?fixture.Identity.Charters:[]};
     companyResponses.push(JSON.parse(JSON.stringify(answer)));
     if(delay)pending.push(function(){callback(answer);});else callback(answer);return;
    }
    if(method==='onQuery'){
     var rows=fixture.Rows.slice().reverse().filter(function(r){return args.Kind==='all'||r.Kind===args.Kind;});
     var response={Epoch:args.Epoch,OpenToken:args.OpenToken,Request:args.Request,Kind:args.Kind,Chronicle:{Page:args.Page,PageSize:25,Total:rows.length,Rows:rows.slice(args.Page*25,args.Page*25+25)}};
     if(delay)pending.push(function(){callback(response);});else callback(response);
    }
   }};
   // Declared native-notification adapter. DOM Escape itself never pops; the
   // real native world key path is separately tested through installed source.
   window.nativeEscape=function(){if(nativeDetail){var closed=nativeDetail;nativeDetail=null;nativePops++;Screens.CompanyProfileScreen.onCompanyDetailClosed(closed);}else Screens.CompanyProfileScreen.close();};
  },fixture);
  await page.addScriptTag({path:path.join(ref,'ui/screens/world/modules/world_screen_topbar/world_screen_topbar_datasource.js')});
  await page.addScriptTag({path:path.join(ref,'ui/assets.js')});
  await page.evaluate(()=>{Path.GFX='http://dcp.test/gfx/';});
  const companionCSS=async (label,dir,names)=>{
   for(const name of names){
    const raw=fs.readFileSync(path.join(dir,name));
    report.sourceHashes[mode+'/'+label+'/'+name]=hash(raw);
    await page.addStyleTag({content:raw.toString().replace(/coui:\/\/(?:data\/)?/g,origin+'/')});
   }
  };
  if(mode!=='standalone'){
   const native=['screens/character/character_screen.js','screens/character/modules/character_screen_right_panel/character_screen_right_panel_module.js','screens/character/modules/character_screen_right_panel/character_screen_right_panel_header_module.js','screens/character/modules/character_screen_right_panel/character_screen_perks_module.js','screens/world/world_obituary_screen.js','screens/tactical/tactical_combat_result_screen.js'];
   for(const f of native)await page.addScriptTag({path:path.join(ref,'ui',f)});
   const dcdRoot=config.dcdUIRoot||path.join(root,'../bb-modding-dynamic-character-dossier/mod/ui/mods/dynamic_character_dossier');
   for(const name of ['dismissal','character_screen','dossier_actions','dossier_chronicle','dossier','memorial','archive_search','honours','story_perks']){
    const raw=fs.readFileSync(path.join(dcdRoot,name+'.js'));report.sourceHashes[mode+'/DCD/'+name]=hash(raw);await page.addScriptTag({content:raw.toString()});
   }
   await companionCSS('DCD',dcdRoot,['dossier.css','button_sizes.css','epithets.css','archive_search.css','honours.css','story_perks.css']);
  }
  if(mode==='dcd-ne'){
   await page.addScriptTag({path:path.join(ref,'ui/screens/tactical/tactical_screen.js')});
   const neRoot=config.neUIRoot||path.join(root,'../bb-modding-narrative-expansion/mod/ui/mods/narrative_expansion_stage1');
   const raw=fs.readFileSync(path.join(neRoot,'echo_markers.js'));report.sourceHashes[mode+'/NE/echo_markers']=hash(raw);await page.addScriptTag({content:raw.toString()});
   await companionCSS('NE',neRoot,['echo_markers.css']);
  }
  await page.addStyleTag({url:origin+'/mod/ui/mods/dynamic_company_profile/company.css'});
  await page.addScriptTag({content:source});
  await page.evaluate(()=>{
   window.topbar=new WorldScreenTopbarOptionsModule({addListener:function(){}});topbar.mSQHandle='topbar';topbar.create($('.right-module-container'));
   Screens.CompanyProfileScreen.onConnection('company');
  });

  await require('./reading_keys.cjs').run({page,assert,capture,out,mode,report});
  if(config.readingKeysOnly){await context.close();continue;}
  await require('./native_ui_followup.cjs').run({page,assert,mode,report,capture,out});
  if(config.nativeFollowupOnly){await context.close();continue;}
  await require('./bug_audit.cjs').run({page,assert,capture,out,mode,report});
  await require('./focus_feedback.cjs').run({page,assert,capture,out,mode,report});
  if(config.surface4k){await require('./surface_4k.cjs').run({page,assert,out,report,config});await context.close();continue;}
  if(config.bugAuditOnly){await context.close();continue;}
  if(config.finalCritic){await require('./final_critic.cjs').run({page,assert,capture,out,mode,report,ref,origin});if(config.finalCriticOnly){await context.close();continue;}}
  for(const [width,height,font] of [[1280,720,10],[1600,900,10],[1066,600,8],[1600,900,12.5],[1920,1080,15],[2560,1440,20],[1280,720,12],[1920,1080,10],[2304,1536,10],[2560,1440,10]]){
   await page.setViewportSize({width,height});await page.evaluate(size=>document.documentElement.style.fontSize=size+'px',font);
   for(const view of ['overview','chronicle','companies']){
    await page.evaluate(view=>{var s=Screens.CompanyProfileScreen;s.mTab=view;s.show({Summary:fixture.Summary,OpenToken:22});},view);
    if(view==='companies')await page.locator('.dcp-company-open').first().waitFor();
    const metrics=await page.locator('.dcp-dialog').first().evaluate(e=>({words:e.innerText.trim().split(/\s+/).filter(Boolean).length,buttons:e.querySelectorAll('[role=button],button').length,controls:Array.from(e.querySelectorAll('.dcp-button')).filter(b=>b.getClientRects().length&&getComputedStyle(b).display!=='none').length,overflow:e.scrollWidth>e.clientWidth+1,text:e.innerText}));
    report.controlGeometry.push({mode,width,height,font,view,...await require('./compact-ui.cjs').check({page,assert})});
    await capture(page,{path:path.join(out,mode+'-'+width+'-'+font+'-'+view+'.png')});
    assert(!metrics.overflow,'dialog horizontally overflows');
    assert(await page.locator('.dcp-body').first().evaluate(e=>e.scrollWidth<=e.clientWidth+1),'Body horizontal overflow');
    assert.equal(await page.locator('.dcp-tabs [role=tab]').count(),3);
    assert.equal(await page.locator('.dcp-dialog > .dcp-heading .dcp-title').first().textContent(),{overview:'Company',chronicle:'Chronicle',companies:'Companies'}[view],'Dialog heading identifies its current view');
    assert.equal(await page.locator('.dcp-passive-total,.dcp-character-totals,.dcp-progress,.dcp-chronicle-guide').count(),0);
    if(view==='overview'){
     assert.deepEqual(await page.locator('.dcp-stats .dcp-stat-label').allTextContents(),['Brothers','Victories','Contracts','Renown'],'compact counters keep their visible stat names at every scale');
     assert(await page.locator('.dcp-stat-copy').evaluateAll(nodes=>nodes.every(e=>{const a=e.getBoundingClientRect(),b=e.parentNode.getBoundingClientRect();return a.left>=b.left-.75&&a.right<=b.right+.75&&a.top>=b.top-.75&&a.bottom<=b.bottom+.75;})),'named counter text stays inside its cell at every scale');
     assert.equal(await page.locator('.dcp-stat').count(),4);
     assert.equal(await page.locator('.dcp-unearned').count(),0);
     for(const medal of await page.locator('.dcp-honour').all()){
      const id=await medal.getAttribute('data-honour-id');
      if(/^dcp_(first_victory|ten_victories|five_streak|ten_contracts|thirty_days|twelve_members|top_three|unique_lead|rival_defeated)$/.test(id)){
       assert.equal(await medal.locator('.dcp-medal-art').count(),1,'Built-in honours use their composed illustration');
       assert.equal(await medal.locator('.dcp-medal-frame,.dcp-medal-centre').count(),0,'Do not double-frame custom art');
      }
     }
     await page.locator('.dcp-honour').first().hover();await page.waitForFunction(()=>tooltipResult&&tooltipResult.length>=2);
     assert((await page.evaluate(()=>tooltipResult)).some(r=>r.text.indexOf('Earned day')===0),'Earned date belongs on hover');
     await page.mouse.move(0,0);await page.locator('.dcp-prospects').focus();await page.locator('.dcp-prospects').press('Enter');assert(await page.locator('.dcp-unearned').count()>0);
     assert(await page.locator('.dcp-prospects').evaluate(e=>e===document.activeElement),'Unearned toggle retains keyboard focus after redraw');
     await page.waitForTimeout(250); // Native focus schedules its tooltip after150ms.
     assert.equal(await page.evaluate(()=>tooltipResult),null,'Qualification focus restoration does not open an unsolicited tooltip');
     assert.equal(await page.locator('.dcp-medal-art').count(),9,'All nine built-in illustrations load when qualifications are revealed');
     await page.locator('.dcp-unearned').first().hover();await page.waitForFunction(()=>tooltipResult&&tooltipResult.length>=2);
     const futureBonus=await page.evaluate(()=>Screens.CompanyProfileScreen.mData.Honours.find(h=>!h.Earned&&h.PassiveBonus));
     assert(futureBonus,'Fixture must contain a bonus-bearing unearned honour');
     await page.locator('[data-honour-id="'+futureBonus.ID+'"]').hover();await page.waitForFunction(name=>tooltipResult&&tooltipResult[0].text===name,futureBonus.Name);
     assert((await page.evaluate(()=>tooltipResult)).some(r=>r.text==='When earned: '+futureBonus.PassiveBonus),'Unearned honour effect must remain conditional');
     await page.locator('.dcp-prospects').click();assert.equal(await page.locator('.dcp-unearned').count(),0);
    }
    if(view==='chronicle'){
     assert.equal(await page.locator('.dcp-record-filter').count(),5,'Every Chronicle view has a visible working native button');
     assert.equal(await page.locator('.dcp-entries .dcp-entry').count(),25);
     assert(await page.locator('.dcp-chronicle-scroll').evaluate(host=>{const edge=host.getBoundingClientRect().bottom;return [...host.querySelectorAll('.dcp-entry')].every(row=>{const r=row.getBoundingClientRect();return r.top>=edge-.6||r.bottom<=edge+.6;});}),'Chronicle opens with complete rows, never a chopped next entry');
     const nativeScroll=await page.evaluate(()=>{var s=Screens.CompanyProfileScreen,l=s.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container');return {lists:l.length,framed:l.hasClass('has-frame'),overflow:v[0].scrollHeight>v[0].clientHeight,bar:l.aciScrollBar('vertical').is(':visible')};});
     assert.deepEqual(nativeScroll,{lists:1,framed:false,overflow:true,bar:true},'Overflowing Chronicle uses a visible unframed native scrollbar');
     const expandable=page.locator('.dcp-entry-head[aria-expanded]').first();
     if(await expandable.count()){
      await expandable.press('Enter');assert(await expandable.evaluate(e=>e.getAttribute('aria-expanded')==='true'&&e.nextElementSibling.getClientRects().length>0));
      await expandable.press('Space');assert(await expandable.evaluate(e=>e.getAttribute('aria-expanded')==='false'));
     }
     assert(await page.locator('.dcp-entry-static').evaluateAll(es=>es.every(e=>!e.querySelector('.dcp-entry-toggle'))),'No plus control for an already complete account');
     await page.locator('.dcp-record-filter[data-filter=battles]').click();assert(await page.locator('.dcp-entry').count()<=25);
     assert(await page.locator('.dcp-record-filter[aria-pressed=true]').evaluate(e=>e===document.activeElement),'Chronicle filter retains keyboard focus');
    }
    if(view==='companies') {
     assert.equal(await page.locator('.dcp-record-filter').count(),4,'Every company status has a visible working native button');
     assert.equal(await page.locator('.dcp-pagination:visible').count(),0,'Do not show redundant page buttons');
     await page.locator('.dcp-record-filter[data-filter=destroyed]').click();
     assert(await page.locator('.dcp-record-filter[aria-pressed=true]').evaluate(e=>e===document.activeElement),'Company filter retains keyboard focus');
     await page.locator('.dcp-record-filter[data-filter=active]').click();
    }
    report.cases.push({mode,width,height,font,view,metrics,status:'passed'});
   }
   await page.evaluate(()=>{companyCase='CaptainSuccessor';var s=Screens.CompanyProfileScreen;s.mCompanyFilter='active';s.mTab='companies';s.render();});
   await page.locator('.dcp-company-open[data-company-profile=true]').first().click();
   await page.mouse.move(0,0); // Isolate programmatic focus from an actual pointer hover over the resized child.
   await page.waitForTimeout(250);
   assert.equal(await page.evaluate(()=>tooltipResult),null,'Initial child Close focus does not open a tooltip');
   await capture(page,{path:path.join(out,mode+'-'+width+'-'+font+'-profile.png')});
   report.controlGeometry.push({mode,width,height,font,view:'profile',...await require('./compact-ui.cjs').check({page,assert,popup:true})});
   await page.locator('.dcp-company-popup-close').evaluate(e=>e.blur());await page.locator('.dcp-company-popup-close').focus();
   await page.waitForFunction(()=>tooltipResult&&tooltipResult[0].text==='Close');
   assert.equal((await page.evaluate(()=>tooltipResult))[0].text,'Close','Deliberate focus still opens native help after initial quiet focus');
   const profileMetrics=await page.locator('.dcp-company-popup').evaluate(e=>({words:e.innerText.trim().split(/\s+/).filter(Boolean).length,buttons:e.querySelectorAll('[role=button],button').length,text:e.innerText}));
   assert(profileMetrics.words<70,'Company profile must not become a prose wall');
   assert.equal(await page.locator('.dcp-company-profile-copy').count(),0);
   assert.equal(await page.locator('.dcp-company-popup .dcp-title').textContent(),'Company profile');
   assert.equal(await page.locator('.dcp-captain-label').textContent(),'Captain','Captain identity has a visible role label');
   assert((await page.locator('.dcp-record-day').allTextContents()).every(day=>/^Day \d+$/.test(day)),'Chronology dates explicitly say Day');
   assert.equal(await page.locator('.dcp-company-popup-body .dcp-native-list.aciScrollBar').count(),1,'Child profile uses the native list');
   await page.locator('.dcp-profile-seal').first().hover();await page.waitForFunction(()=>tooltipResult&&tooltipResult[0].text==='Background');
   assert((await page.evaluate(()=>tooltipResult)).some(r=>r.type==='description'&&r.text.length>10),'Company background remains available on hover');
   report.cases.push({mode,width,height,font,view:'profile',metrics:profileMetrics,status:'passed'});
   await page.mouse.move(0,0);await page.evaluate(()=>nativeEscape());
   await page.waitForTimeout(250);
   assert.equal(await page.evaluate(()=>tooltipResult),null,'Restored company row stays quiet after the native focus delay');
   await page.evaluate(()=>companyCase='Active');
  }

  // Detached public reports and native popup ownership remain unchanged by presentation.
  await page.evaluate(()=>{companyCase='LivingActive';var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:31});});
  assert.equal(await page.locator('.dcp-company-open[data-company-profile=true]').count(),15);
  for(let index=0;index<15;index++){
   const row=page.locator('.dcp-company-open[data-company-profile=true]').nth(index);await row.scrollIntoViewIfNeeded();await row.press(index%2?'Enter':'Space');
   assert.equal(await page.locator('.dcp-company-popup').count(),1);await page.evaluate(()=>nativeEscape());assert(await row.evaluate(e=>document.activeElement===e));
  }
  report.cases.push({mode,name:'all-fifteen-company-profiles-and-native-close-focus',checks:45,status:'passed'});
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;s.mTab='companies';s.render();detailDelay=true;});
  await page.locator('.dcp-company-open').first().click();
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;s.mTab='overview';s.render();detailReplies.splice(0).forEach(fn=>fn());detailDelay=false;});
  assert.equal(await page.locator('.dcp-company-popup').count(),0);assert(await page.evaluate(()=>nativeDetail===null));
  await page.setViewportSize({width:1600,height:900});await page.evaluate(()=>document.documentElement.style.fontSize='10px');
  const originalRows=await page.evaluate(()=>JSON.parse(JSON.stringify(fixture.Rows)));
  await page.evaluate(()=>{
   fixture.Rows=[
    {ID:1,Day:1,Kind:'people',Title:'Hermann joins',Text:'A new brother joined the company.',Participants:[{UID:1,Name:'Hermann',DossierUID:null}]},
    {ID:2,Day:3,Kind:'battles',Title:'Brigand raiders',Text:'Result: victory. Company casualties: 0.',Participants:[]},
    {ID:3,Day:8,Kind:'contracts',Title:'Caravan escort',Text:'Contract completed. Crowns received: 300.',Participants:[]},
    {ID:4,Day:15,Kind:'stories',Title:'The old message',Text:'Hermann brought the letter home. The widow sent him back to the road with bread.',Participants:[{UID:1,Name:'Hermann',DossierUID:null}]},
    {ID:5,Day:19,Kind:'people',Title:'Alwin falls',Text:'His death was recorded by the company.',Participants:[{UID:2,Name:'Alwin',DossierUID:null}]},
    {ID:6,Day:22,Kind:'stories',Title:'A captain’s account',Text:'The captain remembered the long road. '+new Array(8).join('They had taken work in the north and returned to the southern towns. '),Participants:[]}
   ];
   var s=Screens.CompanyProfileScreen;s.mKind='all';s.mPage=0;s.mTab='chronicle';s.render();
  });
  await page.locator('.dcp-entry-head[aria-expanded]').first().press('Enter');
  assert(await page.locator('.dcp-entry-detail:visible').count()>0,'A long account opens with the keyboard');
  await page.locator('.dcp-entry-head[aria-expanded]').first().press('Space');
  await page.mouse.move(0,0);
  await capture(page,{path:path.join(out,mode+'-varied-life-chronicle.png')});
  assert(await page.locator('.dcp-entries').innerText().then(t=>t.includes('no brothers fell')&&t.includes('widow sent him back')),'Visible accounts keep the event and its human context');
  await page.evaluate(rows=>{fixture.Rows=rows;Screens.CompanyProfileScreen.render();},originalRows);
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;s.mTab='chronicle';delay=true;s.show({Summary:fixture.Summary,OpenToken:32});s.hide();s.show({Summary:fixture.Summary,OpenToken:33});pending.pop()();pending.splice(0).forEach(fn=>fn());delay=false;});
  assert.equal(await page.locator('.dcp-entry').count(),25);
  report.cases.push({mode,name:'stale-detail-and-list-replies',checks:3,status:'passed'});
  // Both lists use production-generated pages beyond the first 25 records.
  // The callback may be delayed while the user chooses a different control.
  let pagerChecks=0;
  const expectPager=(value,message)=>{pagerChecks++;assert(value,message);};
  for(const view of ['chronicle','companies']){
   await page.evaluate(view=>{companyCase='Active';var s=Screens.CompanyProfileScreen;s.mTab=view;s.show({Summary:fixture.Summary,OpenToken:41});},view);
   if(view==='companies')await page.locator('.dcp-record-filter[data-filter=destroyed]').click();
   const total=await page.evaluate(view=>view==='chronicle'?fixture.Rows.length:fixture.Companies.Destroyed.Total,view);
   expectPager(total>25,'Production fixture has another '+view+' page');
   await page.locator('.dcp-page-next').focus();await page.locator('.dcp-page-next').press('Enter');
   expectPager(await page.evaluate(view=>view==='chronicle'?Screens.CompanyProfileScreen.mPage===1:Screens.CompanyProfileScreen.mCompanyPage===1,view),'Next reaches the second '+view+' page');
   if(total>50){
    expectPager(await page.locator('.dcp-page-next').evaluate(e=>e===document.activeElement),'Next retains focus on an intermediate page');
    await page.evaluate(total=>{var s=Screens.CompanyProfileScreen;s.mPage=Math.ceil(total/25)-2;s.render();},total);
    await page.locator('.dcp-page-next').focus();await page.locator('.dcp-page-next').press('Space');
   }
   expectPager(await page.locator('.dcp-page-next').evaluate(e=>e.getAttribute('disabled')==='disabled'),'Last-page Next is disabled');
   expectPager(await page.locator('.dcp-page-previous').evaluate(e=>e===document.activeElement),'Last-page Next falls back to enabled Previous');
   await page.evaluate(view=>{var s=Screens.CompanyProfileScreen;if(view==='chronicle')s.mPage=1;else s.mCompanyPage=1;s.render();},view);
   await page.locator('.dcp-page-previous').focus();await page.locator('.dcp-page-previous').press('Enter');
   expectPager(await page.locator('.dcp-page-previous').evaluate(e=>e.getAttribute('disabled')==='disabled'),'First-page Previous is disabled');
   expectPager(await page.locator('.dcp-page-next').evaluate(e=>e===document.activeElement),'First-page Previous falls back to enabled Next');
   await page.evaluate(()=>delay=true);
   await page.locator('.dcp-page-next').press('Enter');
   expectPager(await page.evaluate(()=>document.activeElement===Screens.CompanyProfileScreen.mBody[0]),'Pending page owns a temporary focus anchor');
   await page.locator('.dcp-close').focus();await page.evaluate(()=>{pending.shift()();delay=false;});
   expectPager(await page.locator('.dcp-close').evaluate(e=>e===document.activeElement),'Delayed '+view+' page must not steal focus from Close');
  }
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;s.mTab='chronicle';s.show({Summary:fixture.Summary,OpenToken:42});delay=true;});
  await page.locator('.dcp-page-next').focus();await page.locator('.dcp-page-next').press('Enter');
  await page.locator('.dcp-tab-overview').focus();await page.locator('.dcp-tab-overview').press('Enter');
  await page.evaluate(()=>{pending.shift()();delay=false;});
  expectPager(await page.locator('.dcp-tab-overview').evaluate(e=>e===document.activeElement),'Stale page reply must not steal focus after a tab change');
  expectPager(await page.locator('.dcp-pagination').count()===0,'Stale reply cannot restore the old pager');
  report.cases.push({mode,name:'exact-pagination-focus-disabled-boundaries-and-delayed-replies',checks:pagerChecks,status:'passed'});
  let scrollChecks=0;
  const expectScroll=(value,message)=>{scrollChecks++;assert(value,message);};
  await page.evaluate(()=>{companyCase='LivingActive';var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:43});});
  expectScroll(await page.evaluate(()=>{var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container');return v[0].scrollHeight>v[0].clientHeight&&l.aciScrollBar('vertical').is(':visible');}),'Overflowing standings has a native track and thumb');
  expectScroll(await page.evaluate(()=>{var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container');l.trigger('mousewheel',[-1]);return v.scrollTop()>0;}),'Normalized native wheel moves the standings viewport');
  expectScroll(await page.evaluate(()=>{var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container');l.trigger('scroll',{top:90});return Math.abs(v.scrollTop()-90)<=1;}),'Native programmatic scroll reaches the requested row position');
  await page.evaluate(()=>{var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list');l.trigger('scroll',{top:0});});
  await page.locator('.dcp-company-open[data-company-profile=true]').first().click();
  expectScroll(await page.evaluate(()=>tooltipResult===null),'Modal initial Close focus is quiet');
  await page.locator('.dcp-company-popup-body').focus();await page.locator('.dcp-company-popup-close').focus();
  await page.waitForFunction(()=>tooltipResult&&tooltipResult[0].text==='Close');
  expectScroll(await page.evaluate(()=>tooltipResult[0].text==='Close'),'Deliberate keyboard Close focus still shows help');
  await page.locator('.dcp-profile-seal').first().hover();await page.waitForFunction(()=>tooltipResult&&tooltipResult[0].text==='Background');
  expectScroll(await page.evaluate(()=>tooltipResult[0].text==='Background'),'Mouse hover still shows profile information');
  await page.evaluate(()=>{var b=$('.dcp-company-popup-body');b.css({height:'10rem',bottom:'auto'});$(window).trigger('resize');});
  expectScroll(await page.evaluate(()=>{var l=$('.dcp-company-popup-body .dcp-native-list'),v=l.aciScrollBar('container');return v[0].scrollHeight>v[0].clientHeight&&l.aciScrollBar('vertical').is(':visible');}),'Small profile viewport has a visible native scrollbar');
  await page.evaluate(()=>{window.detachedDCPList=$('.dcp-company-popup-body .dcp-native-list');nativeEscape();});
  expectScroll(await page.evaluate(()=>!detachedDCPList.aciScrollBar('skinned')&&!$.contains(document.documentElement,detachedDCPList[0])),'Closed child destroys its native widget before removal');
  expectScroll(await page.evaluate(()=>tooltipResult===null),'Returning focus to the origin row is quiet');
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;s.mTab='overview';s.show({Summary:fixture.Summary,OpenToken:44});s.mBody.css({height:'18rem',bottom:'auto'});$(window).trigger('resize');});
  expectScroll(await page.evaluate(()=>{var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container');return v[0].scrollHeight>v[0].clientHeight&&l.aciScrollBar('vertical').is(':visible');}),'Small company sheet viewport also uses a native scrollbar');
  await page.locator('.dcp-prospects').focus();
  const scrollBefore=await page.evaluate(()=>Screens.CompanyProfileScreen.mBody.find('.dcp-native-list').aciScrollBar('container').scrollTop());
  await page.locator('.dcp-prospects').press('Enter');
  expectScroll(await page.evaluate(before=>Math.abs(Screens.CompanyProfileScreen.mBody.find('.dcp-native-list').aciScrollBar('container').scrollTop()-before)<=1,scrollBefore),'Qualifications redraw retains the native viewport scroll position');
  expectScroll(await page.evaluate(()=>tooltipResult===null),'Qualification restoration remains quiet in an overflowing sheet');
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;window.detachedDCPList=s.mBody.find('.dcp-native-list');s.mTab='chronicle';s.render();});
  expectScroll(await page.evaluate(()=>!detachedDCPList.aciScrollBar('skinned')&&!$.contains(document.documentElement,detachedDCPList[0])),'Tab redraw destroys the previous native widget');
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;s.mBody.css({height:'',bottom:''});s.hide();});
  expectScroll(await page.locator('.dcp-native-list.aciScrollBar').count()===0,'Hidden screen has no active native scroll widgets');
  expectScroll(await page.evaluate(()=>{var events=$._data(detachedDCPList[0],'events')||{};return Object.values(events).every(rows=>rows.every(row=>row.namespace!=='dcp-scroll'));}),'Destroyed widget releases its custom wheel handler');
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen,d=JSON.parse(JSON.stringify(fixture.Summary));d.Recent[0].Day=268;s.mTab='overview';s.show({Summary:d,OpenToken:45});});
  expectScroll(await page.evaluate(()=>{var r=$('.dcp-recent').first(),day=r.find('.dcp-record-day')[0],title=r.find('.dcp-record-title')[0];return day.textContent==='Day 268'&&day.getBoundingClientRect().right<=title.getBoundingClientRect().left+.5;}),'Explicit Day 268 keeps its own date column');
  report.cases.push({mode,name:'native-scrollbars-wheel-scroll-lifecycle-and-quiet-focus',checks:scrollChecks,status:'passed'});
  await page.setViewportSize({width:640,height:480});
  await page.evaluate(()=>{
   document.documentElement.style.fontSize='12px';
   var s=Screens.CompanyProfileScreen;s.mTab='overview';s.show({Summary:fixture.Summary,OpenToken:46});
   s.mKind='contracts';s.mPage=2;
  });
  const recentStory=page.locator('.dcp-open-chronicle').nth(2);
  const recentID=await recentStory.getAttribute('data-record-id');
  await recentStory.focus();await recentStory.press('Enter');
  const exactEntry=page.locator('.dcp-entry-head[data-record-id="'+recentID+'"]');
  assert(await exactEntry.evaluate(e=>e===document.activeElement),'Recent activation focuses the exact record instead of the old filter or page');
  assert(await page.locator('.dcp-record-filter[data-filter=all]').getAttribute('aria-pressed')==='true','Recent entry uses the unfiltered first page');
  assert(await page.locator('.dcp-chronicle-filters .dcp-record-filter').evaluateAll(buttons=>{
   var bounds=document.querySelector('.dcp-body').getBoundingClientRect();
   return buttons.length===5&&buttons.every(button=>{var r=button.getBoundingClientRect();return r.left>=bounds.left&&r.right<=bounds.right+.5;});
  }),'All Chronicle filters fit at 640x480 with a 12px root font');
  await capture(page,{path:path.join(out,mode+'-narrow-chronicle-recent.png')});
  report.cases.push({mode,name:'recent-chronicle-entry-focus-and-narrow-filters',checks:3,status:'passed'});
  await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen,d=JSON.parse(JSON.stringify(fixture.Summary));d.Name='<img src=x onerror=alert(1)> [name]';d.Character.Rows.push({ID:'fear',Name:'Family-shy',Status:'temporary',Effect:'-3 Resolve against orcs',Detail:'Ends on day 40 or after two qualifying victories.',Progress:1,Goal:2,Since:26,Until:40});d.Character.Rows.push({ID:'expertise_orcs',Name:'Orc expertise',Status:'dormant',Effect:'+5% damage against this family, once per target',Detail:'Earned. Dormant while the company is shy of this enemy.',Progress:250,Goal:250,Since:20,Until:null});s.mTab='overview';s.show({Summary:d,OpenToken:34});});
  assert.equal(await page.locator('.dcp-company-name img').count(),0);assert((await page.locator('.dcp-company-name').textContent()).startsWith('<img'));
  assert.equal(await page.locator('[data-character-id=fear] .dcp-state-mark').count(),1);
  await page.locator('[data-character-status=dormant]').hover();await page.waitForFunction(()=>tooltipResult&&tooltipResult.some(r=>r.text.indexOf('Dormant')===0));
  assert((await page.evaluate(()=>tooltipResult)).some(r=>r.text.includes('against orcs')));
  assert((await page.evaluate(()=>tooltipResult)).some(r=>r.text==='Dormant while Family-shy.'),'Dormant expertise must explain its cause');
  assert((await page.evaluate(()=>tooltipResult)).some(r=>r.text==='Resumes day 40 or after 1 qualifying victory.'),'Dormant expertise must retain its actual recovery condition');
  await capture(page,{path:path.join(out,mode+'-conditions.png')});
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;companyCase='LivingActive';s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:35});});
  for(const filter of ['destroyed','disbanded','unknown']){await page.evaluate(()=>Screens.CompanyProfileScreen.mCompanyReport=0);await page.locator('.dcp-record-filter[data-filter='+filter+']').click();assert(await page.locator('.dcp-company-open').count()>0,'Archived fixture '+filter);}
  report.cases.push({mode,name:'literal-names-dormant-effects-temporary-markers-archived-reports',checks:8,status:'passed'});
  for(const sample of ['Pending','Earned','Absent']){
   await page.evaluate(key=>{
    var s=Screens.CompanyProfileScreen;s.mTab='overview';s.show({Summary:fixture.HonourEffects[key],OpenToken:39});
   },sample);
   if(sample==='Pending')await page.locator('.dcp-prospects').click();
   const effectID=fixture.HonourEffects.ID;
   const badge=page.locator('[data-honour-id="'+effectID+'"]');
   assert.equal(await badge.locator('.dcp-medal-centre,.dcp-medal-frame').count(),2,'External honour keeps the supplied art and tier frame');
   await badge.hover();
   const notice=sample==='Absent'?'Provider absent':(sample==='Pending'?'When earned: ':'')+fixture.HonourEffects[sample].Honours.find(h=>h.ID===effectID).PassiveBonus;
   await page.waitForFunction(value=>tooltipResult&&tooltipResult.some(row=>row.text===value),notice);
   if(sample==='Absent')assert(!(await page.evaluate(()=>tooltipResult)).some(row=>row.text.includes('company experience')),'Absent provider never advertises an active effect');
   await page.mouse.move(0,0);
  }
  report.cases.push({mode,name:'provider-honour-conditional-earned-and-absent-effect',checks:7,status:'passed'});
  await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');
  // Explicit populated visual stress fixture; this is not natural progression evidence.
  await page.evaluate(()=>{var s=Screens.CompanyProfileScreen,d=JSON.parse(JSON.stringify(fixture.Passives.All));d.Name='The Ashen Ledger';d.Character.Rows.forEach(r=>{if(r.Status==='progress'){r.Status='permanent';r.Since=60;}});d.Honours.forEach(r=>{r.Earned=true;r.Day=60;});s.mTab='overview';s.show({Summary:d,OpenToken:36});});
  assert(await page.locator('.dcp-character-row').count()>=5);
  report.controlGeometry.push({mode,view:'mature',...await require('./compact-ui.cjs').check({page,assert})});
  await capture(page,{path:path.join(out,mode+'-mature.png')});
  await page.locator('[data-character-id=quartermasters]').hover();await page.waitForFunction(()=>tooltipResult&&tooltipResult[0].text==='Careful Quartermasters');
  const matureTip=await page.evaluate(()=>tooltipResult);assert(matureTip.some(r=>r.text.includes('-5%')));
  for(const css of ['bbcode.css','screens/tooltip/modules/tooltip_module.css'])await page.addStyleTag({url:origin+'/ui/'+css});
  await page.addScriptTag({path:path.join(ref,'ui/extern/xbbcode/xbbcode.js')});
  await page.evaluate(()=>{nativeTooltip.register($('.root-screen'));nativeTooltip.buildFromData(tooltipResult,false,'verbatim');nativeTooltip.mContainer.removeClass('display-none').addClass('display-block').css({position:'absolute',left:'700px',top:'320px',opacity:1,zIndex:1000});});
  await capture(page,{path:path.join(out,mode+'-mature-tooltip.png')});
  assert(await page.locator('.tooltip-module').isVisible());
  report.cases.push({mode,name:'mature-earned-seals-native-tooltip-render',checks:3,status:'passed'});
  await context.close();
  if(config.finalCritic)report.completedModes.push(mode);
 }
 if(report.errors.length)throw Error(JSON.stringify(report.errors));
 if(JSON.stringify(harnessSourceHashes())!==JSON.stringify(report.harnessSourceHashes))
  throw Error('Browser harness changed during validation');
 report.status='passed';
 }catch(e){report.error=e.stack;throw e;}finally{if(browser)await browser.close();fs.writeFileSync(path.join(out,'report.json'),JSON.stringify(report,null,2));}
}
run().catch(e=>{console.error(e);process.exitCode=1;});
