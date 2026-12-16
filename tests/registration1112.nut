// Execute the production preload: Hooks and MSU must receive its declaration.
local root=vargv[0],checks=0;
function check(value,message){if(!value)throw "FAIL "+message;checks++;}
::logInfo<-function(text){};
local registered=null,constructed=null,queued=[];
::Hooks<-{QueueBucket={VeryLate=1},register=function(id,version,name){registered={ID=id,Version=version};return {
    require=function(...){},queue=function(order,call,bucket=null){queued.push(call);}};},registerJS=function(path){},registerCSS=function(path){}};
::MSU<-{Class={Mod=function(id,version,name){constructed={ID=id,Version=version};return {};}}};
::include<-function(path){};
dofile(root+"/mod/scripts/!mods_preload/mod_dynamic_company_profile.nut");
local declared=::DynamicCompanyProfile;
check(registered.ID==declared.ID && registered.Version==declared.Version,"Hooks registration uses declared ID and Version");
queued[0]();
check(constructed.ID==declared.ID && constructed.Version==declared.Version,"MSU registration matches declaration and Hooks");
print("PASS declared Hooks/MSU registration checks="+checks+" version="+declared.Version+"\n");
