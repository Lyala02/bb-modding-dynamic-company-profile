'use strict';
exports.run=async function({page,assert,capture,out,mode,report}) {
 const path=require('path');let checks=0;
 const expect=(value,message)=>{checks++;assert(value,message);};
 const original=await page.evaluate(()=>({rows:fixture.Rows,summary:fixture.Summary}));
 await page.setViewportSize({width:1280,height:720});
 await page.evaluate(()=>{
  document.documentElement.style.fontSize='12px';
  fixture.Rows=[{ID:999,Day:20,Kind:'stories',Title:'Long company account',Text:new Array(10).join('They carried their wounded home by the northern road. ').slice(0,580),Participants:Array.from({length:24},(_,i)=>({UID:i+1,Name:'Brother '+i+' of the Long Road Through the Northern Forest',DossierUID:null}))}];
  var s=Screens.CompanyProfileScreen;s.mTab='chronicle';s.show({Summary:fixture.Summary,OpenToken:998});
 });
 const head=page.locator('.dcp-entry-head[aria-expanded]').first();await head.focus();await head.press('Enter');
 async function metrics(){return page.evaluate(()=>{
  var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container')[0],r=document.querySelector('.dcp-entry-detail').getBoundingClientRect(),b=v.getBoundingClientRect();
  return {top:v.scrollTop,height:v.scrollHeight,viewport:v.clientHeight,detailBottom:r.bottom,viewportBottom:b.bottom,focused:document.activeElement.className,expanded:$('.dcp-entry-head').attr('aria-expanded'),track:l.aciScrollBar('vertical').is(':visible')};
 });}
 const before=await metrics();expect(before.height>before.viewport+1&&before.track,'legal dense Chronicle overflows the existing native list');
 await head.hover();await page.waitForTimeout(180);
 const help=await page.evaluate(()=>tooltipResult);
 expect(help&&help.some(r=>r.text.includes('Enter or Space'))&&help.some(r=>r.text.includes('Page Up/Down')),'native help explains expansion and reading keys');
 expect(help.map(r=>r.text).join(' ').length<220&&!help.some(r=>r.text.includes('They carried')||r.text.includes('Brother 0')),'dense account and participants are not duplicated into an oversized tooltip');
 expect(await page.locator('.dcp-story-text').textContent()===await page.evaluate(()=>fixture.Rows[0].Text)&&await page.locator('.dcp-participants').textContent()===await page.evaluate(()=>fixture.Rows[0].Participants.map(p=>p.Name).join(', ')),'expanded reading keeps every account character and all 24 participant names');
 expect(await page.evaluate(()=>fixture.Rows[0].Text.length===486&&fixture.Rows[0].Participants.length===24&&fixture.Rows[0].Participants.every(p=>p.Name.length<=55)),'dense fixture remains within current story/participant bounds');
 await head.press('PageDown');const pageDown=await metrics();expect(pageDown.top>before.top,'real PageDown moves the native viewport');
 await head.press('Home');const home=await metrics();expect(home.top===0,'real Home returns to the beginning');
 await head.press('End');const end=await metrics();expect(end.top===end.height-end.viewport&&end.detailBottom<=end.viewportBottom+1,'real End reveals the last participant');
 await head.press('PageUp');const pageUp=await metrics();expect(pageUp.top<end.top,'real PageUp moves toward the beginning');
 expect(pageUp.focused===before.focused&&pageUp.expanded==='true','reading retains the focused expanded account');
 const shot=mode+'-reading-keys-expanded.png';await head.press('End');await page.mouse.move(0,0);await capture(page,{path:path.join(out,shot)});
 const boundaries=await page.evaluate(()=>{
  var s=Screens.CompanyProfileScreen,l=s.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container'),head=$('.dcp-entry-head').first(),results=[];
  function probe(name,options,target){l.trigger('scroll',{top:30});var event=$.Event('keydown',Object.assign({which:35},options||{}));(target||head).trigger(event);results.push({name:name,prevented:event.isDefaultPrevented(),top:v.scrollTop()});}
  ['ctrlKey','altKey','metaKey','shiftKey'].forEach(function(mod){var options={};options[mod]=true;probe(mod,options);});
  probe('unrelated-key',{which:65});
  head.on('keydown.reading-precedence',function(event){if(event.which===35)event.preventDefault();});probe('descendant-consumes-key');head.off('.reading-precedence');
  var close=$('.dcp-close');close.focus();probe('focus-outside-list',{},close);
  // A bubbling event whose target does not own actual focus cannot claim it.
  probe('unfocused-list-event');
  return results;
 });
 for(const row of boundaries){expect(row.top===30,row.name+' leaves the viewport unchanged');expect(row.prevented===(row.name==='descendant-consumes-key'),row.name+' preserves event ownership');}
 await head.focus();await head.press('Space');expect(await head.getAttribute('aria-expanded')==='false','Space still collapses the account');
 await head.press('Enter');expect(await head.getAttribute('aria-expanded')==='true','Enter still expands the account');
 await head.press('Tab');expect(await head.evaluate(e=>e!==document.activeElement),'Tab still moves focus');
 await head.focus();await head.press('Escape');expect(await page.evaluate(()=>Screens.CompanyProfileScreen.mVisible),'DOM Escape retains native MenuStack ownership');
 await page.evaluate(()=>{var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list');l.trigger('scroll',{top:0});l.trigger('mousewheel',[-1]);});
 expect((await metrics()).top>0,'native wheel remains available');
 await page.evaluate(()=>{fixture.Rows=[{ID:1,Day:1,Kind:'stories',Title:'Brief account',Text:'A short account.',Participants:[]}];var s=Screens.CompanyProfileScreen;s.render();$('.dcp-entry-head').focus();});
 expect(await page.evaluate(()=>{var l=Screens.CompanyProfileScreen.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container')[0],e=$.Event('keydown',{which:35});$('.dcp-entry-head').trigger(e);return v.scrollHeight<=v.clientHeight+1&&!e.isDefaultPrevented();}),'fitting content does not consume reading keys');
 await page.evaluate(original=>{fixture.Rows=original.rows;fixture.Summary=original.summary;Screens.CompanyProfileScreen.hide();document.documentElement.style.fontSize='10px';},original);
 report.cases.push({mode,name:'focus-owned-native-reading-keys',status:'passed',checks,metrics:{before,pageDown,home,end,pageUp},boundaries,screenshot:shot,nativeGameplayAccepted:false});
};
