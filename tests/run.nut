// Offline execution of production core, wrappers and the installed MSU serializer.
local root=vargv[0],msu=vargv[1],checks=0;
::Math <- {max=function(a,b){return a>b?a:b;},min=function(a,b){return a<b?a:b;}};
::Const <- {Serialization={Version=100}};
::logInfo <- function(s){};::logWarning <- function(s){};::logError <- function(s){throw s;};
::MSU <- {Class={},System={},SystemID={Serialization=1},Exception={},Mod={Debug={isEnabled=function(k){return false;}},Serialization={isSavedVersionAtLeast=function(v,m){return true;}}},isBBObject=function(v){return false;}};
foreach(name in ["InvalidValue","InvalidType"])::MSU.Exception[name]<-function(v=null){return "MSU invalid "+v;};
::MSU.requireOneFromTypes<-function(types,v){if(types.find(typeof v)==null)throw "MSU invalid type";};
foreach(p in [["Array","array"],["Table","table"],["Int","integer"],["String","string"],["Bool","bool"]]) {
    local type=p[1];::MSU["require"+p[0]]<-function(v){if(typeof v!=type)throw "MSU expected "+type;};
}
::MSU.requireInstanceOf<-function(c,v){if(!(v instanceof c))throw "MSU instance mismatch";};
::MSU.Class.System<-class {constructor(id){}};
dofile(msu+"/classes/enum.nut");dofile(msu+"/utils/serialization.nut");
foreach(f in ["metadata_emulator","serialization_types/abstract_data","serialization_types/primitive_data","serialization_types/array_data","serialization_types/table_data","serialization_types/serialization_data","serde_emulator","serialization_emulator","deserialization_emulator","flag_serde_emulator","flag_serialization_emulator","flag_deserialization_emulator","serialization_system"])dofile(msu+"/systems/serialization/"+f+".nut");
::MSU.System.Serialization<-::MSU.Class.SerializationSystem();local meta=::MSU.Class.MetaDataEmulator();
::MSU.System.Serialization.SerializationMetaData=meta;::MSU.System.Serialization.DeserializationMetaData=meta;
function flags() {return {m={},has=function(k){return k in this.m;},get=function(k){return k in this.m ? this.m[k] : false;},getAsInt=function(k){return k in this.m ? this.m[k].tointeger() : 0;},set=function(k,v){this.m[k]<-v;},remove=function(k){if(k in this.m)delete this.m[k];},increment=function(k,n=1){this.set(k,this.getAsInt(k)+n);}};}
::TestHooks <- {};
local methods=["saveCampaign","manageAIMercenaries","onCombatLost","onCombatWon","tickCombat","onCombatFinished","onCombatStarted","onInit","setWorldTroop","startNewCampaign","onFinish","update","addMoney","addBusinessReputation","processInput","setState","setScreen","cancel","setActiveContract","finishActiveContract","onHired","kill","onDeath","getObituaryInfo","addFallen","onDismissCharacter","initMap","gatherBrothers","onSerialize","onDeserialize","onInitUI","onDestroyUI","hasOrders","addXP","getBuyPriceMult","getSellPriceMult","getDailyCost","getDailyFood","getBravery","onDamageReceived","retreat","onExecute"];
::DynamicCompanyProfile <- {Version="0.10.1",Ready=false,Loading=false,Data=null,Epoch=0,Started=false,Providers={},Definitions={},Mod={getID=function(){return "mod_dynamic_company_profile";}},MH={hook=function(path,fn){
    local q={};foreach(k in methods)q[k]<-null;fn(q);
    if(!(path in ::TestHooks))::TestHooks[path]<-{};
    foreach(k,v in q)if(v!=null){if(!(k in ::TestHooks[path]))::TestHooks[path][k]<-[];::TestHooks[path][k].push(v);}
}}};
local D=::DynamicCompanyProfile;
D.Mod.Serialization<-{flagSerialize=function(id,data,f){::MSU.System.Serialization.flagSerialize(::DynamicCompanyProfile.Mod,id,data,f);}};
foreach(f in ["settings","core","honours","companies","rivals","ventures","living_defs","captains","living","character","character_runtime","benefits","api","wire_validation","compact_codec","runtime","passives","companies_runtime","encounters","rival_content","rivals_runtime","ventures_runtime","living_runtime","captains_runtime","persistence","save_guard","ui"])dofile(root+"/mod/dynamic_company_profile/"+f+".nut");
local C=D.Core;
function check(v,name){if(!v)throw "FAIL "+name;checks++;}
function rejects(fn,name){local rejected=false;try{fn();}catch(e){rejected=true;}check(rejected,name);}
check(flags().get("missing")==false && !flags().has("missing"),"native missing flags return false and require presence checks");
function wrap(path,method,original,owner) {foreach(generator in ::TestHooks[path][method])original=generator(original);return original.bindenv(owner);}
local roster={All=[],getAll=function(){return this.All;},getSize=function(){return this.All.len();},remove=function(b){local i=this.All.find(b);if(i!=null)this.All.remove(i);}};
::World <- {Flags=flags(),State={},Assets={getBusinessReputation=function(){return 0;}},Contracts={},getPlayerRoster=function(){return roster;},getTime=function(){return {Days=::TestDay};}};
::TestDay<-1;::Tactical<-{isActive=function(){return false;}};
::Const<-{Serialization={Version=100},World={Assets={ReputationOnContractFail=-20}},Tactical={CombatResult={PlayerRetreated=3}},FatalityType={None=0},MoraleCheckType={Default=0}};
local provider=::CompanyProfile.registerProvider("example");
local foreignProvider=::CompanyProfile.registerProvider("foreign");
provider.defineHonour("witness",{Name="Witnesses",Description="Witness three events.",Goal=3,Tier="Renowned",Icon="ui/icons/bravery.png"});
rejects(function(){provider.defineHonour("bad",{Name="Unsafe",Description="Bad path",Goal=1,Tier="Common",Icon="ui/../secret.png"});},"unsafe art path");
D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});D.Ready=true;D.Epoch=1;
local a=C.member(D.Data,"Alwin",true),b=C.member(D.Data,"Bertolf",true);
local person={UID=a,Name="Alwin",DossierUID=null};
check(a!=b && D.Data.Counters.founders==2 && D.Data.Counters.hires==0,"founders separate from hires");
for(local i=1;i<=10;i++){D.Data.NextBattle=i;check(C.battle(D.Data,i,"victory",0,[person]),"settled victory");check(!C.battle(D.Data,i,"victory",0,[person]),"duplicate battle");}
C.reconcile(D.Data);check(D.Data.Counters.battles==10 && D.Data.Counters.best_streak==10,"one battle per company");
check("dcp_ten_victories" in D.Data.Honours && D.Data.Honours.dcp_first_victory.Day==1,"first honour dates");
D.Data.NextBattle++;C.battle(D.Data,D.Data.NextBattle,"withdrawal",0,[person]);
check(D.Data.Counters.streak==0 && D.Data.Counters.withdrawals==1,"withdrawal breaks streak");
D.Data.NextBattle++;C.battle(D.Data,D.Data.NextBattle,"victory",0,[person],true);
check(D.Data.Counters.battles==11 && D.Data.Counters.arena_battles==1,"arena separate");
check(C.depart(D.Data,b,"dismissed") && !C.depart(D.Data,b,"fallen") && D.Data.Counters.fallen==0,"dismissal is not death");
local context=provider.getContext(),entry={Instance="court",Title="A costly bargain",Text="Eight names went unanswered.",Participants=[person]};
check(provider.recordStory(context,entry) && !provider.recordStory(context,entry),"provider story once");
check(provider.setProgress(context,"witness",3) && "example_witness" in D.Data.Honours,"provider honour progress");
rejects(function(){provider.setProgress(context,"witness",2);},"monotone provider progress");
rejects(function(){provider.setProgress(context,"first_victory",90);},"provider cannot write foreign honour");
local snap=::CompanyProfile.getSummary();snap.Counters.battles=999;check(D.Data.Counters.battles==11,"detached public reads");
D.Epoch++;check(!provider.recordStory(context,{Instance="stale",Title="Stale",Text="Old campaign.",Participants=[]}),"stale context rejected");
rejects(function(){provider.recordStory(D.Epoch,{Instance="unsafe",Title="Unsafe",Text="<script>bad</script>",Participants=[]});},"provider markup rejected");
rejects(function(){C.copy({callback=function(){}});},"saved callbacks rejected");
rejects(function(){C.participants([person,person]);},"duplicate participants rejected");
local cyc={};cyc.self<-cyc;rejects(function(){C.copy(cyc);},"cycle rejected");
for(local i=0;i<600;i++)C.row(D.Data,"stories","Entry "+i,"Bounded detail.");
check(D.Data.History.len()==512 && D.Data.Counters.battles==11 && !provider.recordStory(D.Epoch,entry),"pruning retains counters and tombstones");
for(local i=0;i<127;i++)check(provider.recordStory(D.Epoch,{Instance="entry_"+i,Title="Entry",Text="Provider story.",Participants=[]}),"bounded provider record");
check(!provider.recordStory(D.Epoch,{Instance="exhausted",Title="Entry",Text="Provider story.",Participants=[]}),"provider capacity fails closed");
C.accept(D.Data,7,"Caravan escort");C.receipt(D.Data,100);C.receipt(D.Data,200);C.finish(D.Data,7,"completed");
check(!C.finish(D.Data,7,"completed") && D.Data.Counters.completed==1 && D.Data.Counters.crowns==300 && D.Data.Counters.best_contract==300,"contract installments and terminal once");
D.Data.Day=30;C.reconcile(D.Data);check("dcp_thirty_days" in D.Data.Honours,"service honour");
C.validate(D.Data);
local packed=D.CompactCodec.pack(D.Data),f=flags();
D.Mod.Serialization.flagSerialize("Company",packed,f);
local raw=C.copy(f.m),loaded=D.Persistence.read(f);
check(loaded.Counters.crowns==300 && loaded.History.len()==512 && loaded.Honours.example_witness.Day==1,"actual MSU save roundtrip");
local restored=C.copy(raw),bad=flags();bad.m=restored;foreach(k,v in restored)if(k.find(".data.")!=null){delete restored[k];break;}
rejects(function(){D.Persistence.read(bad);},"truncated MSU flags rejected");
bad=flags();bad.m=C.copy(raw);foreach(k,v in bad.m)if(k.find(".data.")!=null && typeof v=="string" && v.len()>40){bad.m[k]=v+"x";break;}
rejects(function(){D.Persistence.read(bad);},"changed wire digest rejected");
local rollback=C.copy(D.Data);C.row(D.Data,"stories","Future","A later event.");D.Data=C.copy(loaded);
check(D.Data.NextRow==rollback.NextRow && D.Data.Day==30,"rollback follows save");
local damaged=C.copy(D.Data);damaged.Counters.battles++;rejects(function(){C.validate(damaged);},"inconsistent totals rejected");
// Maximum admitted plain text and participants, plus full provider tombstones.
local stress=C.fresh(1,{Schema=1,Rivals=false,RankPay=false}),people=[];
for(local i=0;i<24;i++){local uid=C.member(stress,"Brother "+i,true);people.push({UID=uid,Name="Brother "+i,DossierUID=i+1});}
local longText="";for(local i=0;i<596;i++)longText+="A";
for(local i=0;i<512;i++)C.row(stress,"stories","Long record "+i,longText+format("%04d",i),i%12==0 ? people : []);
for(local i=0;i<8;i++){local keys={};for(local j=0;j<128;j++)keys["key_"+j]<-true;stress.ProviderKeys["provider_"+i]<-keys;}
local maxPacked=D.CompactCodec.pack(stress),sf=flags();D.Mod.Serialization.flagSerialize("Company",maxPacked,sf);local stressFlags=sf.m.len();
check(stressFlags<65535 && D.Persistence.read(sf).History.len()>0,"bounded maximum storage roundtrip");
print("STORAGE flags="+stressFlags+" chunks="+maxPacked.Chunks.len()+" tokens="+maxPacked.Tokens+"\n");
// Execute native contract callbacks with host services supplied, using production wrappers.
dofile(root+"/artifacts/native-functions.nut");
local cm={m={Active=null,Open=[]},getActiveContract=function(){return this.m.Active;}};
local money={m={Money=0},getMoney=function(){return this.m.Money;}};
money.addMoney<-wrap("scripts/states/world/asset_manager","addMoney",function(n){this.m.Money+=n;},money);
local contract={m={Flags=flags(),Name="Native %companyname%"},TitleCalls=0,RenderedTitle="Native escort",getID=function(){return 42;},getName=function(){return this.m.Name;},getType=function(){return "contract.escort_caravan";},
    getTitle=::NativeFunctions["scripts/contracts/contract"].getTitle,
    buildText=function(value){if(value!=this.m.Name)throw "Native title formatter received a different template";this.TitleCalls++;return this.RenderedTitle;}};
D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});D.Ready=true;
local activate=wrap("scripts/contracts/contract_manager","setActiveContract",function(c,started=false){this.m.Active=c;},cm);
activate(contract);activate(contract);check(D.Data.Counters.contracts==1,"activation duplicate ignored");
check(contract.TitleCalls==1 && D.Data.Contract.Title=="Native escort" && D.Data.History[0].Title=="Native escort","rendered native title captured once per acceptance");
local input=wrap("scripts/contracts/contract","processInput",function(option){check(this==contract,"native callback environment");money.addMoney(125);return option;},contract);
check(input(2)==2 && D.Data.Counters.crowns==125,"contract wrapper records actual receipt");
money.addMoney(99);check(D.Data.Counters.crowns==125,"noncontract income excluded");
local broken=wrap("scripts/contracts/contract","processInput",function(option){throw "native error";},contract);
rejects(function(){broken(0);},"native exception propagated");check(D.Runtime.ContractContext==null,"contract context restored after failure");
local terminal=wrap("scripts/contracts/contract_manager","finishActiveContract",function(cancelled=false){this.m.Active=null;},cm);
contract.RenderedTitle="Changed after acceptance";
terminal();terminal();check(D.Data.Counters.completed==1,"native terminal once");
check(contract.TitleCalls==1 && D.Data.History[D.Data.History.len()-1].Title=="Native escort","contract completion retains first rendered title snapshot");
// Actual extracted vanilla activation and completion methods, with native host services supplied.
::World.State={getWorldScreen=function(){return {updateContract=function(c){},clearContract=function(){}};},getTownScreen=function(){return {updateContracts=function(){}};},updateTopbarAssets=function(){}};
::World.Statistics<-{getFlags=function(){return ::World.Flags;}};
::World.FactionManager<-{getFaction=function(id){return {getType=function(){return 1;},removeContract=function(c){}};}};
::World.Assets={getBusinessReputation=function(){return 0;},getOrigin=function(){return {onContractFinished=function(type,cancelled){}};}};
::World.Ambitions<-{updateUI=function(){}};
::Const.FactionType<-{NobleHouse=1,Settlement=2,OrientalCityState=3};
cm.m.LastShown<-null;cm.World<-::World;cm.Const<-::Const;cm.updateAchievement<-function(a,b,c){};cm.logInfo<-function(s){};
cm.Sound<-{play=function(s){}};
contract.getFaction<-function(){return 1;};contract.setActive<-function(v){};contract.clear<-function(){};
activate=wrap("scripts/contracts/contract_manager","setActiveContract",::NativeFunctions["scripts/contracts/contract_manager"].setActiveContract,cm);
terminal=wrap("scripts/contracts/contract_manager","finishActiveContract",::NativeFunctions["scripts/contracts/contract_manager"].finishActiveContract,cm);
cm.m.ContractsDone<-0;cm.m.ContractsFinished<-0;
foreach(outcome in ["completed","failed","cancelled"]) {
    contract.m.Flags.remove("DCP.Closed");D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});activate(contract);if(outcome=="cancelled")D.Data.Contract.Hint="cancelled";
    terminal(outcome!="completed");check(D.Data.Counters[outcome]==1 && cm.m.Active==null,"actual native "+outcome);
}
// A pure obituary read does not count a death; actual native insertion commits it.
function brother(name){local f=flags();return {m={},Alive=true,getFlags=function(){return f;},getName=function(){return name;},isGuest=function(){return false;},isAlive=function(){return this.Alive;},setIsAlive=function(v){this.Alive=v;},isPlayerControlled=function(){return true;},onBeforeCombatResult=function(){},getDaysWithCompany=function(){return 1;},getLifetimeStats=function(){return {Kills=0,Battles=0};},getBackground=function(){return {getID=function(){return "background.farmer";}};},getSkills=function(){return {onDeath=function(f){}};},die=function(){this.Alive=false;}};}
D.Runtime.MemberOwners={};D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});roster.All=[];
for(local i=0;i<11;i++)roster.All.push(brother("Roster fixture "+i));D.Runtime.refresh(true);
check(D.Data.Members.len()==11 && D.Data.Counters.peak_roster==11,"initial observed eleven-member roster");
local departedUID=roster.All[0].getFlags().get("DCP.UID");roster.All.remove(0);roster.All.push(brother("Replacement arrival"));D.Runtime.refresh();
check(D.Data.Members.len()==11 && D.Data.Counters.peak_roster==11,"simultaneous departure and arrival cannot inflate the native roster peak");
check(D.Data.Counters.departed==1 && D.Data.Counters.hires==1 && !(departedUID.tostring() in D.Data.Members),"departure and new arrival retain separate native facts");
check(!("dcp_twelve_members" in D.Data.Honours),"transient reconciliation cannot award the twelve-member honour");
roster.All.push(brother("Actual twelfth member"));D.Runtime.refresh();
check(D.Data.Counters.peak_roster==12 && "dcp_twelve_members" in D.Data.Honours,"actual observed twelfth member still earns the full-company honour");
D.Runtime.MemberOwners={};
D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});local first=brother("Gero"),second=brother("Hagen");roster.All=[first,second];D.Runtime.refresh(true);
local obituary=wrap("scripts/entity/tactical/player","getObituaryInfo",function(skill,killer,fatality){return {Name=this.getName()};},first);
local fallen=obituary(null,null,0);check(D.Data.Counters.fallen==0,"obituary getter remains pure");
local stats={m={Fallen=[]},getFallen=function(){return this.m.Fallen;}};
local insert=wrap("scripts/statistics/statistics_manager","addFallen",::NativeFunctions["scripts/statistics/statistics_manager"].addFallen,stats);
insert(fallen);insert(fallen);check(D.Data.Counters.fallen==1 && !("DCPMemberUID" in fallen),"native fallen insertion once, metadata removed");
// Exercise actual native gatherBrothers: wins, arena rescue and leaving unconscious men.
D.Runtime.MemberOwners={};D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});first=brother("Gero");second=brother("Hagen");roster.All=[first,second];D.Runtime.refresh(true);
local survivors=[],retreated=[],dead=[],actors=[first,second],combatResult=0;
::Tactical.Entities<-{getAllInstancesAsArray=function(){return actors;},getCombatResult=function(){return combatResult;}};
::Tactical.getSurvivorRoster<-function(){return {getAll=function(){return survivors;}};};
::Tactical.getRetreatRoster<-function(){return {getAll=function(){return retreated;}};};
::Tactical.getCasualtyRoster<-function(){return {getAll=function(){return dead;},remove=function(b){local i=dead.find(b);if(i!=null)dead.remove(i);}};};
::World.Statistics=stats;stats.addFallen<-insert;
::Const.FatalityType<-{None=0};
local battle={m={StrategicProperties={IsArenaMode=false},CombatResultRoster=[]},Tactical=::Tactical,World=::World,Const=::Const,
    isScenarioMode=function(){return false;},isKindOf=function(b,k){return true;},updateAchievement=function(a,b,c){}};
local begin=wrap("scripts/states/tactical_state","initMap",function(){},battle);
local settle=wrap("scripts/states/tactical_state","gatherBrothers",::NativeFunctions["scripts/states/tactical_state"].gatherBrothers,battle);
begin();settle(true);settle(true);check(D.Data.Counters.battles==1 && D.Data.Counters.victories==1,"actual native battle settlement once");
begin();battle.m.StrategicProperties.IsArenaMode=true;second.Alive=false;survivors=[second];actors=[first];settle(false);
check(second.Alive && D.Data.Counters.fallen==0 && D.Data.Counters.arena_battles==1,"native arena rescue not a death");
battle.m.StrategicProperties.IsArenaMode=false;actors=[first,second];survivors=[];begin();
second.Alive=false;survivors=[second];actors=[first];combatResult=3;settle(false);
check(D.Data.Counters.withdrawals==1 && D.Data.Counters.fallen==1 && roster.All.len()==1,"native unconscious withdrawal loss");
dofile(root+"/tests/roster_identity.nut")(check,rejects,wrap,roster,stats);
dofile(root+"/tests/owner_polish1112.nut")(check,rejects,roster,provider);
// Loading/saving wrappers: exact saved owner, rollback and exception cleanup.
::TestDay=1;D.Data.Day=1;D.Runtime.Battle=null;
local nativeFlagsBefore=::World.Flags.m.len(),savedFlags=null,save=wrap("scripts/states/world_state","onSerialize",function(out){savedFlags=C.copy(::World.Flags.m);::MSU.System.Serialization.clearFlags();return 99;},{});
check(save(null)==99 && savedFlags.len()>nativeFlagsBefore && ::World.Flags.m.len()==nativeFlagsBefore,"save stages and clears campaign flags");
C.row(D.Data,"stories","After the save","A later event.");local future=D.Data.NextRow;
local load=wrap("scripts/states/world_state","onDeserialize",function(input){::World.Flags=flags();::World.Flags.m=C.copy(savedFlags);return 88;},{});
check(load(null)==88 && D.Data.NextRow<future && D.Ready && !D.Loading,"world load restores campaign owner and rollback");
local failSave=wrap("scripts/states/world_state","onSerialize",function(out){throw "disk failure";},{});
rejects(function(){failSave(null);},"save failure propagated");check(::World.Flags.m.len()==nativeFlagsBefore,"failed save staged flags cleaned");
local nativeSaveCalls=0,lastSaveArgs=null,preflightSave=wrap("scripts/states/world_state","saveCampaign",function(file,label=null){nativeSaveCalls++;lastSaveArgs=[file,label];return 71;},{});
local originalBattles=D.Data.Counters.battles;D.Data.Counters.battles=-1;
rejects(function(){preflightSave("protected","label");},"invalid company rejected before native file I/O");
check(nativeSaveCalls==0,"invalid company never delegates saveCampaign");D.Data.Counters.battles=originalBattles;
check(preflightSave("protected","label")==71 && nativeSaveCalls==1 && lastSaveArgs[0]=="protected" && lastSaveArgs[1]=="label","valid company preserves native save arguments and return");
D.Ready=false;rejects(function(){preflightSave("protected");},"unavailable company rejected before native file I/O");D.Ready=true;
D.Loading=true;rejects(function(){preflightSave("protected");},"loading company rejected before native file I/O");D.Loading=false;
check(nativeSaveCalls==1,"unavailable and loading company never delegate native save");
::MSU.Serialization.IsSaving=true;rejects(function(){preflightSave("protected");},"nested saving refused before native file I/O");check(::MSU.Serialization.IsSaving,"refusal preserves caller saving marker");::MSU.Serialization.IsSaving=false;
::MSU.Serialization.IsLoading=true;rejects(function(){preflightSave("protected");},"nested loading refused before native file I/O");check(::MSU.Serialization.IsLoading,"refusal preserves caller loading marker");::MSU.Serialization.IsLoading=false;
D.Runtime.RosterDepth=1;rejects(function(){preflightSave("protected");},"roster transition refuses save before native I/O");D.Runtime.RosterDepth=0;
check(nativeSaveCalls==1 && !::MSU.Serialization.IsSaving && !::MSU.Serialization.IsLoading,"roster guard preserves file admission count and MSU markers");

D.Started=true;rejects(function(){::CompanyProfile.registerProvider("late");},"late provider registration rejected");
// Exact native menu stack and production screen bridge: close/escape restore pause.
dofile(root+"/artifacts/reference/vanilla/scripts/ui/global/menu_stack.nut");
dofile(root+"/mod/scripts/ui/screens/world/company_profile_screen.nut");
local screen=clone ::company_profile_screen;screen.m=clone ::company_profile_screen.m;
screen.m.JSHandle={asyncCall=function(method,data){}};
local menu=clone ::menu_stack;menu.m=clone ::menu_stack.m;menu.create();
local worldUI={m={IsGameAutoPaused=false,MenuStack=menu,DCPScreen=screen,CampaignToLoadFileName=null,
    EventScreen={isVisible=function(){return false;},isAnimating=function(){return false;}},
    WorldScreen={Visible=true,PendingHide=false,LastHideImmediate=null,LastShowImmediate=null,
        hide=function(immediate=false){this.LastHideImmediate=immediate;this.Visible=false;if(!immediate)this.PendingHide=true;},
        show=function(immediate=false){this.LastShowImmediate=immediate;this.Visible=true;},
        finishAnimations=function(){if(this.PendingHide){this.Visible=false;this.PendingHide=false;}}}},
    LoadingScreen={Visible=false,Animating=false,isVisible=function(){return this.Visible;},isAnimating=function(){return this.Animating;}},
    isInLoadingScreen=::NativeFunctions["scripts/states/world_state"].isInLoadingScreen,
    Tooltip={hide=function(){}},setAutoPause=function(v){this.m.IsGameAutoPaused=v;},getMenuStack=function(){return this.m.MenuStack;}};
menu.setEnviroment(worldUI);::World.State=worldUI;
local nativeHUD=worldUI.m.WorldScreen;
nativeHUD.m <- {JSHandle={asyncCall=function(method,data){if(method!="DCP_restoreAfterCompany")throw "Unexpected native HUD restore method";nativeHUD.PendingHide=false;nativeHUD.show(true);}}};
local open=::TestHooks["scripts/states/world_state"].DCP_openCompany[0].bindenv(worldUI);
// A load request precedes the native LoadingScreen visibility callback.
worldUI.m.CampaignToLoadFileName="DCP loading regression";open();
check(!screen.m.Visible && !menu.hasBacksteps() && !worldUI.m.IsGameAutoPaused && worldUI.m.WorldScreen.Visible,"pending native campaign load refuses Company without UI or pause mutation");
worldUI.m.CampaignToLoadFileName=null;worldUI.LoadingScreen.Visible=true;open();
check(!screen.m.Visible && !menu.hasBacksteps() && !worldUI.m.IsGameAutoPaused && worldUI.m.WorldScreen.Visible,"visible native LoadingScreen refuses Company without UI or pause mutation");
worldUI.LoadingScreen.Visible=false;worldUI.LoadingScreen.Animating=true;open();
check(!screen.m.Visible && !menu.hasBacksteps() && !worldUI.m.IsGameAutoPaused && worldUI.m.WorldScreen.Visible,"animating native LoadingScreen refuses Company without UI or pause mutation");
worldUI.LoadingScreen.Animating=false;
foreach(prior in [false,true]) {
    worldUI.m.IsGameAutoPaused=prior;open();
    check(screen.m.Visible && menu.hasBacksteps() && worldUI.m.IsGameAutoPaused && !worldUI.m.WorldScreen.Visible,"native profile open");
    check(worldUI.m.WorldScreen.LastHideImmediate,"profile immediately hides the native HUD without a pending animation");
    open();check(menu.m.Stack.len()==1,"repeated open ignored");
    local request={Epoch=D.Epoch.tofloat(),OpenToken=screen.m.OpenToken.tofloat(),Page=0.0,Kind="all",Request=1.0};
    check(screen.onQuery(request)!=null,"integral browser bridge floats admitted");
    local companyRequest={Epoch=D.Epoch.tofloat(),OpenToken=screen.m.OpenToken.tofloat(),Page=0.0,Filter="active",Request=2.0};
    check(screen.onCompanies(companyRequest)!=null,"company report bridge admits integral floats");
    companyRequest.Page=0.5;check(screen.onCompanies(companyRequest)==null,"fractional company page refused");companyRequest.Page=0;
    companyRequest.Filter="coordinates";check(screen.onCompanies(companyRequest)==null,"unknown company filter refused");companyRequest.Filter="active";
    companyRequest.OpenToken--;check(screen.onCompanies(companyRequest)==null,"stale company report screen refused");
    request.Page=0.5;check(screen.onQuery(request)==null,"fractional browser pages rejected");request.Page=0;
    request.OpenToken--;check(screen.onQuery(request)==null,"stale screen token rejected");
    menu.pop();worldUI.m.WorldScreen.finishAnimations();check(!screen.m.Visible && worldUI.m.WorldScreen.Visible && worldUI.m.IsGameAutoPaused==prior,"native Escape/close restores prior pause");
    check(worldUI.m.WorldScreen.LastShowImmediate,"rapid native close restores the HUD without an animation race");
}
dofile(root+"/tests/ui_popup080.nut")({D=D,Screen=screen,Menu=menu,World=worldUI,Open=open,Check=check});
::Dossier<-{get=function(b){return {UID=777};}};D.Runtime.refresh();check(D.Data.Members["1"].DossierUID==777,"optional public DCD identity read");
::Dossier.get=function(b){throw "Dossier API is unavailable while the campaign is loading";};
D.Runtime.refresh();check(D.Data.Members["1"].DossierUID==777,"temporary public DCD load guard preserves the saved character link");
::Dossier.get=function(b){return {UID=778};};D.Runtime.refresh();
check(D.Data.Members["1"].DossierUID==778,"successful public DCD read updates a preserved character link");
delete ::Dossier;
D.Runtime.refresh();check(D.Data.Members["1"].DossierUID==null,"absent optional DCD still projects no current character link");
local absent=D.Definitions.example_witness;delete D.Definitions.example_witness;D.Data=loaded;
local absentSummary=::CompanyProfile.getSummary(),kept=false;
foreach(h in absentSummary.Honours)if(h.ID=="example_witness")kept="Inactive" in h && h.Inactive && h.Day==1;
check(kept,"earned provider honour remains after provider absence");D.Definitions.example_witness<-absent;
// Hook signatures must match actual extracted methods, including all defaults.
local companyFixtures=dofile(root+"/tests/companies.nut")(root,check,rejects,wrap,provider,foreignProvider);
local rivalFixtures=dofile(root+"/tests/rivals.nut")(root,check,rejects,wrap,provider);
dofile(root+"/tests/calendar.nut")(check,wrap);
local identityFixtures=dofile(root+"/tests/identity040.nut")(root,check,rejects,provider);
dofile(root+"/tests/provider_reentry1114.nut")(check,rejects,provider);
local ventureFixtures=dofile(root+"/tests/ventures050.nut")(root,check,rejects);
dofile(root+"/tests/ventures051.nut")(check);
dofile(root+"/tests/ventures_native050.nut")(root,check,rejects,wrap);
companyFixtures.Charters<-identityFixtures.Companies;
local passiveFixtures=dofile(root+"/tests/passives060.nut")(root,check,rejects,wrap);
local honourEffectFixtures=dofile(root+"/tests/honour_effects.nut")(check,rejects,flags);
dofile(root+"/tests/honour_authoring.nut")(check,rejects,vargv.len()>=3 ? vargv[2] : null);
dofile(root+"/tests/encounters070.nut")(check);
foreach(path,methods in ::TestHooks)foreach(name,wrappers in methods) {
    if(name.find("DCP_")==0)continue;
    if(!(path in ::NativeFunctions) || !(name in ::NativeFunctions[path]))throw "FAIL missing native hook "+path+"."+name;
    local native=::NativeFunctions[path][name],info=native.getinfos();
    foreach(generator in wrappers) {
        local output=generator(native),actual=output.getinfos();
        check(actual.parameters.len()==info.parameters.len() && actual.defparams.len()==info.defparams.len(),"native signature "+name);
    }
}
dofile(root+"/tests/living080.nut")(check,rejects);
dofile(root+"/tests/captains090.nut")(check,rejects);
dofile(root+"/tests/living_native080.nut")(check,rejects,wrap,root);
dofile(root+"/tests/character080.nut")(root,check,rejects,wrap);
dofile(root+"/tests/character_actor080.nut")(check,rejects,wrap);
dofile(root+"/tests/callback_owner080.nut")(check,rejects,wrap);
local uiFixtures080=dofile(root+"/tests/ui_api080.nut")(check,rejects);
local captainFixtures090=dofile(root+"/tests/captains_projection090.nut")(check);
dofile(root+"/tests/storage080.nut")(check,rejects);
// Produce the browser's display fixture from the actual production projection.
D.Data=loaded;D.Ready=true;
::World.Assets={getName=function(){return "The Ashen Ledger";},getBanner=function(){return "banner_01";},getOrigin=function(){return {getName=function(){return "A New Company";}};},getBusinessReputation=function(){return 1260;},getMoralReputationAsText=function(){return "Reliable";}};
function json(value) {
    if(value==null)return "null";
    if(typeof value=="bool" || typeof value=="integer")return value.tostring();
    if(typeof value=="string") {local s="\"";foreach(c in value)s+=(c==34 ? "\\\"" : c==92 ? "\\\\" : format("%c",c));return s+"\"";}
    local parts=[];
    if(typeof value=="array"){foreach(v in value)parts.push(json(v));return "["+parts.reduce(@(a,b)a+","+b,"")+"]";}
    foreach(k,v in value)parts.push(json(k)+":"+json(v));return "{"+parts.reduce(@(a,b)a+","+b,"")+"}";
}
// Joining explicitly avoids the nonstandard initial-value reduce extension.
function encode(value) {
    if(typeof value!="array" && typeof value!="table")return json(value);
    local s="",first=true;
    foreach(k,v in value){if(!first)s+=",";first=false;if(typeof value=="table")s+=json(k)+":";s+=encode(v);}
    return typeof value=="table" ? "{"+s+"}" : "["+s+"]";
}
local output=file(root+"/artifacts/fixture.json","w+"),encoded=encode({Summary=::CompanyProfile.getSummary(),Rows=D.Data.History,Companies=companyFixtures,Rivals=rivalFixtures,Identity=identityFixtures,Ventures=ventureFixtures,Passives=passiveFixtures,HonourEffects=honourEffectFixtures,UI080=uiFixtures080,Captains090=captainFixtures090}),bytes=blob(encoded.len());
foreach(c in encoded)bytes.writen(c,'b');output.writeblob(bytes);output.close();
print("PASS offline checks="+checks+"\n");
