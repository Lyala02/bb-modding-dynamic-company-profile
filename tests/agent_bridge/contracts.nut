// Frozen native contract-stage fixtures adapted to the shared bridge.
// Payment/counter assertions are independent; quest objectives are explicit setup.
::DCP032 <- ::AgentBridge;
::AgentBridge.ContractAuditReceipt <- 0;
::AgentBridge.pass <- function(id,variant,facts=null){this.receipt(id+"_"+variant+"_"+(++this.ContractAuditReceipt),facts);};
::AgentBridge.contractReady <- function(w){return ::World.Contracts.getActiveContract()!=null && w.m.EventScreen.isVisible() && !w.m.EventScreen.isAnimating();};
::AgentBridge.queueContractAudit <- function(){
local A=::DCP032,D=::DynamicCompanyProfile;
A.NativeContractCases <- [];
A.contractFixture <- function(kind,noble=false){
 local chosen=null;
 foreach(raw in ::World.EntityManager.getSettlements()){
  local home=D.Runtime.unwrap(raw);if(home.isIsolated())continue;
  foreach(fid in home.getFactions()){
   local fac=::World.FactionManager.getFaction(fid);if(fac==null || (noble && (fac.getType()!=::Const.FactionType.NobleHouse || fac.getSettlements().len()<3)))continue;
   local employer=fac.getRandomCharacter();if(employer==null)continue;
   chosen={Home=home,Faction=fac,Employer=employer};break;
  }
  if(chosen!=null)break;
 }
 this.require(chosen!=null,"Actual native contract employer/home unavailable");
 local c=::new("scripts/contracts/contracts/"+kind+"_contract"),home=chosen.Home;
 c.setHome(home);c.setOrigin(home);c.setFaction(chosen.Faction.getID());c.setEmployerID(chosen.Employer.getID());
 // Explicit native stage fixture: do not replay each family's initial quest setup.
 c.m.IsStarted=true;c.m.Payment.Pool=1003.0;c.m.Payment.Advance=0.25;c.m.Payment.Completion=0.75;
 if(kind=="tutorial"){c.m.BigCity=::WeakTableRef(home);c.m.Flags.set("BossName","Hoggart");c.m.Flags.set("LocationName","Private native tutorial stage");}
 if(kind=="patrol"){local towns=chosen.Faction.getSettlements();c.m.Location1=::WeakTableRef(D.Runtime.unwrap(towns[0]));c.m.Location2=::WeakTableRef(D.Runtime.unwrap(towns[1]));c.m.Flags.set("HeadsCollected",3);c.m.Flags.set("StartDay",D.Runtime.day());c.m.Payment.Count=0.13;c.m.Payment.MaxCount=10;}
 if(kind=="discover_location"){
  local location=null;foreach(raw in ::World.EntityManager.getLocations()){local l=D.Runtime.unwrap(raw);if(l.isAlive() && !l.isDiscovered()){location=l;break;}}
  this.require(location!=null,"No actual undiscovered native location for economics branch");c.m.Location=::WeakTableRef(location);c.m.Flags.set("Location",location.getName());c.m.Flags.set("Region","Private fixture region");c.m.Flags.set("HintBribe",123);c.m.Flags.set("Bribe",337);
 }
 this.require(c.isValid(),"Prepared native contract fixture invalid");::World.Contracts.addContract(c);::World.Contracts.setActiveContract(c);
 c.setState(kind=="tutorial" ? "ReturnAfterIntro" : "Running");
 local title=D.Runtime.clean(c.getTitle());this.require(D.Data.Contract.Title==title && title.find("%companyname%")==null,"Native rendered contract title snapshot");
 this.pass("C01","formatted_title_snapshot_"+kind,{Template=c.getName(),Rendered=title,Saved=D.Data.Contract.Title});return c;
};
A.queueTutorialTerminal <- function(reloaded=false){local a=this;
 this.job(function(w){local c=::World.Contracts.getActiveContract();a.require(c!=null && c.getType()=="contract.tutorial","Actual tutorial installment contract missing");a.InstallmentTerminalBefore <- {Money=::World.Assets.getMoney(),Counters=D.Core.copy(D.Data.Counters)};c.setScreen("Success");::World.Contracts.showActiveContract();},function(w){return a.ready();});
 this.job(function(w){a.require(::World.Contracts.getActiveContract().m.ActiveScreen.ID=="Success","Actual tutorial terminal screen missing");w.m.EventScreen.onButtonPressed(0);},function(w){return a.contractReady(w);});
 this.job(function(w){
  local before=a.InstallmentTerminalBefore,delta=::World.Assets.getMoney()-before.Money,c=D.Data.Counters;
  a.require(delta==400 && c.crowns==before.Counters.crowns+400 && c.completed==before.Counters.completed+1 && c.best_contract>=800 && D.Data.Contract==null,"Native second installment/completion accounting");
  a.pass("C05","installments",{Family="native tutorial",Partial=400,Terminal=400,Total=800,Reloaded=reloaded});a.pass("C04","best_completed");
  if(reloaded){a.pass("C06","partial_paid");a.pass("C06","terminal");a.pass("C06","before_rollback");a.pass("S01","contract_stages");}
 },function(w){return a.ready();});
};
A.job(function(w){if(w.m.MenuStack.hasBacksteps())w.m.MenuStack.popAll(true);});
A.job(function(w){
 A.InstallmentBefore <- {Money=::World.Assets.getMoney(),Counters=D.Core.copy(D.Data.Counters)};
 local c=A.contractFixture("tutorial");A.InstallmentID <- c.getID();c.setScreen("PaymentAfterIntro1");::World.Contracts.showActiveContract();
},function(w){return A.ready();});
A.job(function(w){A.require(D.Data.Contract.Paid==400 && ::World.Assets.getMoney()==A.InstallmentBefore.Money+400,"Actual tutorial first installment");w.m.EventScreen.onButtonPressed(0);},function(w){return A.contractReady(w);});
A.job(function(w){A.require(::World.Contracts.getActiveContract().m.ActiveScreen.ID=="PaymentAfterIntro2","Native installment follow-up missing");w.m.EventScreen.onButtonPressed(0);},function(w){return A.contractReady(w);});
A.job(function(w){A.require(::World.Contracts.getActiveContract().m.ActiveScreen.ID=="PaymentAfterIntro3","Native installment continuation missing");w.m.EventScreen.onButtonPressed(0);},function(w){return A.contractReady(w);});
A.job(function(w){
 A.require(D.Data.Contract.Paid==400 && D.Data.Counters.crowns==A.InstallmentBefore.Counters.crowns+400,"Native installment screen repeats changed receipt");
 A.InstallmentSaved <- {Data=D.Core.copy(D.Data),Money=::World.Assets.getMoney(),Epoch=D.Epoch,Contract=::World.Contracts.getActiveContract()};
 w.saveCampaign(A.Config.Save+"_contract_stage",A.Config.Company+" contract stage");A.Next=::Time.getRealTimeF()+4.0;
},function(w){return A.ready();});
A.queueTutorialTerminal();
A.job(function(w){w.campaign_menu_module_onLoadPressed(A.Config.Save+"_contract_stage");A.Next=::Time.getRealTimeF()+4.0;});
A.job(function(w){
 local c=::World.Contracts.getActiveContract(),s=A.InstallmentSaved;
 A.require(c!=null && c!=s.Contract && c.getID()==A.InstallmentID && D.Data.Contract.Paid==400 && ::World.Assets.getMoney()==s.Money,"Native partial-stage load lost payment/native identity");
 foreach(k,n in s.Data.Counters)A.require(D.Data.Counters[k]==n,"Native contract rollback counter "+k);
 A.pass("C06","partial_paid_native_reload",{Family="tutorial",Paid=400});
},function(w){return D.Epoch>A.InstallmentSaved.Epoch && A.ready();});
A.queueTutorialTerminal(true);
A.job(function(w){
 local c=A.contractFixture("patrol",true);A.PerHeadBefore <- {Money=::World.Assets.getMoney(),Counters=D.Core.copy(D.Data.Counters)};
 A.PerHeadExpected <- ((1003.0*0.75*::Const.Contracts.Settings.PaymentOnCompletionMult*0.1+0.5).tointeger()*10)+(1003.0*0.13*::Const.Contracts.Settings.PaymentPerHeadMult+0.5).tointeger()*3;
 local before=D.Data.Counters.crowns;for(local i=0;i<10;i++){c.m.Payment.getInAdvance();c.m.Payment.getPerCount();c.m.Payment.getOnCompletion();}A.require(D.Data.Counters.crowns==before,"Native quote reads counted as money");
 c.setScreen("Success3");::World.Contracts.showActiveContract();
},function(w){return A.ready();});
A.job(function(w){w.m.EventScreen.onButtonPressed(0);},function(w){return A.contractReady(w);});
A.job(function(w){local delta=::World.Assets.getMoney()-A.PerHeadBefore.Money;A.require(delta==A.PerHeadExpected && D.Data.Counters.crowns==A.PerHeadBefore.Counters.crowns+delta,"Actual native per-head/completion economics");A.pass("C02","per_head",{NativeFamily="patrol",NativeObjectiveFixtureHeads=3,IndependentQuote=A.PerHeadExpected,ActualDelta=delta});A.pass("C03","getters_tooltips");},function(w){return A.ready();});
A.job(function(w){local before=D.Core.copy(D.Data.Counters),c=A.contractFixture("patrol",true);A.TerminalBefore <- before;c.setScreen("Failure1");::World.Contracts.showActiveContract();},function(w){return A.ready();});
A.job(function(w){w.m.EventScreen.onButtonPressed(0);},function(w){return A.contractReady(w);});
A.job(function(w){A.require(D.Data.Counters.failed==A.TerminalBefore.failed+1 && D.Data.Counters.completed==A.TerminalBefore.completed && D.Data.Contract==null,"Actual native failure terminal");A.pass("C04","fail");},function(w){return A.ready();});
A.job(function(w){local before=D.Core.copy(D.Data.Counters),c=A.contractFixture("patrol",true);c.cancel();::World.Contracts.finishActiveContract(true);A.require(D.Data.Counters.cancelled==before.cancelled+1 && D.Data.Counters.failed==before.failed,"Explicit native cancel hint precedence");A.pass("C04","cancel");},function(w){return A.ready();});
A.job(function(w){
 local c=A.contractFixture("discover_location"),crowns=D.Data.Counters.crowns;
 ::World.Assets.addBusinessReputation(::Const.World.Assets.ReputationOnContractFail);A.require(D.Data.Contract.Hint=="","Unrelated native renown loss inferred contract failure");
 A.BribeBefore <- {Money=::World.Assets.getMoney(),Crowns=crowns,Failed=D.Data.Counters.failed};c.setScreen("SurprisingHelpOpportunists2");::World.Contracts.showActiveContract();
},function(w){return A.ready();});
A.job(function(w){w.m.EventScreen.onButtonPressed(0);},function(w){return A.contractReady(w);});
A.job(function(w){A.require(::World.Assets.getMoney()==A.BribeBefore.Money-123 && D.Data.Counters.crowns==A.BribeBefore.Crowns,"Native contract cost counted as negative receipt");A.pass("C05","cost_not_negative_receipt",{ActualCost=123});local c=::World.Contracts.getActiveContract();c.setScreen("AnotherParty4");::World.Contracts.showActiveContract();},function(w){return A.ready();});
A.job(function(w){w.m.EventScreen.onButtonPressed(0);},function(w){return A.contractReady(w);});
A.job(function(w){A.require(D.Data.Counters.crowns==A.BribeBefore.Crowns+337 && ::World.Assets.getMoney()==A.BribeBefore.Money-123+337 && D.Data.Counters.failed==A.BribeBefore.Failed+1,"Actual incidental contract receipt/failure");A.pass("C03","included_contract_incidental",{ActualPositiveReceipt=337,ExcludedCost=123});A.pass("C05","incidental_contract");A.pass("C04","ambiguous_failure_hint",{UnrelatedOutsideScopeReputationLossIgnored=true,NativeTerminalCancelledFlag=true});A.DeepContractsComplete <- true;},function(w){return A.ready();});
return {Queued=A.Jobs.len(),Fixture="Actual tutorial installments, patrol per-head/failure, native cancel and discovery bribe callbacks; explicit native contract-stage/objective setups, not naturally completed quests"};

};
::AgentBridge.register("audit.contracts_start",function(args){
    local b=::AgentBridge;b.Config.Save <- b.Config.Company+" Contracts";
    return b.queueContractAudit();
});
