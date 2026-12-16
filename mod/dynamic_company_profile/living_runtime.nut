// Borrow exact ordinary native-manager births. Never create an additional party.
local D=::DynamicCompanyProfile;
D.LivingRuntime <- {
	Proof={}, BirthScope=null, WorldScope=null, Retiring=null, RetireDay=0, RetirePlace=0, RetireData=null, RetireEpoch=0, RetireFlags=null, Retired=false,
	reset=function(){this.Proof={};this.BirthScope=null;this.WorldScope=null;this.Retiring=null;this.RetireDay=0;this.RetirePlace=0;this.RetireData=null;this.RetireEpoch=0;this.RetireFlags=null;this.Retired=false;if("CaptainRuntime" in ::DynamicCompanyProfile)::DynamicCompanyProfile.CaptainRuntime.reset();},
	current=function(epoch,flags,data) {local D=::DynamicCompanyProfile;return D.Runtime.current(epoch,flags) && D.Data==data;},
	leased=function(party) {
		local D=::DynamicCompanyProfile,p=D.Runtime.unwrap(party);
		if(!D.Ready || D.Loading || D.Data==null || !D.Data.Living.Opened || p==null || !D.CompanyRuntime.live(p))return null;
		local flags=p.getFlags(),uid=flags.get("DCP.CompanyUID");if(typeof uid!="integer")return null;
		local v=D.Living.resident(D.Data,uid),key=uid.tostring();
		if(v==null || v.Phase!=D.Living.Physical || v.PartyID!=p.getID() || !flags.get("IsMercenaries") || flags.get("DCP.LeaseGeneration")!=v.LeaseGen)return null;
		if(v.Charter!="" && flags.get("DCP.Charter")!=v.Charter)return null;
		if(!(key in D.CompanyRuntime.Owners) || D.CompanyRuntime.Owners[key]!=flags)return null;
		local r=D.Data.Companies.Records[key];return r.Owner=="dcp_living" && r.Status=="active" && r.NativeID==p.getID() ? uid : null;
	},
	lossBinding=function(party,flags,uid) {
		local D=::DynamicCompanyProfile,R=this,runtime=D.Runtime,owner=runtime.owner();
		if(owner==null || typeof uid!="integer" || uid<=1)return null;
		local data=owner.Data,resident=D.Living.resident(data,uid),key=uid.tostring();
		if(resident==null || resident.Phase!=D.Living.Physical || !(key in data.Companies.Records))return null;
		local companies=data.Companies,record=companies.Records[key],companyRuntime=D.CompanyRuntime,owners=companyRuntime.Owners;
		local id=resident.PartyID,generation=resident.LeaseGen,charter=resident.Charter;
		local partyKey=id.tostring(),proofs=this.Proof,proof=partyKey in proofs ? proofs[partyKey] : null;
		local battle=companyRuntime.Battle,finishing=companyRuntime.Finishing;
		local owns=function(){return runtime.owns(owner) && D.LivingRuntime==R && D.CompanyRuntime==companyRuntime
			&& companyRuntime.Battle==battle && companyRuntime.Finishing==finishing && R.Proof==proofs && (partyKey in proofs ? proofs[partyKey] : null)==proof
			&& companyRuntime.Owners==owners && key in owners && owners[key]==flags && data.Companies==companies
			&& key in companies.Records && companies.Records[key]==record && record.Owner=="dcp_living" && record.Status=="active" && record.NativeID==id
			&& D.Living.resident(data,uid)==resident && resident.Phase==D.Living.Physical
			&& resident.PartyID==id && resident.LeaseGen==generation && resident.Charter==charter;};
		local current=function(){
			if(!owns())return false;
			// The native loss path may already have removed this party from the registry.
			local registered=runtime.unwrap(::World.getEntityByID(id));
			return (registered==null || registered==party) && party.getID()==id && party.getFlags()==flags
				&& flags.get("DCP.CompanyUID")==uid && flags.get("DCP.LeaseGeneration")==generation && flags.get("IsMercenaries")
				&& (charter=="" || flags.get("DCP.Charter")==charter) && owns();
		};
		return current() ? {Party=party,Flags=flags,Current=current} : null;
	},
	isDog=function(actor) {try {return actor!=null && actor.getType()==::Const.EntityType.Wardog;}catch(e){return false;}},
	milli=function(strength) {
		if(typeof strength=="integer" && strength>0)return strength>400 ? 400000 : strength*1000;
		if(typeof strength=="float" && strength>0){local n=(strength*1000.0).tointeger();return n<0 ? 0 : n>400000 ? 400000 : n;}
		return 0;
	},
	measure=function(party) {
		local humans=0,dogs=0,humanMilli=0,dogMilli=0,others=0;
		foreach(t in party.getTroops()) {
			if(t.ID==::Const.EntityType.Wardog){dogs++;dogMilli+=this.milli(t.Strength);}
			else if(t.ID==::Const.EntityType.Mercenary || t.ID==::Const.EntityType.MercenaryRanged){humans++;humanMilli+=this.milli(t.Strength);}
			else others++;
		}
		return {Humans=humans,Dogs=dogs,HumanMilli=humanMilli,DogMilli=dogMilli,Others=others};
	},
	beginCombat=function(party) {
		local D=::DynamicCompanyProfile,p=D.Runtime.unwrap(party),uid=this.leased(p);if(uid==null)return;
		local m=this.measure(p),v=D.Living.resident(D.Data,uid);if(m.Others>0 || m.Humans>24 || m.Dogs>4)return;
		local captainTroop=D.CaptainRuntime.ensure(p);
		this.Proof[p.getID().tostring()]<-{UID=uid,Generation=v.LeaseGen,Party=p,Flags=p.getFlags(),Epoch=D.Epoch,WorldFlags=::World.Flags,Data=D.Data,
			Before=m.Humans,DogBefore=m.Dogs,Deaths=0,Retreats=0,DogDeaths=0,DogRetreats=0,Actors={},Pending={},Events=[],CaptainTroop=captainTroop,CaptainPersonUID=captainTroop==null ? null : v.Captain.PersonUID,CaptainApplied=false};
	},
	captureActorProof=function(actor,kind=null) {
		try {
			local D=::DynamicCompanyProfile,data=D.Data,epoch=D.Epoch,worldFlags=::World.Flags,a=D.Runtime.unwrap(actor);if(a==null || !a.isAlive() || (kind!=null && kind!="death" && kind!="retreat"))return null;
			local troop=a.getWorldTroop(),p=troop==null ? null : D.Runtime.unwrap(troop.Party),uid=this.leased(p);if(uid==null || p.getTroops().find(troop)==null)return null;
			local id=p.getID().tostring(),actorID=a.getID(),key=actorID.tostring();if(typeof actorID!="integer" || actorID<=0 || !(id in this.Proof))return null;
			local proof=this.Proof[id],v=D.Living.resident(D.Data,uid);
			if(proof.UID!=uid || proof.Generation!=v.LeaseGen || proof.Party!=p || proof.Flags!=p.getFlags() || !this.current(epoch,worldFlags,data) || !this.current(proof.Epoch,proof.WorldFlags,proof.Data) || key in proof.Actors)return null;
			if(key in proof.Pending){proof.Pending[key].Ambiguous=true;return null;}
			local context={Actor=a,ActorID=actorID,ActorKey=key,Troop=troop,Party=p,PartyKey=id,Proof=proof,UID=uid,Kind=kind,Dog=this.isDog(a),Done=false,Ambiguous=false};
			proof.Pending[key]<-context;return context;
		}catch(e){return null;}
	},
	discardActorProof=function(context) {
		if(context==null || context.Done)return;
		context.Done=true;local pending=context.Proof.Pending;
		if(context.ActorKey in pending && pending[context.ActorKey]==context)delete pending[context.ActorKey];
	},
	commitActorProof=function(context,kind) {
		if(context==null || context.Done)return false;
		this.discardActorProof(context);
		try {
			local D=::DynamicCompanyProfile,proof=context.Proof;
			if(context.Ambiguous || (kind!="death" && kind!="retreat") || (context.Kind!=null && context.Kind!=kind) || !this.current(proof.Epoch,proof.WorldFlags,proof.Data))return false;
			if(context.Actor.getID()!=context.ActorID || context.Actor.isAlive() || context.Actor.getWorldTroop()!=context.Troop || D.Runtime.unwrap(context.Troop.Party)!=context.Party || context.Party.getTroops().find(context.Troop)!=null)return false;
			local uid=this.leased(context.Party),flags=context.Party.getFlags(),resident=D.Living.resident(D.Data,context.UID);
			// Native getters and other wrappers may re-enter. Recheck the exact
			// original proof after every extensible read, then write only it.
			if(uid!=context.UID || flags!=proof.Flags || resident==null || resident.LeaseGen!=proof.Generation || !(context.PartyKey in this.Proof) || this.Proof[context.PartyKey]!=proof || !this.current(proof.Epoch,proof.WorldFlags,proof.Data) || context.ActorKey in proof.Actors)return false;
			proof.Actors[context.ActorKey]<-kind;
			if(context.Dog){if(kind=="retreat")proof.DogRetreats++;else proof.DogDeaths++;}else if(kind=="retreat")proof.Retreats++;else proof.Deaths++;
			D.CaptainRuntime.noteProof(proof,context.Troop,kind,context.Dog);
			return true;
		}catch(e){return false;}
	},
	noteActor=function(party,kind,dog=false,actorID=null) {
		local D=::DynamicCompanyProfile,p=D.Runtime.unwrap(party),uid=this.leased(p);
		if(uid==null || typeof actorID!="integer" || actorID<=0 || (kind!="death" && kind!="retreat"))return;
		local id=p.getID().tostring();if(!(id in this.Proof))return;
		local proof=this.Proof[id],v=D.Living.resident(D.Data,uid),key=actorID.tostring();
		if(proof.UID!=uid || proof.Generation!=v.LeaseGen || proof.Party!=p || proof.Flags!=p.getFlags() || !this.current(proof.Epoch,proof.WorldFlags,proof.Data) || key in proof.Actors)return;
		proof.Actors[key]<-kind;if(dog){if(kind=="retreat")proof.DogRetreats++;else proof.DogDeaths++;}else if(kind=="retreat")proof.Retreats++;else proof.Deaths++;
	},
	finishCombat=function() {this.Proof={};},
	currentWorldManager=function(manager) {
		try {
			local D=::DynamicCompanyProfile,p=D.Runtime.unwrap(manager),state=D.Runtime.unwrap(::World.State);
			return p!=null && state!=null && p==D.Runtime.unwrap(::World.Combat) && p==D.Runtime.unwrap(state.m.Combat);
		}catch(e){return false;}
	},
	beginWorldTick=function(manager,combat) {
		local D=::DynamicCompanyProfile;
		if(this.WorldScope!=null){this.WorldScope.Ambiguous=true;return null;}
		try {
			manager=D.Runtime.unwrap(manager);
			if(!D.Ready || D.Loading || ::Tactical.isActive() || !this.currentWorldManager(manager) || manager.m.Combats.find(combat)==null || combat.IsResolved)return null;
			local scope={Epoch=D.Epoch,Flags=::World.Flags,Data=D.Data,Manager=manager,Combat=combat,Parties={},Ambiguous=false};
			foreach(side in combat.Factions)foreach(raw in side) {
				local p=D.Runtime.unwrap(raw),uid=this.leased(p);if(uid==null || p.getCombatID()!=combat.ID)continue;
				local v=D.Living.resident(D.Data,uid),troops=clone p.getTroops();
				foreach(t in troops)if(combat.Combatants.find(t)==null)return null;
				scope.Parties[p.getID().tostring()]<-{UID=uid,Generation=v.LeaseGen,Party=p,Flags=p.getFlags(),Troops=troops};
			}
			this.WorldScope=scope;return scope;
		}catch(e){return null;}
	},
	worldAnnihilated=function(v) {
		local D=::DynamicCompanyProfile,scope=this.WorldScope,id=v.PartyID.tostring();
		if(scope==null || scope.Ambiguous || !(id in scope.Parties) || !this.current(scope.Epoch,scope.Flags,scope.Data) || !this.currentWorldManager(scope.Manager) || scope.Manager.m.Combats.find(scope.Combat)==null)return false;
		local p=scope.Parties[id];
		if(p.UID!=v.UID || p.Generation!=v.LeaseGen || p.Party.getFlags()!=p.Flags || p.Party.getTroops().len()!=0 || p.Troops.len()==0)return false;
		foreach(t in p.Troops)if(t.Strength>0 || scope.Combat.Combatants.find(t)!=null)return false;
		return true;
	},
	resolveLoss=function(uid,binding=null) {
		local D=::DynamicCompanyProfile,R=this,runtime=D.Runtime,data=D.Data,epoch=D.Epoch,worldFlags=::World.Flags,v=D.Living.resident(D.Data,uid);
		if(binding!=null && !binding.Current())return null;
		if(this.Retiring==uid)return this.quietRelease(uid) ? "retired" : null;if(v==null || v.Phase!=D.Living.Physical)return null;
		local partyID=v.PartyID,generation=v.LeaseGen,id=partyID.tostring(),proofs=this.Proof,proof=id in proofs ? proofs[id] : null;
		local current=function(){return (binding==null || binding.Current()) && ::DynamicCompanyProfile==D && D.Runtime==runtime && D.LivingRuntime==R
			&& R.current(epoch,worldFlags,data) && R.Proof==proofs && (id in proofs ? proofs[id] : null)==proof
			&& D.Living.resident(data,uid)==v && v.Phase==D.Living.Physical && v.PartyID==partyID && v.LeaseGen==generation;};
		local day=runtime.day(),kind="unknown",survivors=0;if(!current())return null;
		local nativeAnnihilation=this.worldAnnihilated(v);
		local proofCurrent=proof!=null && proof.UID==uid && proof.Generation==generation && (binding==null || (proof.Party==binding.Party && proof.Flags==binding.Flags))
			&& proof.Party.getID()==partyID && proof.Party.getFlags()==proof.Flags && this.current(proof.Epoch,proof.WorldFlags,proof.Data);
		if(!current())return null;
		if(nativeAnnihilation)kind="annihilated";
		else if(proofCurrent) {
			if(proof.Before>0 && proof.Deaths+proof.Retreats==proof.Before){kind=proof.Retreats>0 ? "retreated" : "annihilated";survivors=proof.Retreats;}
			else if(proof.Before==0 && proof.Deaths==0 && proof.Retreats==0 && proof.DogBefore>0 && proof.DogDeaths==proof.DogBefore && proof.DogRetreats==0)kind="annihilated";
		}
		local exact=kind=="retreated" ? D.CaptainRuntime.coveredRetreat(v,proof) : null;
		if(kind=="retreated" && proof!=null && "Events" in proof && proof.Events.len()>0 && exact==null)kind="unknown";
		if(!current())return null;
		if(id in proofs)delete proofs[id];
		if(data.Day<day)data.Day=day;
		if(proofCurrent && "Events" in proof && "CaptainPersonUID" in proof && v.Captain!=null && v.Captain.PersonUID==proof.CaptainPersonUID && v.Captain.Status=="present") {
			local event=null;foreach(ev in proof.Events)if(ev.Captain)event=ev;
			if(event!=null && ((event.Kind=="death" && kind!="retreated") || (event.Kind=="retreat" && kind=="unknown")))
				D.Captains.lose(data,v,day,event.Kind=="death" ? "dead" : "escaped","observed");
		}
		local result=D.Living.applyProof(D.Data,uid,day,kind,survivors,exact==null ? null : exact.Human);
		if(result=="rebuilding") {
			local left=D.Living.resident(D.Data,uid),dogs=proof==null ? 0 : proof.DogRetreats;if(dogs>left.Dogs)dogs=left.Dogs;
			if(exact!=null && exact.Dog!=null){left.DogMilli=dogs==0 ? 0 : exact.Dog;left.Dogs=dogs;}
			else {left.DogMilli=D.Living.scaleCount(left.DogMilli,left.Dogs,dogs);left.Dogs=dogs;}
		}
		D.CaptainRuntime.settleResolved(D.Data,v,day,proof,result);
		return result;
	},
	unseen=function(party) {
		try {local D=::DynamicCompanyProfile,player=D.Runtime.unwrap(::World.State.getPlayer());
			return player!=null && party.isAlive() && !party.isInCombat() && party.isHiddenToPlayer() && !player.isAbleToSee(party) && party.getTile().getDistanceTo(player.getTile())>=18 && party.getController().getKnownOpponents().len()==0;
		}catch(e){return false;}
	},
	referenceSafe=function(party) {
		try {local D=::DynamicCompanyProfile,state=D.Runtime.unwrap(::World.State);
			if(state.m.IsStartingCombat || state.m.CurrentActionState!=null || state.m.PartiesInCombat.len()!=0 || ::World.Contracts.getActiveContract()!=null)return false;
			foreach(field in ["AutoAttack","AutoEnterLocation","EscortedEntity","LastEntityHovered"])if(D.Runtime.unwrap(state.m[field])==party)return false;
			foreach(rawFaction in ::World.FactionManager.getFactions()) {
				local faction=D.Runtime.unwrap(rawFaction);if(faction==null)continue;
				foreach(raw in faction.getUnits()) {
					local unit=D.Runtime.unwrap(raw);if(unit==null || unit==party || !unit.isAlive() || unit.isLocation())continue;
					foreach(opponent in unit.getController().getKnownOpponents()) {
						local target=null;try {target=opponent.Entity;}catch(e){return false;}
						if(D.Runtime.unwrap(target)==party)return false;
					}
					foreach(order in unit.getController().getOrders()) {
						local o=D.Runtime.unwrap(order);if(o==null)return false;
						foreach(field in ["Target","TargetEntity","TargetParty","Entity","EscortTarget","TargetUnit"]) {
							local target=null;try {target=o.m[field];}catch(e){continue;}
							if(D.Runtime.unwrap(target)==party)return false;
						}
					}
				}
			}
			return true;
		}catch(e){return false;}
	},
	settlement=function(party) {
		try {foreach(raw in ::World.EntityManager.getSettlements()) {local s=::DynamicCompanyProfile.Runtime.unwrap(raw);
			if(s!=null && s.isAlive() && !s.isIsolated() && s.isAlliedWithPlayer() && s.isAlliedWith(party) && s.getTile().ID==party.getTile().ID)return s;
		}}catch(e){}
		return null;
	},
	placeKey=function(tile) {
		local C=::DynamicCompanyProfile.Core,x=tile.SquareCoords.X,y=tile.SquareCoords.Y;
		C.integer(x,0,32767);C.integer(y,0,32767);
		// Native tile.ID is a transient handle that changes after a real reload.
		// Square coordinates are campaign geography; reserve zero for unknown.
		return 1+x+y*32768;
	},
	places=function() {
		local D=::DynamicCompanyProfile,out=[];
		try {foreach(raw in ::World.EntityManager.getSettlements()) {local s=D.Runtime.unwrap(raw);if(s==null || !s.isAlive() || s.isIsolated())continue;
			local t=s.getTile();out.push({ID=this.placeKey(t),X=t.SquareCoords.X,Y=t.SquareCoords.Y});}
		}catch(e){return null;}
		out.sort(function(a,b){return a.ID-b.ID;});return out;
	},
	advance=function(day) {local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,data=D.Data,places=this.places();if(!this.current(epoch,flags,data) || places==null || places.len()==0)return false;return D.Living.tick(data,day,places);},
	placeOf=function(party) {try {return this.placeKey(party.getTile());}catch(e){return 0;}},
	loot=function(party) {
		local out={Inventory=[]},loot=party.getLoot(),inventory=party.getInventory();if(typeof inventory!="array" || inventory.len()>16)return null;
		foreach(field in ["Money","ArmorParts","Medicine","Ammo"]) {local n=loot[field];if(typeof n!="integer" || n<0 || n>20000)return null;out[field]<-n;}
		foreach(path in inventory) {if(typeof path!="string" || path.len()==0 || path.len()>96)return null;
			foreach(ch in path)if(!((ch>=97 && ch<=122)||(ch>=48 && ch<=57)||ch==95||ch==47))return null;out.Inventory.push(path);}
		return out;
	},
	writeLoot=function(party,loot) {foreach(field in ["Money","ArmorParts","Medicine","Ammo"])party.getLoot()[field]=loot[field];party.getInventory().clear();foreach(path in loot.Inventory)party.getInventory().push(path);},
	sync=function(party) {
		local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,data=D.Data,uid=this.leased(party);if(uid==null || party.isInCombat())return false;
		if(!D.CaptainRuntime.retrySurviving(party) || !this.current(epoch,flags,data))return false;
		local m=this.measure(party),day=D.Runtime.day();if(m.Others>0 || (m.Humans>0 && m.HumanMilli==0) || (m.Dogs>0 && m.DogMilli==0))return false;
		if(!this.current(epoch,flags,data))return false;
		if(D.Data.Day<day)D.Data.Day=day;
		if(m.Humans==0 && m.Dogs==0){D.Living.markUnknown(D.Data,uid,day);return false;}
		local ok=D.Living.syncDown(D.Data,uid,day,m.Humans,m.Dogs,m.HumanMilli,m.DogMilli),v=D.Living.resident(D.Data,uid);
		if(ok)D.CaptainRuntime.reconcile(party);
		if(v!=null && v.Phase>=D.Living.Destroyed){party.getFlags().remove("DCP.CompanyUID");party.getFlags().remove("DCP.Charter");party.getFlags().remove("DCP.LeaseGeneration");}
		return ok;
	},
	role=function(v,index,room) {
		local D=::DynamicCompanyProfile,weights=D.LivingDefs.focus(v.Focus).Roles,roll=(v.UID*37+index*29)%(weights.front+weights.pole+weights.ranged);
		local group=roll<weights.front ? 0 : roll<weights.front+weights.pole ? 1 : 2;
		if(v.Charter!="" && v.Tier>0) {local candidates=[];foreach(role,count in D.Rivals.design(v.Charter).Roles)if(!D.RivalContent.Roles[role].Dog)candidates.push(role);
			candidates.sort();local name=candidates[index%candidates.len()],def=D.RivalContent.Roles[name];
			if(def.Strength*1000<=room && def.Strength<=(v.Tier==1 ? 40 : 60))return {Script=D.RivalContent.path(name),Strength=def.Strength,Row=def.Row,ID=def.Base=="mercenary_ranged" ? ::Const.EntityType.MercenaryRanged : ::Const.EntityType.Mercenary};}
		local tier=v.Tier;while(tier>0 && (20+tier*15)*1000>room)tier--;if((20+tier*15)*1000>room)return null;
		return {Script=D.VentureRuntime.path(group,tier),Strength=20+tier*15,Row=group==0 ? 0 : 1,ID=group==2 ? ::Const.EntityType.MercenaryRanged : ::Const.EntityType.Mercenary};
	},
	roster=function(v,day) {return ::DynamicCompanyProfile.CaptainRuntime.plan(v,day);},
	makeTroop=function(party,def) {local t=clone ::Const.World.Spawn.Unit;t.ID=def.ID;t.Variant="Variant" in def ? def.Variant : 0;t.Strength=def.Strength;t.Row=def.Row;t.Name="Name" in def && def.Name!=null ? def.Name : "";t.Script=def.Script;t.Party=::WeakTableRef(party);t.Faction=party.getFaction();return t;},
	beginBirth=function(manager,before) {
		local D=::DynamicCompanyProfile;if(this.BirthScope!=null){this.BirthScope.Ambiguous=true;return null;}
		local scope={Manager=D.Runtime.unwrap(manager),Before=before,Born=[],Epoch=D.Epoch,Flags=::World.Flags,Data=D.Data,Ambiguous=false};this.BirthScope=scope;return scope;
	},
	noteBirth=function(party) {if(this.BirthScope!=null){local p=::DynamicCompanyProfile.Runtime.unwrap(party);this.BirthScope.Born.push({Party=p,Place=this.placeOf(p)});}},
	birthSite=function(scope,party) {
		// onInit may run before the engine applies spawn coordinates. The exact
		// source-owned post-birth offset is stronger provenance than that early tile.
		try {local found=null,pos=party.getPos();foreach(raw in ::World.EntityManager.getSettlements()) {
			local s=::DynamicCompanyProfile.Runtime.unwrap(raw);
			if(s==null || !s.isAlive() || s.isIsolated() || !s.isAlliedWithPlayer() || !s.isAlliedWith(party))continue;
			local t=s.getTile(),worldPos=s.getPos();if(pos.X!=worldPos.X-50 || pos.Y!=worldPos.Y-50 || party.getTile().getDistanceTo(t)>2)continue;
			if(found!=null)return null;found=s;
		}return found;
		}catch(e){return null;}
	},
	identityFree=function(v,party) {
		local D=::DynamicCompanyProfile,key=D.Living.nameKey(v.Name);
		if(key==D.Living.nameKey(::World.Assets.getName()))return false;
		foreach(raw in ::World.EntityManager.getMercenaries()){local p=D.Runtime.unwrap(raw);if(p!=null && p!=party && p.isAlive() && D.Living.nameKey(p.getName())==key)return false;}
		return true;
	},
	adopt=function(party,scope) {
		local D=::DynamicCompanyProfile,p=D.Runtime.unwrap(party),epoch=D.Epoch,flags=::World.Flags,data=D.Data;
		if(scope==null || scope.Ambiguous || scope.Born.len()!=1 || scope.Born[0].Party!=p || !this.current(scope.Epoch,scope.Flags,scope.Data) || scope.Manager!=D.Runtime.unwrap(::World.EntityManager))return false;
		if(!D.Data.Living.Opened || !D.CompanyRuntime.live(p) || !p.getFlags().get("IsMercenaries") || p.getFlags().has("DCP.CompanyUID") || p.getID() in scope.Before)return false;
		if(!this.unseen(p) || !this.referenceSafe(p))return false;local site=this.birthSite(scope,p);if(site==null)return false;
		local day=D.Runtime.day(),place=this.placeKey(site.getTile()),uid=D.Living.choose(D.Data,day,place);if(uid==null)return false;
		local v=D.Living.resident(D.Data,uid),plan=this.roster(v,day),nativeLoot=this.loot(p);if(plan==null || nativeLoot==null || !this.identityFree(v,p))return false;
		local originalTroops=clone p.getTroops(),originalName=p.getName(),originalBanner=p.getBanner(),owners=D.CompanyRuntime.Owners,ownerKey=uid.tostring(),oldOwner=uid.tostring() in D.CompanyRuntime.Owners ? D.CompanyRuntime.Owners[uid.tostring()] : null,old=D.Core.copy(v),oldRecord=D.Core.copy(D.Data.Companies.Records[uid.tostring()]),oldCharter=v.Charter=="" ? null : D.Core.copy(D.Data.Rivals.Charters[v.Charter]),prepared=[];foreach(def in plan.Troops)prepared.push(this.makeTroop(p,def));
		local carried=v.Loot==null ? D.Core.copy(nativeLoot) : D.Core.copy(v.Loot);
		if(v.Loot==null) {local nativeForce=this.measure(p),den=nativeForce.HumanMilli+nativeForce.DogMilli,num=plan.HumanMilli+plan.DogMilli;
			if(den>0 && num<den)foreach(field in ["Money","ArmorParts","Medicine","Ammo"])carried[field]=(carried[field]*num)/den;}
		if(!this.current(epoch,flags,data) || !D.Living.beginLease(data,uid,p.getID(),day,place))return false;
		try {p.getFlags().set("DCP.CompanyUID",uid);p.getFlags().set("DCP.LeaseGeneration",v.LeaseGen);if(v.Charter!="")p.getFlags().set("DCP.Charter",v.Charter);
			p.getTroops().clear();foreach(t in prepared)p.getTroops().push(t);p.updateStrength();this.writeLoot(p,carried);p.setName(v.Name);p.getSprite("banner").setBrush(v.Banner);
			if(!this.current(epoch,flags,data))throw "DCP campaign changed during lease";
			v.HumanMilli=plan.HumanMilli;v.DogMilli=plan.DogMilli;v.Loot=carried;
			owners[ownerKey]<-p.getFlags();
			if(v.Captain!=null && v.Captain.Status=="present" && !D.CaptainRuntime.bindPlan(v,p,prepared,plan))throw "DCP captain troop was not bound";
			D.Living.mirror(D.Data,v,true);return true;
		}catch(e) {if(!this.current(epoch,flags,data))throw e;
			D.CaptainRuntime.forget(uid);
			if(D.CompanyRuntime.Owners==owners && ownerKey in owners && owners[ownerKey]==p.getFlags()){if(oldOwner==null)delete owners[ownerKey];else owners[ownerKey]=oldOwner;}
			p.getTroops().clear();foreach(t in originalTroops)p.getTroops().push(t);p.updateStrength();this.writeLoot(p,nativeLoot);p.setName(originalName);p.getSprite("banner").setBrush(originalBanner);
			p.getFlags().remove("DCP.CompanyUID");p.getFlags().remove("DCP.Charter");p.getFlags().remove("DCP.LeaseGeneration");foreach(k,value in old)v[k]=value;
			D.Data.Companies.Records[uid.tostring()]=oldRecord;if(oldCharter!=null)D.Data.Rivals.Charters[v.Charter]=oldCharter;throw e;}
	},
	quietRelease=function(uid) {
		local D=::DynamicCompanyProfile;if(!this.current(this.RetireEpoch,this.RetireFlags,this.RetireData))return false;
		local v=D.Living.resident(D.Data,uid);if(v==null || v.Phase!=D.Living.Physical)return false;
		local day=this.RetireDay;if(D.Data.Day<day)D.Data.Day=day;local ok=D.Living.endLease(D.Data,uid,day,this.RetirePlace);this.Retiring=null;this.Retired=ok;return ok;
	},
	retire=function(party) {
		local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,data=D.Data,uid=this.leased(party);if(uid==null || !this.unseen(party) || this.settlement(party)==null || !this.referenceSafe(party))return false;
		if(!this.current(epoch,flags,data))return false;
		local day=D.Runtime.day(),v=D.Living.resident(D.Data,uid);if(v.LeaseSince==null || day<v.LeaseSince+7)return false;
		if(!this.sync(party) || this.leased(party)!=uid)return false;local carried=this.loot(party);if(carried==null)return false;
		// A surviving wardog is still a native mercenary troop. Keep its exact
		// lease until paid employment supplies humans; abstract work needs men.
		if(v.Humans==0 || D.CaptainRuntime.plan(v,day,true)==null)return false;
		if(!this.current(epoch,flags,data))return false;
		v.Loot=carried;local place=this.placeOf(party);this.Retiring=uid;this.RetireDay=day;this.RetirePlace=place;this.RetireData=data;this.RetireEpoch=epoch;this.RetireFlags=flags;this.Retired=false;
		try {party.fadeOutAndDie();}catch(e){this.Retiring=null;throw e;}
		if(this.Retired){this.Retiring=null;return true;}
		if(!this.current(epoch,flags,data) || party.isAlive()){this.Retiring=null;return false;}
		local ok=D.Living.endLease(D.Data,uid,day,place);this.Retiring=null;return ok;
	},
	hireOne=function(party,uid,def,dog) {
		local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,data=D.Data,v=D.Living.resident(D.Data,uid),old=D.Core.copy(v),oldRecord=D.Core.copy(D.Data.Companies.Records[uid.tostring()]),t=this.makeTroop(party,def),troops=party.getTroops(),count=troops.len(),day=D.Runtime.day();
		if(!this.current(epoch,flags,data))return false;
		if(!D.Living.grant(D.Data,uid,day,dog ? 0 : 1,dog ? 1 : 0,dog ? 0 : def.Strength*1000,dog ? def.Strength*1000 : 0))return false;
		try {troops.push(t);party.updateStrength();if(!this.current(epoch,flags,data))throw "DCP campaign changed during replacement";D.CaptainRuntime.reconcile(party);return true;}
		catch(e) {if(!this.current(epoch,flags,data))throw e;
			if(troops.len()==count+1 && troops[count]==t)troops.pop();else throw "DCP ambiguous replacement mutation";
			party.updateStrength();foreach(k,value in old)v[k]=value;D.Data.Companies.Records[uid.tostring()]=oldRecord;throw e;}
	},
	guardHire=function(order,party) {
		local D=::DynamicCompanyProfile;party=D.Runtime.unwrap(party);
		local uid=this.leased(party);if(uid==null)return false;
		local target=null;try {target=D.Runtime.unwrap(order.m.TargetSettlement);}catch(e){}
		if(target==null || !target.isAlive()){order.getController().popOrder();return true;}
		if(target.getTile().ID!=party.getTile().ID) {local move=::new("scripts/ai/world/orders/move_order");move.setDestination(target.getTile());order.getController().addOrderInFront(move);return true;}
		if(!this.unseen(party) || !this.referenceSafe(party) || this.settlement(party)!=target || !this.sync(party) || this.leased(party)!=uid){order.getController().popOrder();return true;}
		local v=D.Living.resident(D.Data,uid),day=D.Runtime.day(),added=0,epoch=D.Epoch,worldFlags=::World.Flags,data=D.Data;party.setOrders("Getting Hired");party.setFaction(D.RivalRuntime.faction(target));
		if(!this.current(epoch,worldFlags,data))throw "DCP campaign changed during employment";
		party.updatePlayerRelation();if(!this.current(epoch,worldFlags,data))throw "DCP campaign changed during relations";
		while(added<2) {local room=D.Living.envelope(day)*1000-v.HumanMilli-v.DogMilli,def=this.role(v,v.Humans,room);if(def==null || !this.hireOne(party,uid,def,false))break;added++;}
		if(added==0 && v.Dogs<D.Living.maxDogs(v))this.hireOne(party,uid,{Script=v.Charter=="cinder_hounds" ? D.RivalContent.path("cinder_dog") : "scripts/entity/tactical/wardog",Strength=5,Row=0,ID=::Const.EntityType.Wardog},true);
		order.getController().popOrder();return true;
	},
	account=function(seen) {
		local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,data=D.Data;if(!D.Ready || data==null || !data.Living.Opened)return;
		foreach(k,v in data.Living.Residents) {if(!this.current(epoch,flags,data))return;if(v.Phase>=D.Living.Destroyed)continue;seen[k]<-true;if(v.Phase!=D.Living.Physical)continue;
			local p=D.Runtime.unwrap(::World.getEntityByID(v.PartyID)),uid=this.leased(p);
			local dead=p!=null && !p.isAlive() ? this.lossBinding(p,p.getFlags(),v.UID) : null;
			if(!this.current(epoch,flags,data))return;
			if(uid==v.UID){this.sync(p);if(!this.current(epoch,flags,data))return;D.CompanyRuntime.observe(p,data.Companies.Records[k]);}
			else if(dead!=null)this.resolveLoss(v.UID,dead);
			else {
				// Completed engine removal or a displaced/reused binding proves
				// absence, never death. Keep this identity and slot reserved.
				local day=D.Runtime.day();if(data.Day<day)data.Day=day;
				D.Living.markUnknown(data,v.UID,day);
			}
		}
	},
	after=function(scope) {
		local D=::DynamicCompanyProfile;if(this.BirthScope==scope)this.BirthScope=null;if(scope==null || !this.current(scope.Epoch,scope.Flags,scope.Data) || D.Data==null || !D.Data.Living.Opened)return;
		local epoch=D.Epoch,flags=::World.Flags,data=D.Data,alive=[];foreach(raw in ::World.EntityManager.getMercenaries()){local p=D.Runtime.unwrap(raw);if(p!=null && p.isAlive() && p.getFlags().get("IsMercenaries"))alive.push(p);}
		local target=::World.FactionManager.isCivilWar() ? 3 : 2;
		if(scope!=null && !scope.Ambiguous && alive.len()<=target && scope.Born.len()==1) {local candidate=scope.Born[0].Party,found=0;foreach(p in alive)if(p==candidate)found++;if(found==1 && this.current(epoch,flags,data))this.adopt(candidate,scope);}
		foreach(p in alive)if(this.current(epoch,flags,data) && this.leased(p)!=null)this.retire(p);
		if(this.current(epoch,flags,data))this.advance(D.Runtime.day());
	}
};
D.MH.hook("scripts/ai/world/orders/mercenary_order",function(q) {
	q.onExecute = @(__original) function(entity,changed) {if(::DynamicCompanyProfile.LivingRuntime.guardHire(this,entity))return true;return __original(entity,changed);};
});
