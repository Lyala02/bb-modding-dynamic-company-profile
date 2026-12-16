'use strict';
const path=require('path');
exports.run=async function({page,assert,capture,out,mode,report,ref,origin}){
 const cases=[],shots=[];
 const original=await page.evaluate(()=>({rows:fixture.Rows,summary:fixture.Summary}));
 const shot=async name=>{await page.mouse.move(0,0);await page.waitForTimeout(80);const file=mode+'-critic-'+name+'.png';await capture(page,{path:path.join(out,file)});shots.push(file);};
 const show=async kind=>page.evaluate(kind=>{
  var s=Screens.CompanyProfileScreen,d=JSON.parse(JSON.stringify(kind==='mature'||kind==='max'?fixture.Passives.All:fixture.Summary));
  if(kind==='empty'){d.Name='A New Company';d.Honours=[];d.Recent=[];d.Character.Rows=[];d.Members=[];Object.keys(d.Counters).forEach(k=>d.Counters[k]=0);d.Renown=0;}
  if(kind==='mature'||kind==='max'){d.Name='The Ashen Ledger';d.Honours.forEach(h=>{h.Earned=true;h.Day=60;});d.Character.Rows.forEach(r=>{if(r.Status==='progress'){r.Status='permanent';r.Since=60;}});}
  if(kind==='max'){
   d.Name='The Brothers of the Last Watch Beyond the Northern Road';
   for(var i=0;i<32;i++)d.Honours.push({ID:'critic_provider_'+i,Name:'A distant promise '+i,Icon:'ui/icons/melee_skill.png',Tier:'Notable',Description:'A promise kept by the company.',Earned:true,Day:60,Value:1,Goal:1,PassiveBonus:'',Inactive:i===31});
   d.Recent=d.Recent.slice(0,4).map(r=>Object.assign({},r,{Title:'The company brought the last wounded brother home through the northern pass'}));
  }
  s.mTab='overview';s.show({Summary:d,OpenToken:701});return {honours:d.Honours.length,rows:d.Recent.length};
 },kind);
 const geometry=async()=>require('./compact-ui.cjs').check({page,assert});
 const centeredState=async()=>{
  const value=await page.evaluate(()=>{var state=document.querySelector('.dcp-view-message-copy'),viewport=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list').aciScrollBar('container')[0],a=state.getBoundingClientRect(),first=state.firstChild.getBoundingClientRect(),last=state.lastChild.getBoundingClientRect(),b=viewport.getBoundingClientRect();return {centerX:(a.left+a.right)/2,centerY:(first.top+last.bottom)/2,viewX:(b.left+b.right)/2,viewY:(b.top+b.bottom)/2,title:state.textContent};});
  assert(Math.abs(value.centerX-value.viewX)<1&&Math.abs(value.centerY-value.viewY)<1,'empty/loading/refusal message is centered in the usable native list viewport');
  return value;
 };
 await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>document.documentElement.style.fontSize='10px');
 await page.evaluate(()=>Screens.CompanyProfileScreen.hide());
 const launcher=await page.evaluate(()=>{var b=topbar.mDCPButton[0].getBoundingClientRect(),q=topbar.mQuitButton[0].getBoundingClientRect(),roster=topbar.mBrothersButton[0].getBoundingClientRect(),img=topbar.mDCPButton.find('img')[0].getBoundingClientRect();return {width:b.width,height:b.height,nativeWidth:q.width,nativeHeight:q.height,rosterWidth:roster.width,centered:Math.abs(img.left+img.width/2-b.left-b.width/2)<.75&&Math.abs(img.top+img.height/2-b.top-b.height/2)<.75};});
 assert(Math.abs(launcher.width-launcher.nativeWidth)<.75&&Math.abs(launcher.height-launcher.nativeHeight)<.75&&launcher.centered,'DCP launcher matches adjacent native options');assert(launcher.rosterWidth>launcher.width,'wide portrait is the separate vanilla roster control');
 await page.locator('.right-module-container').screenshot({path:path.join(out,mode+'-critic-world-launcher.png')});shots.push(mode+'-critic-world-launcher.png');cases.push({surface:'world-launcher',status:'passed',...launcher});
 for(const kind of ['sparse','empty','mature','max']){
  const expected=await show(kind);await geometry();
  const metrics=await page.evaluate(()=>{var s=Screens.CompanyProfileScreen,l=s.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container'),b=v[0];return {horizontal:b.scrollWidth>b.clientWidth+1,vertical:b.scrollHeight>b.clientHeight+1,visibleHonours:s.mBody.find('.dcp-honour').length,dialogHeight:s.mBody.closest('.dcp-dialog').height(),windowHeight:window.innerHeight,text:s.mBody.text()};});
  assert(!metrics.horizontal,'company sheet content never overflows horizontally');
  assert.deepEqual(await page.locator('.dcp-stats .dcp-stat-label').allTextContents(),['Brothers','Victories','Contracts','Renown'],'every overview counter has a compact visible name');
  if(kind==='empty')assert(metrics.text.includes('No honours yet')&&metrics.text.includes('No entries yet'),'empty sheet explains both sections');
  if(kind==='mature')assert(metrics.text.includes('Company traits'),'company conditions have a clear label');
  if(kind==='empty'||kind==='sparse')assert(metrics.dialogHeight<metrics.windowHeight*.85,'short company sheets fit their content instead of reserving a full-screen frame');
  if(kind==='max'){assert.equal(metrics.visibleHonours,expected.honours);assert(metrics.vertical,'large provider catalogues remain accessible through the native scroll list');}
  await shot(kind+'-sheet');
  if(kind==='max'){
   await page.evaluate(()=>{var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container');l.trigger('scroll',{top:v[0].scrollHeight});});await shot('max-sheet-bottom');
  }
  cases.push({surface:'company-sheet',kind,status:'passed',...metrics,text:undefined});
 }
 await show('sparse');await page.locator('.dcp-prospects').focus();await page.locator('.dcp-prospects').press('Enter');await geometry();
 assert(await page.locator('.dcp-unearned').count()>0);assert.equal(await page.locator('.dcp-prospects').getAttribute('aria-label'),'Hide unearned honours');await shot('qualifications');
 assert((await page.locator('.dcp-honours-section h2').innerText()).includes('Unearned shown'),'qualification mode has a visible status word');
 cases.push({surface:'qualifications-toggle',status:'passed'});
 await page.locator('.dcp-prospects').press('Space');
 const recent=page.locator('.dcp-open-chronicle').first();assert.equal(await recent.getAttribute('tabindex'),'0');await recent.focus();await recent.press('Enter');assert.equal(await page.evaluate(()=>Screens.CompanyProfileScreen.mTab),'chronicle');
 cases.push({surface:'overview-chronicle-keyboard',status:'passed'});
 // A small factual life sample, including a long authored account and named participants.
 await page.evaluate(()=>{fixture.Rows=[
  {ID:1001,Day:12,Kind:'battles',Title:'Roadside ambush',Text:'Result: victory. Company casualties: 0.',Participants:[]},
  {ID:1002,Day:14,Kind:'people',Title:'A brother returned',Text:'Hermann came back from the healer with a stiff shoulder and his old place by the fire.',Participants:[{UID:1,Name:'Hermann',DossierUID:1}]},
  {ID:1003,Day:18,Kind:'stories',Title:'A letter delivered',Text:'The widow read the letter twice. She kept the seal and sent them back to the road with bread. '+new Array(10).join('By nightfall they had left the village behind. '),Participants:[]}
 ];var s=Screens.CompanyProfileScreen;s.mTab='chronicle';s.show({Summary:fixture.Summary,OpenToken:702});});
 await shot('chronicle-life');await page.locator('.dcp-entry-head[aria-expanded]').first().press('Enter');assert(await page.locator('.dcp-entry-detail:visible').count()>0);await shot('chronicle-expanded');
 for(const kind of ['all','battles','contracts','people','stories']){await page.locator('.dcp-record-filter[data-filter='+kind+']').click();await geometry();}
 cases.push({surface:'chronicle-life-expanded-all-filters',status:'passed'});
 await page.evaluate(()=>{fixture.Rows=[];Screens.CompanyProfileScreen.render();});assert(await page.locator('.dcp-entries').innerText().then(t=>t.includes('No records yet')));await centeredState();await shot('chronicle-empty');
 await page.evaluate(()=>{delay=true;Screens.CompanyProfileScreen.render();});assert(await page.locator('.dcp-pending').innerText().then(t=>t==='Loading…'));assert(!await page.locator('.dcp-pagination').isVisible());await centeredState();await shot('chronicle-loading');
 await page.evaluate(()=>{pending.splice(0).forEach(f=>f());delay=false;window.criticCall=SQ.call;SQ.call=function(h,m,a,cb){if(m==='onQuery')return cb(null);return criticCall.apply(this,arguments);};Screens.CompanyProfileScreen.render();});
 assert(await page.locator('.dcp-entries').innerText().then(t=>t.includes('Record unavailable')&&t.includes('Close and reopen this view.')));assert(!await page.locator('.dcp-pagination').isVisible());await centeredState();await shot('chronicle-refused');
 await page.evaluate(()=>{SQ.call=criticCall;delete window.criticCall;});cases.push({surface:'chronicle-empty-loading-refused',status:'passed'});
 await page.evaluate(()=>{companyCase='LivingActive';var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:703});});
 for(const filter of ['active','destroyed','disbanded','unknown']){
  await page.evaluate(()=>Screens.CompanyProfileScreen.mCompanyReport=0);await page.locator('.dcp-record-filter[data-filter='+filter+']').click();await geometry();await shot('companies-'+filter);assert(await page.locator('.dcp-company-open').count()>0);
 }
 cases.push({surface:'companies-all-record-filters',status:'passed'});
 for(const sample of ['Active','CaptainSuccessor','CaptainEscaped','CaptainUnknown','CaptainDestroyed']){
  await page.evaluate(sample=>{companyCase=sample;var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:704});if(sample==='CaptainUnknown'||sample==='CaptainDestroyed'){s.mCompanyReport=0;s.mCompanyFilter=sample==='CaptainUnknown'?'unknown':'destroyed';s.render();}},sample);
  const row=page.locator('.dcp-company-open'+(sample==='Active'?'[data-company-uid="1"]':'' )).first();
  assert(await row.count()>0,'profile fixture is rendered for '+sample);
  await row.click();await require('./compact-ui.cjs').check({page,assert,popup:true});
  const text=await page.locator('.dcp-company-popup').innerText();
  if(await page.locator('.dcp-captain').count())assert(await page.locator('.dcp-captain-status').innerText().then(t=>['Present','Dead','Escaped','Missing','Departed'].includes(t)),'current captain fate is visible without inspecting the glyph');
  if(sample==='CaptainSuccessor')assert(text.includes('took command')&&text.includes('returned to the field'),'captain recovery establishes a return to the field');
  if(sample==='CaptainDestroyed'){assert(text.includes('Company destroyed')&&!text.includes('Martin Beck · Destroyed'),'company destruction cannot be attributed to a surviving captain');assert(text.includes('Report day 32'),'report date is clearly separate from the fate date');assert.equal(await page.locator('.dcp-company-known-entry').count(),0,'the visible captain account already contains the same company fate');await page.locator('.dcp-history-line').last().hover();await page.waitForTimeout(180);assert(await page.evaluate(()=>tooltipResult.some(r=>r.text.includes('fighting men were killed'))),'full final report remains on the same fate hover');}
  await shot('profile-'+sample.toLowerCase());await page.locator('.dcp-company-popup-close').click();
  assert.equal(await page.locator('.dcp-company-popup').count(),0);
  cases.push({surface:'company-profile',sample,status:'passed'});
 }
 for(const status of ['dead','departed',null]){
  await page.evaluate(status=>{companyCase='CaptainSuccessor';window.criticCall=SQ.call;SQ.call=function(h,m,a,cb){if(m==='onCompanies')return criticCall.call(this,h,m,a,function(reply){var copy=JSON.parse(JSON.stringify(reply));copy.Companies.Rows.forEach(r=>{if(status===null)r.Captain=null;else if(r.Captain)r.Captain.Status=status;});cb(copy);});return criticCall.apply(this,arguments);};var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:706});},status);
  await page.locator('.dcp-company-open').first().click();await require('./compact-ui.cjs').check({page,assert,popup:true});await shot('profile-'+(status||'no-captain'));
  if(status===null)assert.equal(await page.locator('.dcp-captain').count(),0,'unrecorded captain is not invented');
  else assert.equal(await page.locator('.dcp-captain-status').innerText(),status==='dead'?'Dead':'Departed','recorded captain state has the expected player-facing word');
  await page.locator('.dcp-company-popup-close').click();await page.evaluate(()=>{SQ.call=criticCall;delete window.criticCall;});
  cases.push({surface:'company-profile',sample:status||'no-captain',fixture:'explicit detached presentation variant',status:'passed'});
 }
 await page.evaluate(()=>{companyCase='Empty';var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:705});});await shot('companies-empty');
 await page.evaluate(()=>{window.criticCall=SQ.call;SQ.call=function(h,m,a,cb){if(m==='onCompanies')return cb(null);return criticCall.apply(this,arguments);};Screens.CompanyProfileScreen.render();});
 assert(await page.locator('.dcp-company-list').innerText().then(t=>t.includes('Report unavailable')&&t.includes('Close and reopen this view.')));assert(!await page.locator('.dcp-pagination').isVisible());await centeredState();await shot('companies-refused');await page.evaluate(()=>{SQ.call=criticCall;delete window.criticCall;});
 cases.push({surface:'companies-empty-refused',status:'passed'});
 // Inspect every current honour/condition/fact tooltip response; render representative native boxes.
 await show('mature');await page.evaluate(()=>{var s=Screens.CompanyProfileScreen,d=s.mData;d.Character.Rows.push({ID:'fear',Name:'Family-shy',Status:'temporary',Effect:'-3 Resolve against orcs',Detail:'Ends on day 40 or after two qualifying victories.',Progress:1,Goal:2,Since:26,Until:40});d.Character.Rows.push({ID:'expertise_orcs',Name:'Orc expertise',Status:'dormant',Effect:'+5% damage against this family, once per target',Detail:'Earned. Dormant while the company is shy of this enemy.',Progress:250,Goal:250,Since:20,Until:null});s.render();});
 const tooltips=[];
 for(const element of await page.locator('.dcp-body .dcp-tooltip').all()){
  await element.hover();await page.waitForTimeout(170);const rows=await page.evaluate(()=>tooltipResult);assert(rows&&rows.length>0,'every current seal/condition/stat has a native tooltip');tooltips.push(rows[0].text);
 }
 for(const css of ['bbcode.css','screens/tooltip/modules/tooltip_module.css'])await page.addStyleTag({url:origin+'/ui/'+css});
 await page.addScriptTag({path:path.join(ref,'ui/extern/xbbcode/xbbcode.js')});
 await page.evaluate(()=>{window.criticTooltip=new TooltipModule();criticTooltip.mSQHandle='critic-tooltip';criticTooltip.register($('.root-screen'));});
 for(const [selector,name] of [['.dcp-honour','honour'],['[data-character-id="fear"]','temporary-condition'],['[data-character-status="dormant"]','dormant-condition']]){
  await page.locator(selector).first().hover();await page.waitForTimeout(180);
  if(name==='temporary-condition')assert((await page.evaluate(()=>tooltipResult)).some(r=>r.text.includes('1 of 2 qualifying victories')),'temporary progress names its unit instead of a bare fraction');
  await page.evaluate(()=>{criticTooltip.buildFromData(tooltipResult,false,'verbatim');criticTooltip.mContainer.removeClass('display-none').addClass('display-block').css({position:'absolute',left:'620px',top:'260px',opacity:1,zIndex:1000});});
  await capture(page,{path:path.join(out,mode+'-critic-tooltip-'+name+'.png')});shots.push(mode+'-critic-tooltip-'+name+'.png');
 }
 // Same report width with one row and twenty-five rows: a scrollbar must not
 // move the renown column between filters. This supplies detached public rows.
 await page.evaluate(()=>{companyCase='CaptainSuccessor';window.criticCall=SQ.call;window.criticRows=1;SQ.call=function(h,m,a,cb){if(m==='onCompanies')return criticCall.call(this,h,m,a,function(reply){var copy=JSON.parse(JSON.stringify(reply)),row=copy.Companies.Rows[0];copy.Companies.Rows=[];for(var i=0;i<criticRows;i++){var next=JSON.parse(JSON.stringify(row));next.UID=100+i;next.Name='Report company '+i;copy.Companies.Rows.push(next);}copy.Companies.Total=criticRows;cb(copy);});return criticCall.apply(this,arguments);};var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:707});});
 const scoreRight=async()=>page.locator('.dcp-rival-score').first().evaluate(e=>e.getBoundingClientRect().right);
 const noBar=await scoreRight();
 await page.evaluate(()=>{criticRows=25;Screens.CompanyProfileScreen.render();});
 const withBar=await scoreRight();assert(Math.abs(noBar-withBar)<1,'the same renown column stays fixed when a native scrollbar appears');await shot('renown-gutter');
 await page.evaluate(()=>{SQ.call=criticCall;delete window.criticCall;delete window.criticRows;});
 cases.push({surface:'named-stats-captain-states-message-centering-and-fixed-report-gutter',status:'passed',noBar,withBar});
 await page.evaluate(original=>{fixture.Rows=original.rows;fixture.Summary=original.summary;Screens.CompanyProfileScreen.hide();$('.tooltip-module').remove();companyCase='Active';companyReport=null;delay=false;pending=[];tooltipResult=null;},original);
 report.cases.push({mode,name:'complete-ui-critic-inventory',checks:cases.length+tooltips.length,status:'passed'});
 report.finalCritic=report.finalCritic||[];report.finalCritic.push({mode,cases,tooltips,shots,limits:['Explicit view fixtures, not natural progression.','Settings reviewed from source; MSU native settings panel not rendered.','Native tooltip content rendered in a deliberately positioned browser box; no game pixel acceptance.']});
};
