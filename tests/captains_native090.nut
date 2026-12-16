// Production captain/lease adapters around real extracted terminal actor bodies.
// These declared host objects are offline controls, not native-game acceptance.
return function(cfg) {
	local D=cfg.D,L=D.Living,R=D.LivingRuntime,K=D.Captains,P=D.CaptainRuntime,C=D.Core,check=cfg.Check,rejects=cfg.Rejects,wrap=cfg.Wrap;
	local fresh=function(withDogs=false) {
		::TestDay=50;D.Ready=true;D.Loading=false;D.Epoch++;R.reset();D.Data=C.fresh(1,{Schema=1,Rivals=withDogs,RankPay=false},17);L.open(D.Data);D.Data.Day=50;D.Data.Living.Cursor=50;
		D.CompanyRuntime={Owners={},Battle=null,Finishing=null,live=function(p){return p!=null && p.isAlive() && ::World.getEntityByID(p.getID())==p;},observe=function(p,r){}};
		local v=L.resident(D.Data,withDogs ? D.Data.Rivals.Charters.cinder_hounds.UID : D.Data.Living.Slots[0]);foreach(k,row in D.Data.Living.Residents){row.LastDay=50;if(row!=v)L.markUnknown(D.Data,row.UID,50);}
		v.LastPlace=cfg.Place;v.Humans=3;v.HumanMilli=105000;v.Dogs=withDogs ? 2 : 0;v.DogMilli=withDogs ? 10000 : 0;v.Treasury=0;v.Tier=2;v.XP=220;v.Cohort=[20,35,50];v.Captain.CohortAt=0;
		L.mirror(D.Data,v,true);cfg.Player.Visible=false;
		local party=cfg.MakeParty(950,cfg.Sites[0].Tile);party.isNull<-function(){return false;};::World.EntityManager.Parties=[party];::World.EntityManager.m.Mercenaries=::World.EntityManager.Parties;
		local scope=R.beginBirth(::World.EntityManager,{});R.noteBirth(party);
		check(R.adopt(party,scope),"captain native fixture uses the production exact-cohort quota adoption");R.BirthScope=null;
		check(v.Humans==3 && party.Troops.len()==(withDogs ? 5 : 3) && R.measure(party).HumanMilli==105000 && v.Treasury==0,"naming a captain adds no head, strength or money");
		return {V=v,Party=party,People=clone party.Troops,Person=v.Captain.PersonUID};
	};
	local terminate=function(f,index,kind) {
		local troop=f.People[index],party=f.Party;
		local a={m={WorldTroop=troop,IsAlive=true,IsDying=false,IsMiniboss=false,IsTurnDone=false,Items=null,Skills={onDeath=function(f){}}},
			getID=function(){return 9700+index;},getType=function(){return troop.ID;},isAlive=function(){return this.m.IsAlive;},getWorldTroop=function(){return this.m.WorldTroop;},isPlayerControlled=function(){return false;},
			Const={FatalityType={None=0},Tactical={CombatResult={EnemyDestroyed=1,EnemyRetreated=2}}},
			Tactical={State={isScenarioMode=function(){return true;},isFleeing=function(){return true;},isAutoRetreat=function(){return false;}},Entities={setLastCombatResult=function(r){}}},
			isReallyKilled=function(f){return true;},logDebug=function(s){},getName=function(){return "Captain proof control";},isPlacedOnMap=function(){return false;},findTileToSpawnCorpse=function(k){return null;},isHiddenToPlayer=function(){return true;},
			onDeath=function(k,s,t,f){},die=function(){this.m.IsDying=true;},onAfterDeath=function(t){}};
		party.removeTroop<-function(t){local at=this.Troops.find(t);if(at!=null)this.Troops.remove(at);};
		local native=::NativeFunctions["scripts/entity/tactical/actor"][kind=="death" ? "kill" : "retreat"];
		local entry=wrap("scripts/entity/tactical/actor",kind=="death" ? "kill" : "retreat",native,a);
		if(kind=="death")entry(null,null,0,true);else entry();
		check(!a.isAlive() && party.Troops.find(troop)==null,"actual extracted native "+kind+" removes that exact world troop before proof");
		return a;
	};
	check(P.units(19.9999)==0 && P.units(20.0005)==0 && P.units(20.0)==20,"fractional F32 descriptors never round into a natural role");
	foreach(text in ["20x","20.0","nan","inf","1e","-1","0","401","1e+99"])check(P.nativeValue(text)==null,"invalid or noncanonical native strength refuses: "+text);
	local f=fresh(),v=f.V,p=f.Party,held=P.bound(v.UID);
	check(held.Troop==f.People[0] && held.Troop.Name==v.Captain.Name,"captain identity names one actual prepared troop");
	local actor={m={WorldTroop=null},isPlayerControlled=function(){return false;},getWorldTroop=function(){return this.m.WorldTroop;},Name="",setName=function(n){this.Name=n;}};
	wrap("scripts/entity/tactical/actor","setWorldTroop",::NativeFunctions["scripts/entity/tactical/actor"].setWorldTroop,actor)(f.People[0]);
	check(actor.Name==v.Captain.Name && actor.m.WorldTroop==held.Troop,"registered native setWorldTroop paints the actually bound captain");
	actor.Name="ordinary";wrap("scripts/entity/tactical/actor","setWorldTroop",::NativeFunctions["scripts/entity/tactical/actor"].setWorldTroop,actor)(f.People[1]);
	check(actor.Name=="ordinary","another actual troop never inherits the captain name");
	// Native world_controller owns a WeakTableRef entity and forwards that
	// instance through world_behavior.execute into mercenary_order.onExecute.
	// Only its C++ instance/get/forwarding edge is a declared host here.
	local oldUnwrap=D.Runtime.unwrap,EntityRef=class {
		Target=null;
		constructor(target){this.Target=target;}
		function get(){return this.Target;}
		function _get(key){local value=this.Target[key];return typeof value=="function" ? value.bindenv(this.Target) : value;}
	};
	D.Runtime.unwrap=function(value){try {return typeof value=="instance" ? value.get() : value;}catch(e){return value;}};
	foreach(useRef in [false,true]) {
		f=fresh();v=f.V;p=f.Party;local ref=EntityRef(p),given=useRef ? ref : p,priorTroops=clone p.Troops,priorHistory=v.History.len(),priorCaptain=P.bound(v.UID);
		check(typeof ref=="instance" && ref!=p && D.Runtime.unwrap(ref)==p && R.leased(given)==v.UID,"native-shaped employment argument resolves to the same owned party");
		local order={m={TargetSettlement=cfg.Sites[0]},getController=function(){return p.Controller;}},hire=wrap("scripts/ai/world/orders/mercenary_order","onExecute",::NativeFunctions["scripts/ai/world/orders/mercenary_order"].onExecute,order);
		check(hire(given,false) && v.Captain.Status=="present" && v.Captain.PersonUID==f.Person && v.History.len()==priorHistory,"ordinary raw or weak-reference employment cannot invent a captain disappearance");
		local sameTroops=p.Troops.len()==priorTroops.len();for(local i=0;i<priorTroops.len() && sameTroops;i++)sameTroops=p.Troops[i]==priorTroops[i];
		check(sameTroops && v.Humans==3 && v.HumanMilli==105000 && v.Treasury==0 && P.bound(v.UID).Party==p && P.bound(v.UID).Troop==priorCaptain.Troop,"unfunded native employment keeps the exact existing captain and cohort without a native roster reset");
		// A separately disclosed visibility/position edge admits the public read;
		// employment itself was remote, hidden and peaceful under its own guard.
		local oldTile=cfg.Player.Tile;cfg.Player.Tile=p.Tile;cfg.Player.Visible=true;p.Hidden=false;p.isAlliedWithPlayer=function(){return true;};
		cfg.Player.isAlive<-function(){return true;};::World.State.isInLoadingScreen<-function(){return false;};::World.State.getCombatStartTime<-function(){return 0;};::World.State.m.CombatProperties<-null;
		local contacts=::CompanyProfile.getObservedContacts();
		check(contacts!=null && contacts.Contacts.len()==1 && contacts.Contacts[0].CompanyUID==v.UID && contacts.Contacts[0].PersonUID==f.Person,"public nearby contacts retain the actual captain after either employment argument shape");
		D.Companies.publish(D.Data.Companies,50,100);local profile=::CompanyProfile.getCompanyProfile(v.UID,D.Data.Companies.Current.ID);
		check(profile.Captain.Status=="present" && profile.Captain.PersonUID==f.Person && profile.History.len()==priorHistory,"the next ordinary report does not publish a false employment loss");
		local digest=D.CompactCodec.pack(D.Data).Digest,foreign=cfg.MakeParty(p.ID,p.Tile);foreign.Flags.set("DCP.CompanyUID",v.UID);foreign.Flags.set("DCP.LeaseGeneration",v.LeaseGen);
		check(!R.guardHire(order,EntityRef(foreign)) && D.CompactCodec.pack(D.Data).Digest==digest && P.bound(v.UID).Troop==priorCaptain.Troop,"a different party with copied IDs and flags cannot borrow the captain through a weak-reference argument");
		::World.EntityManager.Parties=[foreign];::World.EntityManager.m.Mercenaries=::World.EntityManager.Parties;
		check(!R.guardHire(order,EntityRef(foreign)) && D.CompactCodec.pack(D.Data).Digest==digest,"a reused native registry ID does not authorize employment writes or an invented captain loss");
		::World.EntityManager.Parties=[p];::World.EntityManager.m.Mercenaries=::World.EntityManager.Parties;
		cfg.Player.Tile=oldTile;cfg.Player.Visible=false;p.Hidden=true;C.validate(D.Data);
	}
	// A reentrant native roster getter still cannot redirect the normalized
	// employment callback into replacement campaign data.
	f=fresh();v=f.V;p=f.Party;local employmentData=D.Data,replacedData=C.copy(D.Data),employmentDigest=D.CompactCodec.pack(D.Data).Digest,employmentTroops=p.Troops,employmentGet=p.getTroops;
	p.getTroops=function(){D.Data=replacedData;return employmentTroops;};
	local guardedOrder={m={TargetSettlement=cfg.Sites[0]},getController=function(){return p.Controller;}},guardedHire=wrap("scripts/ai/world/orders/mercenary_order","onExecute",::NativeFunctions["scripts/ai/world/orders/mercenary_order"].onExecute,guardedOrder);
	check(guardedHire(EntityRef(p),false) && D.Data==replacedData && D.CompactCodec.pack(employmentData).Digest==employmentDigest && D.CompactCodec.pack(replacedData).Digest==employmentDigest,"campaign replacement inside the native getter leaves both old and new saved captain data untouched");
	check(v.Captain.Status=="present" && P.bound(v.UID).Troop==f.People[0] && p.Troops==employmentTroops && p.Troops.len()==3,"reentrant employment refusal preserves the exact prior troop binding without a roster reset");
	p.getTroops=employmentGet;D.Data=employmentData;D.Runtime.unwrap=oldUnwrap;C.validate(D.Data);
	f=fresh();v=f.V;p=f.Party;
	// Exact F32 refresh and saved descriptor reacquisition keep the same person.
	f.People[0].Strength=19.125;check(R.sync(p) && v.Captain.Strength==0 && v.Captain.NativeStrength=="19.125" && P.bound(v.UID).Troop==f.People[0],"fractional native attrition refreshes the actual captain binding without rounding");
	check(v.HumanMilli==104125 && v.Cohort==null,"fractional captain strength remains inside the exact measured company envelope");
	C.validate(D.Data);local packed=D.CompactCodec.pack(D.Data),saveFlags=::flags();D.Mod.Serialization.flagSerialize("Company",packed,saveFlags);local saved=D.Persistence.read(saveFlags);
	D.Data=saved;v=L.resident(saved,v.UID);P.reacquire();
	check(P.bound(v.UID)!=null && P.bound(v.UID).Troop==f.People[0] && v.Captain.PersonUID==f.Person && v.Captain.NativeStrength=="19.125","compact save/load reacquires the exact fractional F32 captain descriptor");
	::TestDay=58;D.Data.Day=58;check(!R.retire(p) && p.Alive && v.Phase==L.Physical && f.People[0].Strength==19.125,"unrepresentable native captain stays physical instead of being healed by rotation");
	C.validate(D.Data);
	// A saved slot mismatch, a removed warm object and a stale owner each refuse.
	f=fresh();v=f.V;p=f.Party;P.reset();p.Troops[0].Variant++;
	check(P.ensure(p)==null && v.Captain.Status=="unknown" && P.bound(v.UID)==null && v.Captain.PersonUID==f.Person,"cold descriptor mismatch is Unknown, not a name search or silent replacement");
	f=fresh();v=f.V;p=f.Party;local replacement=clone p.Troops[0];p.Troops[0]=replacement;
	check(P.ensure(p)==null && v.Captain.Status=="unknown" && replacement.Name==v.Captain.Name,"warm removal cannot reacquire a different identically described object");
	f=fresh();v=f.V;p=f.Party;local data=D.Data,before=D.CompactCodec.pack(data).Digest,originalGet=p.getTroops;
	p.getTroops=function(){D.Data=C.copy(data);return this.Troops;};
	check(!P.remember(v,p,f.People[0]) && D.CompactCodec.pack(data).Digest==before,"campaign replacement inside native getter cannot mutate the captured old captain");
	p.getTroops=originalGet;D.Data=data;
	// Complete mixed-strength retreat preserves the escaping captain and exact sum.
	f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"retreat");terminate(f,1,"death");terminate(f,2,"death");p.Alive=false;
	check(R.resolveLoss(v.UID)=="rebuilding" && v.Humans==1 && v.HumanMilli==20000 && v.Captain.PersonUID==f.Person && v.Captain.Status=="present","complete retreat keeps the actual twenty-strength captain, never a thirty-five-strength cohort average");
	check(v.Cohort.len()==1 && v.Cohort[0]==20 && v.Captain.CohortAt==0 && v.Loot.Money==0,"retreat conserves the exact captain cohort and never duplicates native loot");C.validate(D.Data);
	f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");terminate(f,1,"retreat");terminate(f,2,"death");p.Alive=false;
	check(R.resolveLoss(v.UID)=="rebuilding" && v.Humans==1 && v.HumanMilli==35000 && v.Captain.PersonUID!=f.Person && v.Captain.Strength==35,"proven captain death promotes one existing thirty-five-strength retreat survivor");
	check(v.History[v.History.len()-2].Kind=="appointment" && v.History[v.History.len()-2].PreviousPersonUID==f.Person && P.plan(v,60).Troops.len()==1,"succession records the previous person and adds no actor");C.validate(D.Data);
	// Real extracted actor retreat/removal proves the weak dog itself escaped.
	// Averaging 2.75+5 across one survivor would heal it to 3.875 for free.
	f=fresh(true);v=f.V;p=f.Party;f.People[3].Strength=2.75;check(R.sync(p) && v.DogMilli==7750,"dog proof fixture accounts the actual fractional native dog before battle");
	R.beginCombat(p);terminate(f,0,"retreat");terminate(f,1,"death");terminate(f,2,"death");terminate(f,3,"retreat");terminate(f,4,"death");p.Alive=false;
	check(R.resolveLoss(v.UID)=="rebuilding" && v.Humans==1 && v.HumanMilli==20000 && v.Dogs==1 && v.DogMilli==2750,"exact dog retreat proof preserves 2.75 strength instead of averaging and healing to 3.875");C.validate(D.Data);
	f=fresh(true);v=f.V;p=f.Party;f.People[3].Strength=2.75;R.sync(p);R.beginCombat(p);
	terminate(f,0,"retreat");terminate(f,1,"death");terminate(f,2,"death");terminate(f,3,"retreat");
	// Disclosed missing-callback removal for the other dog is not a claim of
	// a native kill. Its unknown fate must not heal the proven escaping dog.
	p.Troops.clear();p.Alive=false;
	check(R.resolveLoss(v.UID)=="rebuilding" && v.Dogs==1 && v.DogMilli==2750,"a missing companion's dog proof never changes a known weak escape into an average");C.validate(D.Data);
	// A captain who leaves a company that wins is not dead or duplicated.
	f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"retreat");
	wrap("scripts/entity/world/party","onCombatWon",::NativeFunctions["scripts/entity/world/party"].onCombatWon,p)();
	check(v.Captain.PersonUID!=f.Person && v.Humans==2 && v.HumanMilli==85000 && p.Troops.len()==2 && P.bound(v.UID).Troop==f.People[1],"surviving native company promotes an existing man after its captain's actual escape");
	local escaped=false;foreach(row in v.History)if(row.PersonUID==f.Person && row.Kind=="loss" && row.Result=="escaped")escaped=true;
	check(escaped && !("950" in R.Proof),"the old captain is explicitly escaped and only this battle's proof is retired");C.validate(D.Data);
	// The actual player-battle finish never sends onCombatWon to a surviving
	// party. Execute that installed body through the registered production hook.
	local playerFinish=function(f,outcome="defeat",duringMeasure=null,ironman=false) {
		local owners=D.CompanyRuntime.Owners;D.CompanyRuntime=clone cfg.CompanyRuntime;
		local company=D.CompanyRuntime;company.Owners=owners;company.Battle=null;company.Finishing=null;
		local state=::World.State;state.m.PartiesInCombat=[f.Party];state.m.CombatStartTime<-1;state.m.CombatSeed<-1;
		if(outcome=="withdrawal") {
			// Do not inject a company outcome: the registered gatherBrothers
			// producer must translate the actual native result enum itself.
			::Const.Tactical<-{CombatResult={PlayerRetreated=3}};
			local retreated=[{onBeforeCombatResult=function(){}}];
			::Tactical.Entities<-{getAllInstancesAsArray=function(){return [];},getCombatResult=function(){return ::Const.Tactical.CombatResult.PlayerRetreated;}};
			::Tactical.getSurvivorRoster<-function(){return {getAll=function(){return [];}};};
			::Tactical.getCasualtyRoster<-function(){return {getAll=function(){return [];}};};
			::Tactical.getRetreatRoster<-function(){return {getAll=function(){return retreated;}};};
			::World.getPlayerRoster<-function(){return {getSize=function(){return 1;}};};
			D.Runtime.Battle<-null;D.Runtime.RosterDepth<-0;D.Runtime.rosterCall<-cfg.Runtime.rosterCall;D.Runtime.active<-cfg.Runtime.active;D.Runtime.battlefield<-cfg.Runtime.battlefield;D.Runtime.refresh<-function(){};
			local tactical={m={StrategicProperties={IsArenaMode=false},CombatResultRoster=[]},Tactical=::Tactical,World=::World,Const=::Const,isScenarioMode=function(){return false;},isKindOf=function(b,k){return false;},updateAchievement=function(a,b,c){}};
			wrap("scripts/states/tactical_state","initMap",function(){},tactical)();
			wrap("scripts/states/tactical_state","gatherBrothers",::NativeFunctions["scripts/states/tactical_state"].gatherBrothers,tactical)(false);
			check(company.Battle.Outcome=="withdrawal" && D.Data.Counters.withdrawals==1 && tactical.m.CombatResultRoster.len()==1,"actual registered/native gatherBrothers translates PlayerRetreated to withdrawal, never defeat");
		} else {company.capture();company.outcome(outcome,false);}
		state.World<-::World;state.Math<-{seedRandom=function(v){}};state.Time<-{setVirtualTime=function(v){},getRealTime=function(){return 1;}};
		state.logDebug<-function(s){};state.show<-function(){};state.showGameFinishScreen<-function(won){};
		::World.FactionManager.onCombatFinished<-function(){};local stats=::flags();
		::World.Statistics<-{getFlags=function(){return stats;}};
		::World.getPlayerRoster<-function(){return {getSize=function(){return 0;}};};::World.Assets.isIronman<-function(){return ironman;};
		local saved=null,saveCalls=0;D.Runtime.RosterDepth<-0;D.Runtime.refresh<-function(){};
		local save=wrap("scripts/states/world_state","saveCampaign",function(file,label=null){saved=C.copy(D.Data);saveCalls++;},state);
		state.autosave<-function(){save("controlled-ironman");};
		cfg.Player.Tile.IsOccupied<-true;cfg.Player.Tile.hasNextTile<-function(i){return false;};
		f.Party.onCombatWon<-function(){throw "native player finish must not call the world-autoresolve winner callback";};
		if(duringMeasure!=null) {
			local reads=0;
			f.Party.getTroops=function(){
				reads++;
				if(reads==2)duringMeasure(company);
				return this.Troops;
			};
		}
		wrap("scripts/states/world_state","onCombatFinished",::NativeFunctions["scripts/states/world_state"].onCombatFinished,state)();
		check(state.m.PartiesInCombat.len()==0 && (duringMeasure!=null || company.Battle==null) && company.Finishing==null,"actual native player cleanup and production company settlement finish once");
		check(saveCalls==(ironman ? 1 : 0),"actual native finish keeps the Ironman autosave decision");return saved;
	};
	foreach(outcome in ["victory","defeat","withdrawal"])foreach(kind in ["death","retreat"]) {
		f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,kind);local historyBefore=v.History.len();
		D.Companies.publish(D.Data.Companies,50,100);local previousReport=D.Data.Companies.Current,reportID=previousReport.ID;
		playerFinish(f,outcome);
		check(v.Captain.Status=="present" && v.Captain.PersonUID!=f.Person && P.bound(v.UID).Troop==f.People[1],"surviving player-battle company promotes its existing human after proved captain "+kind);
		local proved=false;foreach(row in v.History)if(row.PersonUID==f.Person && row.Kind=="loss" && row.Result==(kind=="death" ? "dead" : "escaped"))proved=true;
		check(proved && v.Humans==2 && v.HumanMilli==85000 && p.Troops.len()==2 && v.History.len()==historyBefore+2,"player finish conserves actual survivors and records only one proved loss/appointment for "+kind);
		check(!("950" in R.Proof),"accepted player-battle captain proof retires once");C.validate(D.Data);
		local profile=::CompanyProfile.getCompanyProfile(v.UID,D.Data.Companies.Current.ID);
		check(D.Data.Companies.Current.ID>reportID && D.Data.Companies.Previous==previousReport && profile.Captain.PersonUID==v.Captain.PersonUID && profile.History.len()==v.History.len(),"witnessed partial captain change publishes a new scoped profile while retaining the old dated report");
	}
	foreach(outcome in ["defeat","withdrawal"]) {
		f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");local autosaved=playerFinish(f,outcome,null,true),savedResident=L.resident(autosaved,v.UID);
		check(savedResident.Captain.Status=="present" && savedResident.Captain.PersonUID!=f.Person && savedResident.Humans==2 && savedResident.HumanMilli==85000,"native Ironman autosave inside original cleanup already retains the proved loss and existing-human successor after "+outcome);C.validate(autosaved);
	}
	foreach(mode in ["outcome","settled","battle"]) {
		f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");
		playerFinish(f,"defeat",function(company){if(mode=="outcome")company.Battle.Outcome=null;else if(mode=="settled")company.Battle.Settled=true;else company.Battle={Replacement=true};});
		check(v.Captain.PersonUID==f.Person && v.Captain.Status=="present" && v.Humans==3,"native getter cannot redirect a surviving captain proof after replacing its finishing "+mode);
	}
	// A refused ledger measurement cannot consume independently collected proof.
	f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");local refused=R.Proof["950"],exactTroops=clone p.Troops;
	p.Troops.clear();P.settleSurviving(refused,p);
	check(!refused.CaptainApplied && v.Captain.Status=="present","zero-count synchronization refusal leaves captain proof unapplied");
	p.Troops=exactTroops;f.People[1].Strength=100.0;P.settleSurviving(refused,p);
	check(!refused.CaptainApplied && v.Captain.Status=="present","oversized-strength synchronization refusal leaves captain proof unapplied");
	f.People[1].Strength=35.0;P.settleSurviving(refused,p);
	check(refused.CaptainApplied && v.Captain.PersonUID!=f.Person && v.HumanMilli==85000,"same current proof can settle once a genuine acceptable measurement exists");C.validate(D.Data);
	foreach(kind in ["death","retreat"]) {
		f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,kind);local proof=R.Proof["950"],historyBefore=v.History.len();
		f.People[1].Strength=100.0;
		wrap("scripts/entity/world/party","onCombatWon",::NativeFunctions["scripts/entity/world/party"].onCombatWon,p)();
		check("950" in R.Proof && R.Proof["950"]==proof && !proof.CaptainApplied && proof.CaptainRetry && v.History.len()==historyBefore,"native winner wrapper retains the exact refused captain proof for "+kind);
		check(!R.sync(p) && P.ensure(p)==null && v.Captain.Status=="present" && v.History.len()==historyBefore,"unsafe force cannot turn pending proved "+kind+" into an Unknown history row");
		rejects(function(){P.refreshForSave();},"an exact unresolved owned captain proof refuses serialization before its transient proof can be lost");
		f.People[1].Strength=35.0;check(R.sync(p) && proof.CaptainApplied && !("950" in R.Proof) && v.Captain.PersonUID!=f.Person,"ordinary safe synchronization retries the same owned proof before captain disappearance handling");
		local doneHistory=v.History.len(),donePerson=v.Captain.PersonUID;R.sync(p);P.refreshForSave();
		check(v.History.len()==doneHistory && v.Captain.PersonUID==donePerson && p.Troops.len()==2 && v.HumanMilli==85000,"accepted retry cannot duplicate history, people, survivor strength or proof effects");C.validate(D.Data);
	}
	// The save hook must make that refusal before native I/O and MSU markers.
	f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");f.People[1].Strength=100.0;P.settleSurviving(R.Proof["950"],p);
	local ioCalls=0;D.Runtime.RosterDepth<-0;D.Runtime.refresh<-function(){};
	local nativeSave=wrap("scripts/states/world_state","saveCampaign",function(file,label=null){ioCalls++;},{});
	rejects(function(){nativeSave("owned-test");},"registered outer save preflight refuses a valid but unsettled proof");
	check(ioCalls==0 && !::MSU.Serialization.IsSaving && !::MSU.Serialization.IsLoading,"refused proof never enters native I/O or leaks MSU serialization markers");
	// A stale proof is no authority to block another owner or the next battle.
	f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");f.People[1].Strength=100.0;local stalePending=R.Proof["950"];
	P.settleSurviving(stalePending,p);stalePending.Generation++;P.refreshForSave();
	check(!stalePending.CaptainApplied && v.Captain.Status=="unknown","a stale pending lease cannot apply fate or block the current owner's save refresh");
	f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");f.People[1].Strength=100.0;stalePending=R.Proof["950"];P.settleSurviving(stalePending,p);R.beginCombat(p);
	local nextProof=R.Proof["950"];P.settleSurviving(stalePending,p);P.refreshForSave();
	check(nextProof!=stalePending && nextProof.Events.len()==0 && !stalePending.CaptainApplied && !nextProof.CaptainApplied && v.Captain.Status=="unknown","a new actual combat capture retires the old transient scope without replaying its proof into the next fight");
	check(P.ensure(null)==null,"a missing party remains a conservative captain refusal");
	// No event is not evidence of death or escape, and an outcome-less finish
	// cannot spend an otherwise real actor proof as an observed result.
	foreach(withProof in [false,true]) {
		f=fresh();v=f.V;p=f.Party;R.beginCombat(p);
		if(withProof)terminate(f,0,"death");else p.Troops.remove(0);
		playerFinish(f,withProof ? null : "defeat");R.sync(p);
		check(v.Captain.PersonUID==f.Person && v.Captain.Status=="unknown" && v.Humans==2 && v.HumanMilli==85000,"missing captain event or missing battle outcome remains Unknown without succession");C.validate(D.Data);
	}
	f=fresh(true);v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");terminate(f,1,"death");terminate(f,2,"death");playerFinish(f);
	check(v.Captain.PersonUID==f.Person && v.Captain.Status=="dead" && v.Humans==0 && v.Dogs==2 && p.Troops.len()==2,"positive captain death is retained in an alive dog-only lease without inventing a human successor");C.validate(D.Data);
	foreach(mode in ["person","generation","party-flags","data","proof-row","proof-table","events","event-kind","module"]) {
		f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,"death");local proof=R.Proof["950"],oldData=D.Data,oldGet=p.getTroops,oldFlags=p.Flags,mutated=false;
		p.getTroops=function(){
			if(!mutated){mutated=true;
				if(mode=="person")proof.CaptainPersonUID++;
				else if(mode=="generation")proof.Generation++;
				else if(mode=="party-flags")this.Flags=::flags();
				else if(mode=="data")D.Data=C.copy(oldData);
				else if(mode=="proof-row")R.Proof["950"]={Replacement=true};
				else if(mode=="proof-table")R.Proof={["950"]={Replacement=true}};
				else if(mode=="events")proof.Events=[];
				else if(mode=="event-kind")proof.Events[0].Kind="retreat";
				else if(mode=="module")D.CaptainRuntime={Replacement=true};
			}
			return this.Troops;
		};
		P.settleSurviving(proof,p);
		check(mutated && !proof.CaptainApplied && v.Captain.Status=="present" && v.Humans==3,"survivor settlement refuses native-getter owner/proof replacement before any saved effect: "+mode);
		p.getTroops=oldGet;p.Flags=oldFlags;D.Data=oldData;D.CaptainRuntime=P;
	}
	foreach(kind in ["death","retreat"]) {
		f=fresh();v=f.V;p=f.Party;R.beginCombat(p);terminate(f,0,kind);p.Troops.clear();p.Alive=false;
		check(R.resolveLoss(v.UID)=="unknown" && v.Phase==L.Unknown && v.Captain.PersonUID==f.Person && v.Captain.Status==(kind=="death" ? "dead" : "escaped"),"partial company proof keeps Unknown while retaining the captain's separately proven "+kind);
		check(v.FateDay==null && D.Data.Living.NextPerson==16,"partial proof invents neither company destruction nor a replacement captain");C.validate(D.Data);
	}
	f=fresh();v=f.V;p=f.Party;R.beginCombat(p);p.Troops.clear();p.Alive=false;
	check(R.resolveLoss(v.UID)=="unknown" && v.Captain.Status=="unknown" && v.FateDay==null,"missing captain proof never asserts death or escape");C.validate(D.Data);
	// The native quota manager can run before the asset-owned daily ledger.
	// Use the actual production manager posthook, not a fabricated history row.
	local recoveries=function(row) {local count=0;foreach(entry in row.History)if(entry.Kind=="recovery")count++;return count;};
	f=fresh();v=f.V;p=f.Party;v.Treasury=1000;R.beginCombat(p);
	for(local i=0;i<f.People.len();i++)terminate(f,i,"retreat");p.Alive=false;
	check(R.resolveLoss(v.UID)=="rebuilding" && v.RebuildUntil==57 && recoveries(v)==0,"a proved complete retreat starts rebuilding without claiming recovery");
	::TestDay=56;D.Data.Day=56;R.advance(56);
	check(v.Phase==L.Rebuilding && !L.canRepresent(D.Data,v,56,cfg.Place) && recoveries(v)==0,"quota adoption cannot shorten the genuine rebuilding period");
	::TestDay=57;D.Data.Day=57;
	check(L.canRepresent(D.Data,v,57,cfg.Place) && D.Data.Living.Cursor==56,"a due rebuilding company is eligible while the daily cursor is still yesterday");
	local recoveryBefore=D.CompactCodec.pack(D.Data).Digest,failedParty=cfg.MakeParty(951,cfg.Sites[0].Tile),failedTroops=clone failedParty.Troops;
	failedParty.FailStrength=true;::World.EntityManager.Parties.push(failedParty);
	local failedScope=R.beginBirth(::World.EntityManager,{});R.noteBirth(failedParty);
	rejects(function(){R.after(failedScope);},"a native strength failure during due recovery adoption remains an explicit failure");
	check(D.CompactCodec.pack(D.Data).Digest==recoveryBefore && v.Phase==L.Rebuilding && v.PartyID==0 && recoveries(v)==0,"failed native adoption restores the prior captain, history, report record, allocator and rebuilding clock exactly");
	local sameTroops=failedParty.Troops.len()==failedTroops.len();for(local i=0;i<failedTroops.len() && sameTroops;i++)sameTroops=failedParty.Troops[i]==failedTroops[i];
	check(sameTroops && failedParty.Name=="Native company" && failedParty.Banner=="banner_16" && failedParty.Loot.Money==600 && !failedParty.Flags.has("DCP.CompanyUID") && P.bound(v.UID)==null,"failed recovery adoption restores the original native roster, identity, loot and unbound flags");C.validate(D.Data);
	local recoveredParty=cfg.MakeParty(952,cfg.Sites[0].Tile);::World.EntityManager.Parties.push(recoveredParty);
	local recoveredScope=R.beginBirth(::World.EntityManager,{});R.noteBirth(recoveredParty);R.after(recoveredScope);
	check(v.Phase==L.Physical && v.PartyID==952 && D.Data.Living.Cursor==57 && recoveries(v)==1,"manager-first successful quota adoption records the real recovery exactly once");
	check(v.Humans==3 && v.HumanMilli==105000 && recoveredParty.Troops.len()==3 && R.measure(recoveredParty).HumanMilli==105000 && v.Captain.PersonUID==f.Person,"successful recovery rematerializes the exact existing survivors and captain, without free heads or healing");
	local recovered=v.History[v.History.len()-1];
	check(recovered.Kind=="recovery" && recovered.Day==57 && recovered.Provenance=="reported" && recovered.Result=="returned_to_work" && recovered.PersonUID==f.Person,"the newly leased recovery retains its actual date, bounded provenance and current captain");
	D.Companies.publish(D.Data.Companies,57,100);local recoveredProfile=::CompanyProfile.getCompanyProfile(v.UID,D.Data.Companies.Current.ID);
	check(recoveredProfile!=null && recoveries(recoveredProfile)==1 && recoveredProfile.History[recoveredProfile.History.len()-1].Day==57,"the ordinary public report carries the recovery required by a history-aware consumer");
	R.after(recoveredScope);::TestDay=58;D.Data.Day=58;R.advance(58);
	check(recoveries(v)==1 && v.Captain.PersonUID==f.Person,"repeated manager and daily callbacks cannot duplicate a committed recovery");C.validate(D.Data);
	// The opposite native callback order must retain the existing daily result.
	f=fresh();v=f.V;p=f.Party;v.Treasury=1000;R.beginCombat(p);
	for(local i=0;i<f.People.len();i++)terminate(f,i,"retreat");p.Alive=false;R.resolveLoss(v.UID);
	// Select a declared local-assignment draw for this ordering control: a
	// genuine Road assignment would correctly refuse the following lease.
	for(local i=0;i<64 && K.chooseAssignment(D.Data,v)!="watch";i++)v.AssignSeq++;
	check(K.chooseAssignment(D.Data,v)=="watch","asset-first control has a bounded genuine local-work draw");
	::TestDay=57;D.Data.Day=57;R.advance(57);
	check(v.Phase!=L.Rebuilding && recoveries(v)==1,"asset-first daily advancement records recovery through its original owner");
	local afterDaily=cfg.MakeParty(953,cfg.Sites[0].Tile);::World.EntityManager.Parties.push(afterDaily);
	local afterDailyScope=R.beginBirth(::World.EntityManager,{});R.noteBirth(afterDaily);R.after(afterDailyScope);
	check(v.Phase==L.Physical && recoveries(v)==1 && v.Captain.PersonUID==f.Person,"later native adoption never duplicates an already recorded daily recovery");C.validate(D.Data);
	// Four declared host leases exercise the public cap and privacy boundary;
	// this is not an additional-party feature or native quota acceptance.
	::TestDay=50;D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},17);L.open(D.Data);D.Data.Day=50;D.Data.Living.Cursor=50;R.reset();D.CompanyRuntime.Owners={};
	local eligible={};for(local i=0;i<4;i++)eligible[D.Data.Living.Slots[i].tostring()]<-true;
	foreach(k,row in D.Data.Living.Residents){row.LastDay=50;row.LastPlace=cfg.Place;if(!(k in eligible))L.markUnknown(D.Data,row.UID,50);}
	::World.EntityManager.Parties=[];::World.EntityManager.m.Mercenaries=::World.EntityManager.Parties;cfg.Player.Visible=false;
	local publicParties=[];
	for(local i=0;i<4;i++) {
		local party=cfg.MakeParty(980+i,cfg.Sites[0].Tile);::World.EntityManager.Parties.push(party);
		local scope=R.beginBirth(::World.EntityManager,{});R.noteBirth(party);check(R.adopt(party,scope),"public-contact fixture leases one existing bounded host party");R.BirthScope=null;publicParties.push(party);
	}
	::World.State.isInLoadingScreen<-function(){return false;};::World.State.getCombatStartTime<-function(){return 0;};::World.State.m.CombatProperties<-null;
	cfg.Player.isAlive<-function(){return true;};cfg.Player.Visible=true;
	foreach(party in publicParties){party.Hidden=false;party.isAlliedWithPlayer=function(){return true;};}
	local sourceDigest=D.CompactCodec.pack(D.Data).Digest,contacts=::CompanyProfile.getObservedContacts();
	check(contacts!=null && contacts.Contacts.len()==3 && contacts.Contacts[0].CompanyUID<contacts.Contacts[1].CompanyUID && contacts.Contacts[1].CompanyUID<contacts.Contacts[2].CompanyUID,"current observed contacts are deterministic, sorted and capped at three");
	foreach(row in contacts.Contacts)check(row.len()==5 && !("NativeStrength" in row) && !("TroopID" in row),"contact DTO reveals no native descriptor, strength, roster or assignment");
	local firstName=contacts.Contacts[0].Name;contacts.Contacts[0].Name="Changed detached contact";
	check(::CompanyProfile.getObservedContacts().Contacts[0].Name==firstName && D.CompactCodec.pack(D.Data).Digest==sourceDigest,"observed contact reads are detached and never progress or rename saved people");
	local hidden=publicParties[0],getTroops=hidden.getTroops;hidden.Hidden=true;hidden.getTroops=function(){throw "hidden roster must not be read";};
	check(::CompanyProfile.getObservedContacts()!=null,"hidden companies are excluded before private roster reads");hidden.getTroops=getTroops;hidden.Hidden=false;
	local originalFlags=hidden.Flags,reads=0;hidden.getTroops=function(){reads++;if(reads==2)this.Flags=::flags();return this.Troops;};
	check(::CompanyProfile.getObservedContacts()==null,"a native binding changed in the second read invalidates the entire contact snapshot");hidden.getTroops=getTroops;hidden.Flags=originalFlags;
	local originalData=D.Data,uid=hidden.Flags.get("DCP.CompanyUID"),resident=L.resident(D.Data,uid),captain=resident.Captain;
	hidden.getTroops=function(){resident.Captain=C.copy(captain);return this.Troops;};
	check(::CompanyProfile.getObservedContacts()==null,"replacing the captain object during a getter invalidates the contact snapshot");hidden.getTroops=getTroops;resident.Captain=captain;
	D.Loading=true;check(::CompanyProfile.getObservedContacts()==null,"public captain contacts refuse while loading");D.Loading=false;
	check(D.CompactCodec.pack(originalData).Digest==sourceDigest,"all refused contact reads leave saved campaign state untouched");

};
