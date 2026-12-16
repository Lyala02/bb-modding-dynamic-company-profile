// Production Character wrappers and lease proof around installed native actor bodies.
// Declared host objects are offline evidence, never native-game acceptance.
return function(check,rejects,wrap) {
	local D=::DynamicCompanyProfile,L=D.Living,R=D.LivingRuntime;
	local old={World=::World,Const=::Const,Data=D.Data,Ready=D.Ready,Loading=D.Loading,Epoch=D.Epoch,Proof=R.Proof,Owners=D.CompanyRuntime.Owners,Battle=D.CharacterRuntime.Battle};
	::Const={FatalityType={None=0},EntityType={Mercenary=1,MercenaryRanged=2,Wardog=3},PlayerBanners=[]};
	for(local i=1;i<=16;i++)::Const.PlayerBanners.push("banner_"+(i<10 ? "0" : "")+i);
	foreach(mode in ["kill","retreat","stale-dead","stale-troop","noop","throws-before","throws-after","data","epoch","flags","proof","lease","party-flags","actor-troop","actor-party","reentrant","duplicate","callback-proof","callback-data"]) {
		D.Data=D.Core.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);D.Data.Day=40;D.Ready=true;D.Loading=false;D.Epoch++;D.CharacterRuntime.Battle=null;R.Proof={};D.CompanyRuntime.Owners={};
		::World={Flags=flags(),Assets={getName=function(){return "Player Company";},getBanner=function(){return "banner_01";}},State={},getTime=function(){return {Days=40};}};
		L.open(D.Data);local uid=D.Data.Rivals.Charters.pale_sashes.UID;L.beginLease(D.Data,uid,44,40,0);
		local pflags=flags(),v=L.resident(D.Data,uid);pflags.set("IsMercenaries",true);pflags.set("DCP.CompanyUID",uid);pflags.set("DCP.Charter","pale_sashes");pflags.set("DCP.LeaseGeneration",v.LeaseGen);
		local party={Flags=pflags,Troops=[],getTroops=function(){return this.Troops;},isNull=function(){return false;},isAlive=function(){return true;},getID=function(){return 44;},getFlags=function(){return this.Flags;},removeTroop=function(t){local i=this.Troops.find(t);if(i!=null)this.Troops.remove(i);}};
		local troop={ID=1,Strength=20,Party=party};party.Troops.push(troop);
		::World.getEntityByID<-function(id){return id==44 ? party:null;};D.CompanyRuntime.Owners[uid.tostring()]<-pflags;R.beginCombat(party);
		local prior=R.Proof["44"],actor={m={WorldTroop=troop,IsAlive=mode!="stale-dead",IsDying=false,IsMiniboss=false,IsTurnDone=false,Items=null,Skills={onDeath=function(f){}}},
			getID=function(){return 999;},getType=function(){return 1;},isAlive=function(){return this.m.IsAlive;},getWorldTroop=function(){return this.m.WorldTroop;},isPlayerControlled=function(){return false;},
			Const={FatalityType={None=0},Tactical={CombatResult={EnemyDestroyed=1,EnemyRetreated=2}}},
			Tactical={State={isScenarioMode=function(){return true;},isFleeing=function(){return true;},isAutoRetreat=function(){return false;}},Entities={setLastCombatResult=function(r){}}},
			isReallyKilled=function(f){return true;},logDebug=function(s){},getName=function(){return "Native body fixture";},isPlacedOnMap=function(){return false;},findTileToSpawnCorpse=function(k){return null;},isHiddenToPlayer=function(){return true;},
			onDeath=function(k,s,t,f){},die=function(){this.m.IsDying=true;},onAfterDeath=function(t){}};
		if(mode=="stale-dead" || mode=="stale-troop"){party.Troops.clear();party.Troops.push({ID=1,Strength=20,Party=party});}
		local calls=0,entry=null,method=mode=="retreat" ? "retreat":"kill";
		local perform=function(self) {
			calls++;if(mode=="noop")return 71;if(mode=="throws-before")throw "fixture native failure";
			if(mode=="reentrant" && calls==1)entry(null,null,0,true);
			if(method=="retreat")::NativeFunctions["scripts/entity/tactical/actor"].retreat.call(self);
			else ::NativeFunctions["scripts/entity/tactical/actor"].kill.call(self,null,null,0,true);
			if(mode=="data")D.Data=D.Core.copy(D.Data);
			if(mode=="epoch")D.Epoch++;
			if(mode=="flags")::World.Flags=flags();
			if(mode=="proof")R.beginCombat(party);
			if(mode=="lease")pflags.set("DCP.LeaseGeneration",v.LeaseGen+1);
			if(mode=="party-flags")party.Flags=flags();
			if(mode=="actor-troop")self.m.WorldTroop={Party=party};
			if(mode=="actor-party")troop.Party={};
			if(mode=="callback-proof" || mode=="callback-data")self.getID=function(){if(mode=="callback-proof")R.beginCombat(party);else D.Data=D.Core.copy(D.Data);return 999;};
			if(mode=="throws-after")throw "fixture native failure after removal";
			return 71;
		};
		local original=method=="retreat" ? function(){return perform(this);} : function(killer=null,skill=null,fatality=0,silent=false){return perform(this);};
		entry=wrap("scripts/entity/tactical/actor",method,original,actor);
		local invoke=function(){return method=="retreat" ? entry() : entry(null,null,0,true);};
		if(mode=="throws-before" || mode=="throws-after")rejects(invoke,"Actor proof leaves native exception visible "+mode);
		else check(invoke()==71,"Actor proof preserves native return "+mode);
		if(mode=="duplicate")invoke();
		local expected=["kill","retreat","duplicate"].find(mode)!=null ? 1:0,actual=prior.Deaths+prior.Retreats;
		local current="44" in R.Proof ? R.Proof["44"]:null;
		check(actual==expected && prior.Pending.len()==0 && (current==null || current==prior || current.Deaths+current.Retreats==0),"Actor proof credits only exact completed current native operation "+mode);
		if(mode=="retreat")check(prior.Retreats==1 && prior.Deaths==0 && actor.m.IsDying,"Actual native retreat's final dying flag does not turn a survivor into a death");
	}
	::World=old.World;::Const=old.Const;D.Data=old.Data;D.Ready=old.Ready;D.Loading=old.Loading;D.Epoch=old.Epoch;R.Proof=old.Proof;D.CompanyRuntime.Owners=old.Owners;D.CharacterRuntime.Battle=old.Battle;
};
