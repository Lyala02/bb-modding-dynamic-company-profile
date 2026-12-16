'use strict';
const path=require('path');
exports.run=async function({page,assert,capture,out,mode,report}){
 const original=await page.evaluate(()=>JSON.parse(JSON.stringify(fixture.Rows)));
 await page.setViewportSize({width:1280,height:720});await page.evaluate(()=>{
  document.documentElement.style.fontSize='10px';
  fixture.Rows=[
   {ID:1,Day:1,Kind:'stories',Title:'An old debt',Text:'An old debt',Participants:[]},
   {ID:2,Day:2,Kind:'stories',Title:'The long road',Text:new Array(45).join('The company took the northern road and returned with the caravan. '),Participants:[]},
   {ID:3,Day:3,Kind:'contracts',Title:'Caravan escort',Text:'Contract completed. Crowns received: 300.',Participants:[]}
  ];
  var s=Screens.CompanyProfileScreen;s.mKind='all';s.mPage=0;s.mTab='chronicle';s.show({Summary:fixture.Summary,OpenToken:71});
 });
 const available=await page.locator('.dcp-chronicle-scroll').evaluate(e=>{const old=e.getAttribute('style');e.style.height='';e.style.flex='';const h=e.getBoundingClientRect().height;e.setAttribute('style',old||'');return h;});
 await page.locator('.dcp-entry-head').nth(1).press('Enter');
 const height=await page.locator('.dcp-chronicle-scroll').evaluate(e=>e.getBoundingClientRect().height);
 await capture(page,{path:path.join(out,mode+'-long-second-entry.png')});
 const viewportOK=height>=available-2;
 await page.locator('.dcp-entry-head').nth(1).press('Space');
 assert.equal(await page.locator('.dcp-entry-head').nth(2).locator('.dcp-entry-toggle').count(),0,'An account identical to its title has no duplicate expansion control');
 assert.equal(await page.locator('.dcp-entry-head').nth(2).getAttribute('aria-expanded'),null);
 assert(viewportOK,'Expanding a long second entry keeps the full reading viewport: '+JSON.stringify({height,available}));
 await page.evaluate(rows=>{fixture.Rows=rows;Screens.CompanyProfileScreen.hide();},original);
 report.cases.push({mode,name:'long-second-account-and-identical-title',checks:3,status:'passed'});
};
