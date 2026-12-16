'use strict';
const fs=require('fs'),path=require('path');
exports.run=async function({page,assert,out,report,config}){
 const before=fs.readFileSync(config.beforeCSS,'utf8').replace(/coui:\/\//g,'http://dcp.test/')+'\n.dcp-native-frame{display:none!important}',cases=[];
 async function pixel(buffer,x,y){return page.evaluate(async({raw,x,y})=>{var i=new Image();i.src='data:image/png;base64,'+raw;await i.decode();var c=document.createElement('canvas');c.width=i.width;c.height=i.height;var g=c.getContext('2d');g.drawImage(i,0,0);return Array.from(g.getImageData(x,y,1,1).data);},{raw:buffer.toString('base64'),x,y});}
 for(const [width,height,font] of [[1600,900,10],[1066,600,6.66667],[3840,2160,24],[3840,2160,20]]){
  await page.setViewportSize({width,height});await page.evaluate(font=>document.documentElement.style.fontSize=font+'px',font);
  for(const variant of ['before','after']){
   if(variant==='before')await page.evaluate(()=>{window.criticFinalSheet=Array.from(document.styleSheets).find(s=>s.href&&s.href.includes('/mod/ui/mods/dynamic_company_profile/company.css'));criticFinalSheet.disabled=true;});
   const old=variant==='before'?await page.addStyleTag({content:before}):null;
   await page.evaluate(()=>{companyCase='CaptainSuccessor';var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:810});});
   await page.locator('.dcp-company-open').first().click();await page.mouse.move(0,0);await page.waitForTimeout(70);
   const metrics=await page.evaluate(()=>{var d=document.querySelector('.dcp-company-popup'),b=d.getBoundingClientRect(),body=d.querySelector('.dcp-body').getBoundingClientRect(),head=d.querySelector('.dcp-heading').getBoundingClientRect(),style=getComputedStyle(d),pieces=Array.from(d.querySelectorAll('.dcp-native-frame-piece'));return {dialog:{width:b.width,height:b.height,top:b.top,bottom:b.bottom},body:{top:body.top,bottom:body.bottom},heading:{top:head.top,bottom:head.bottom},scrim:getComputedStyle(document.querySelector('.dcp-overlay')).backgroundColor,child:getComputedStyle(document.querySelector('.dcp-company-popup-layer')).backgroundColor,background:style.backgroundImage,borderSource:style.borderImageSource,framePieces:pieces.length,piecesFit:pieces.every(e=>{var r=e.getBoundingClientRect();return r.left>=b.left-.75&&r.right<=b.right+.75&&r.top>=b.top-.75&&r.bottom<=b.bottom+.75;}),imagesReady:pieces.every(e=>{var i=e.querySelector('img');return i.complete&&i.naturalWidth===1024&&i.naturalHeight===768;}),text:d.innerText};});
   const file='profile-'+width+'-'+font+'-'+variant+'.png',raw=await page.screenshot({path:path.join(out,file)}),outside=await pixel(raw,8,Math.floor(height/2));
   if(variant==='after'){
    assert(metrics.scrim.endsWith('0.3)'));assert.equal(metrics.child,'rgba(0, 0, 0, 0)');assert.equal(metrics.borderSource,'none','no unsupported border-image remains');assert(metrics.background.includes('dialog_background_01.png'),'ordinary native background remains as fallback');assert.equal(metrics.framePieces,9);assert(metrics.piecesFit&&metrics.imagesReady,'nine basic image clips paint inside their native frame');assert(metrics.body.top>=metrics.dialog.top+12.8*font-.5);assert(metrics.heading.bottom<metrics.body.top);assert(metrics.dialog.top>=0&&metrics.dialog.bottom<=height+.5);assert(outside[0]>=20,'single moderate scrim retains the world surface');
    await require('./compact-ui.cjs').check({page,assert,popup:true});
   }else{assert(outside[0]<=7,'baseline reproduces compounded blackout');assert.equal(metrics.borderSource,'none','baseline uses only the previous popup texture');}
   cases.push({width,height,font,variant,file,outsidePixel:outside,...metrics});
   await page.locator('.dcp-company-popup-close').click();
   await page.evaluate(()=>{var s=Screens.CompanyProfileScreen;s.mTab='overview';s.show({Summary:fixture.Summary,OpenToken:811});});await page.mouse.move(0,0);await page.screenshot({path:path.join(out,'sheet-'+width+'-'+font+'-'+variant+'.png')});
   if(variant==='after')await require('./compact-ui.cjs').check({page,assert});
   if(old){await old.evaluate(e=>e.remove());await page.evaluate(()=>{criticFinalSheet.disabled=false;Screens.CompanyProfileScreen.hide();});}
  }
  await page.evaluate(()=>{var d=JSON.parse(JSON.stringify(fixture.Passives.All));d.Name='The Brothers of the Last Watch Beyond the Northern Road';d.Honours.forEach(h=>{h.Earned=true;h.Day=60;});for(var i=0;i<32;i++)d.Honours.push({ID:'surface_'+i,Name:'A kept promise',Icon:'ui/icons/melee_skill.png',Tier:'Notable',Description:'Remembered.',Earned:true,Day:60,Value:1,Goal:1,PassiveBonus:''});var s=Screens.CompanyProfileScreen;s.mTab='overview';s.show({Summary:d,OpenToken:812});var l=s.mBody.find('.dcp-native-list'),v=l.aciScrollBar('container');l.trigger('scroll',{top:v[0].scrollHeight});});
  await require('./compact-ui.cjs').check({page,assert});
  const fits=await page.evaluate(()=>{var b=Screens.CompanyProfileScreen.mBody[0].getBoundingClientRect(),last=$('.dcp-honour').last()[0].getBoundingClientRect();return last.bottom<=b.bottom+.75&&last.top>=b.top-.75;});assert(fits,'last provider honour remains accessible above the native footer');
  await page.mouse.move(0,0);await page.screenshot({path:path.join(out,'provider-bottom-'+width+'-'+font+'.png')});
  await page.evaluate(()=>{companyCase='CaptainSuccessor';fixture.Captains090.Successor.Companies.Rows[0].Name='The Brothers of the Last Watch Beyond the Northern Road';var s=Screens.CompanyProfileScreen;s.mTab='companies';s.show({Summary:fixture.Summary,OpenToken:813});});
  await page.locator('.dcp-company-open').first().click();await require('./compact-ui.cjs').check({page,assert,popup:true});await page.mouse.move(0,0);await page.screenshot({path:path.join(out,'long-profile-'+width+'-'+font+'.png')});await page.locator('.dcp-company-popup-close').click();
 }
 report.surface4k={status:'passed',nativeAcceptance:false,scope:'Same current renderer with priorCSS versus finalCSS; browser pixels, not game captures.',cases};
 report.cases.push({mode:'standalone',name:'single-scrim-native-frame-4k-and-small-viewports',checks:cases.length,status:'passed'});
};
