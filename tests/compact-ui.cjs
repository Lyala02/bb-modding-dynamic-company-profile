'use strict';
exports.check=async function({page,assert,popup=false}){
 const result=await page.evaluate(popup=>{
  var root=document.querySelector(popup?'.dcp-company-popup':'.dcp-dialog'),unit=parseFloat(getComputedStyle(document.documentElement).fontSize),out={buttons:[],badges:[],overlaps:[]};
  var buttons=Array.from(root.querySelectorAll('.dcp-button')).filter(b=>b.getClientRects().length);
  var topbar=document.querySelector('.dcp-topbar-button');if(!popup&&topbar&&topbar.getClientRects().length)buttons.push(topbar);
  buttons.forEach(b=>{
   var oldClass=b.className,disabled=b.getAttribute('disabled'),image=b.querySelector('img');
   for(var state of ['idle','selected','disabled']){
    b.classList.toggle('is-selected',state==='selected');if(state==='disabled')b.setAttribute('disabled','disabled');else b.removeAttribute('disabled');
    var box=b.getBoundingClientRect(),icon=image&&image.getBoundingClientRect(),label=b.querySelector('.label'),text=label&&getComputedStyle(label).display!=='none'?label.getBoundingClientRect():null;
    out.buttons.push({label:b.getAttribute('aria-label')||b.textContent,state,width:box.width,height:box.height,icon:icon?{dx:(icon.left+icon.right-box.left-box.right)/2,dy:(icon.top+icon.bottom-box.top-box.bottom)/2,
     fits:icon.left>=box.left-.5&&icon.right<=box.right+.5&&icon.top>=box.top-.5&&icon.bottom<=box.bottom+.5,ratio:Math.max(icon.width/box.width,icon.height/box.height)}:null,
     text:text?{dx:(text.left+text.right-box.left-box.right)/2,dy:(text.top+text.bottom-box.top-box.bottom)/2}:null});
    if(b.classList.contains('dcp-record-filter')){
     var range=document.createRange();range.selectNodeContents(label);
     var ink=range.getBoundingClientRect(),width=Math.min(box.width,box.height*98/43),height=width*43/98;
     var x=(box.left+box.right-width)/2,y=(box.top+box.bottom-height)/2,result=out.buttons[out.buttons.length-1];
     result.text.dy+=unit*.2;
     result.filterFits=ink.left>=x+width*.08-.5&&ink.right<=x+width*.92+.5&&ink.top>=y+height*.12-.5&&ink.bottom<=y+height*.77+.5;
     var style=getComputedStyle(b);
     result.filterPlate=style.backgroundSize==='contain'&&
       (state==='disabled'?style.backgroundImage.includes('button_02_inactive.png.png'):style.backgroundImage.includes('button_02_'));
    }
   }
   b.className=oldClass;if(disabled===null)b.removeAttribute('disabled');else b.setAttribute('disabled',disabled);
  });
  var visible=Array.from(root.querySelectorAll('.dcp-button')).filter(b=>b.getClientRects().length);
  visible.forEach((b,i)=>visible.slice(i+1).forEach(other=>{var a=b.getBoundingClientRect(),c=other.getBoundingClientRect();if(Math.min(a.right,c.right)-Math.max(a.left,c.left)>1&&Math.min(a.bottom,c.bottom)-Math.max(a.top,c.top)>1)out.overlaps.push([b.getAttribute('aria-label'),other.getAttribute('aria-label')]);}));
  root.querySelectorAll('.dcp-honour,.dcp-character-row').forEach(e=>{var b=e.getBoundingClientRect();out.badges.push({width:b.width/unit,height:b.height/unit,fit:Array.from(e.querySelectorAll('img')).every(img=>{var r=img.getBoundingClientRect();return r.left>=b.left-.5&&r.right<=b.right+.5&&r.top>=b.top-.5&&r.bottom<=b.bottom+.5;})});});
  var tabs=root.querySelector('.dcp-tabs'),body=root.querySelector('.dcp-body'),heading=root.querySelector('.dcp-heading');
  out.headerFits=!tabs||(heading.getBoundingClientRect().bottom<=tabs.getBoundingClientRect().top+.5&&tabs.getBoundingClientRect().bottom<=body.getBoundingClientRect().top+.5);
  var left=root.querySelector('.dcp-company-seals h2'),right=root.querySelector('.dcp-recent-record h2');
  out.sectionAlignment=!left||!right||Math.abs(left.getBoundingClientRect().top-right.getBoundingClientRect().top)<=.75;
  return out;
 },popup);
 assert(result.headerFits,'heading, navigation and body remain separate');assert.deepEqual(result.overlaps,[],'controls never overlap each other');
 assert(result.sectionAlignment,'company sections share one heading baseline');
 for(const b of result.buttons){
  if(b.filterFits!==undefined){assert(b.filterFits,'record filter text stays inside the opaque text plate in '+b.state+' '+b.label);assert(b.filterPlate,'record filters use the native text plate in '+b.state+' '+b.label);}
  if(b.icon){assert(Math.abs(b.icon.dx)<=.75&&Math.abs(b.icon.dy)<=.75,'icon stays centered in '+b.state+' '+JSON.stringify(b));assert(b.icon.fits,'icon stays inside its button');assert(b.icon.ratio<=.75,'icon leaves room for the native button frame: '+JSON.stringify(b));}
  if(b.text){assert(Math.abs(b.text.dx)<=.75&&Math.abs(b.text.dy)<=.75,'text label stays centered in '+b.state+' '+JSON.stringify(b));}
 }
 for(const badge of result.badges){assert(badge.width<=4.5+.01&&badge.height<=4.5+.01,'company seals stay within vanilla 4.5rem perk-art size');assert(badge.fit,'seal artwork and condition markers stay within their cell');}
 return {buttons:result.buttons.length,badges:result.badges.length,states:['idle','selected','disabled'],status:'passed'};
};
