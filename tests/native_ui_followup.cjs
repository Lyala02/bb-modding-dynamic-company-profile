'use strict';
exports.run=async function({page,assert,mode,report,capture,out}) {
 const path=require('path');
 const original=await page.evaluate(()=>JSON.stringify(fixture));
 const cases=[];
 for(const [name,variant,merged] of [['success','match',true],['setback','setback',true],['different-day','day',false],['different-work','work',false],['different-result','result',false],['different-provenance','provenance',false],['unshown-history','seventh',false],['future-news','future',false]]) {
  await page.evaluate(variant=>{
   companyCase='CaptainSuccessor';window.followupCall=SQ.call;
   SQ.call=function(h,m,a,cb){
    if(m!=='onCompanies')return followupCall.apply(this,arguments);
    return followupCall.call(this,h,m,a,function(answer){
     var reply=JSON.parse(JSON.stringify(answer)),row=reply.Companies.Rows.filter(r=>r.Captain)[0];
     reply.Companies.Day=46;row.News={Kind:variant==='setback'?2:1,Index:0,Work:'beast',Day:42};
     var profile=reply.Charters.filter(p=>p.UID===row.UID)[0];
     profile.News='The company returned from the hunt with fewer men than it took out.';profile.NewsDay=42;
     var entry={Day:variant==='day'?41:42,Kind:'work',Result:variant==='setback'?'setback':variant==='result'?'setback':'success',Provenance:variant==='provenance'?'observed':'reported',Name:row.Captain.Name,PreviousName:null,Work:variant==='work'?'watch':'beast',Text:'A retained history account.'};
     profile.HistoryLines=[entry];
     if(variant==='seventh')profile.HistoryLines=Array.from({length:6},(_,i)=>Object.assign({},entry,{Day:i+10})).concat([entry]);
     if(variant==='future'){row.News.Day=47;profile.NewsDay=47;entry.Day=47;}
     window.followupUID=row.UID;cb(reply);
    });
   };
   var s=Screens.CompanyProfileScreen;s.mTab='companies';s.mCompanyFilter='active';s.mCompanyReport=0;s.show({Summary:fixture.Summary,OpenToken:812});
  },variant);
  const uid=await page.evaluate(()=>followupUID);
  if(variant==='future'){
   assert.equal(await page.locator('.dcp-company-open').count(),0,'future news refuses the entire contradictory report');
   assert((await page.locator('.dcp-company-list').innerText()).includes('Report unavailable'));
   await page.evaluate(()=>{SQ.call=followupCall;delete window.followupCall;});
   cases.push({name,merged:false,fixture:'contradictory detached report',status:'passed'});continue;
  }
  await page.locator('.dcp-company-open[data-company-uid="'+uid+'"]').click();
  assert.equal(await page.locator('.dcp-company-known-entry').count(),variant==='future'?0:merged?0:1,name+' retains one news account in the correct visible row');
  const owner=merged?page.locator('.dcp-history-line').last():page.locator('.dcp-company-known-entry');
  if(variant==='match'){await page.mouse.move(0,0);await capture(page,{path:path.join(out,mode+'-profile-matching-news.png')});}
  if(variant!=='future'){
   await owner.hover();await page.waitForTimeout(180);
   assert(await page.evaluate(()=>tooltipResult.some(r=>r.text.includes('returned from the hunt'))),name+' retains full news prose');
   if(merged)assert(await page.evaluate(()=>tooltipResult.some(r=>r.text.includes('retained history account'))),name+' retains the distinct history detail too');
  }
  await page.locator('.dcp-company-popup-close').click();
  await page.evaluate(()=>{SQ.call=followupCall;delete window.followupCall;});
  cases.push({name,merged,fixture:'detached public presentation variant',status:'passed'});
 }
 assert.equal(await page.evaluate(()=>JSON.stringify(fixture)),original,'rendering does not rewrite retained fixture history');
 await page.evaluate(()=>Screens.CompanyProfileScreen.hide());
 report.cases.push({mode,name:'native-profile-news-followup',status:'passed',variants:cases,nativeGameplayAccepted:false});
};
