local D=::DynamicCompanyProfile;
D.CharacterRuntime <- {
	Battle=null, Depth=0,
	reset=function(){this.Battle=null;this.Depth=0;},
	regular=function(bro) {
		local R=::DynamicCompanyProfile.Runtime,actor=R.unwrap(bro);
		if(actor==null)return false;
		try {
			if(!actor.isAlive() || actor.isGuest() || !actor.isPlayerControlled())return false;
			if("Const" in getroottable() && "EntityType" in ::Const && "Wardog" in ::Const.EntityType && actor.getType()==::Const.EntityType.Wardog)return false;
			foreach(member in ::World.getPlayerRoster().getAll())if(R.unwrap(member)==actor)return true;
		}catch(e){}
		return false;
	},
	family=function(actor) {
		local name=null;
		try {name=::DynamicCompanyProfile.LivingDefs.typeName(actor.getType());}catch(e){return null;}
		return name==null ? null : ::DynamicCompanyProfile.LivingDefs.familyOf(name);
	},
	positiveXP=function(actor) {
		local xp=0;try {xp=actor.getXPValue();}catch(e){return 0;}
		if((typeof xp!="integer" && typeof xp!="float") || !(xp>0) || xp>100000)return 0;
		// Native champions can have fractional XP. Only eligibility is used here.
		return ::Math.max(1,xp.tointeger());
	},
	summoned=function(actor) {
		try {if(actor.isSummoned())return true;}catch(e){}
		try {if(actor.isResurrected())return true;}catch(e){}
		try {local flags=actor.getFlags();if(flags.has("IsRaised") || flags.has("Summoned"))return true;}catch(e){}
		return false;
	},
	begin=function(token) {
		local D=::DynamicCompanyProfile;
		this.Battle={Token=token,Epoch=D.Epoch,Flags=::World.Flags,Data=D.Data,Hostiles=[],Original={},Kills=[],Deaths=0,Regular=false,Seen={},Pending={},Overflow=false};
	},
	current=function(battle) {
		local D=::DynamicCompanyProfile;
		return battle!=null && this.Battle==battle && D.Ready && !D.Loading && D.Data==battle.Data && D.Epoch==battle.Epoch && ::World.Flags==battle.Flags;
	},
	hostile=function(actor) {
		actor=::DynamicCompanyProfile.Runtime.unwrap(actor);
		local battle=this.Battle;if(!this.current(battle) || actor==null)return;
		try {if(actor.isPlayerControlled() || actor.isAlliedWithPlayer())return;}catch(e){return;}
		local row={Family=this.family(actor),XP=this.positiveXP(actor),Summon=this.summoned(actor)};
		local id=0;try {id=actor.getID();}catch(e){}
		if(!this.current(battle))return;
		if(typeof id=="integer" && id>0) {
			local key=id.tostring();if(key in battle.Original)return;
			if(battle.Hostiles.len()>=64){battle.Overflow=true;return;}
			battle.Original[key]<-{Actor=actor,Family=row.Family,XP=row.XP,Summon=row.Summon};
		}
		if(battle.Hostiles.len()>=64){battle.Overflow=true;return;}
		battle.Hostiles.push(row);
	},
	pendingKill=function(battle, key, proof=null) {
		if(proof==null) {
			if(key in battle.Seen)return false;
			if(key in battle.Pending){battle.Pending[key].Ambiguous=true;return false;}
			return true;
		}
		return !proof.Ambiguous && key in battle.Pending && battle.Pending[key]==proof && !(key in battle.Seen);
	},
	captureKill=function(actor,killer) {
		actor=::DynamicCompanyProfile.Runtime.unwrap(actor);
		local battle=this.Battle;if(!this.current(battle) || actor==null)return null;
		local id=0;try {id=actor.getID();}catch(e){return null;}
		if(typeof id!="integer" || id<=0)return null;
		local key=id.tostring();if(!this.current(battle) || !(key in battle.Original) || !this.pendingKill(battle, key))return null;
		local original=battle.Original[key];if(original.Actor!=actor || original.XP<=0 || original.Summon || this.summoned(actor))return null;
		local troop=null,party=null;
		try {
			if(!actor.isAlive() || actor.isPlayerControlled() || actor.isAlliedWithPlayer())return null;
			troop=actor.m.WorldTroop;
			if(troop!=null) {
				party=::DynamicCompanyProfile.Runtime.unwrap(troop.Party);
				if(party==null || party.getTroops().find(troop)==null)return null;
			}
		}catch(e){return null;}
		local P=::DynamicCompanyProfile.Passives,ctx=P.context(),regular=ctx!=null && ctx.Data==battle.Data && P.actor(ctx,killer);
		try {if(!actor.isAlive() || actor.m.WorldTroop!=troop || troop!=null && (::DynamicCompanyProfile.Runtime.unwrap(troop.Party)!=party || party.getTroops().find(troop)==null))return null;}catch(e){return null;}
		if(!this.current(battle) || !this.pendingKill(battle, key))return null;
		local proof={Battle=battle,Actor=actor,ID=id,Key=key,Original=original,Regular=regular,Troop=troop,Party=party,Ambiguous=false};
		battle.Pending[key]<-proof;return proof;
	},
	discardKill=function(proof) {
		if(proof!=null && proof.Key in proof.Battle.Pending && proof.Battle.Pending[proof.Key]==proof)delete proof.Battle.Pending[proof.Key];
	},
	commitKill=function(proof) {
		if(proof==null)return false;
		local battle=proof.Battle,key=proof.Key,admit=false;
		try {
			if(this.current(battle) && this.pendingKill(battle, key, proof) && battle.Original[key]==proof.Original &&
				proof.Actor.getID()==proof.ID && !proof.Actor.isAlive() && proof.Actor.m.WorldTroop==proof.Troop &&
				(proof.Troop==null || ::DynamicCompanyProfile.Runtime.unwrap(proof.Troop.Party)==proof.Party && proof.Party.getTroops().find(proof.Troop)==null))
				admit=this.current(battle) && this.pendingKill(battle, key, proof);
		}catch(e){}
		this.discardKill(proof);if(!admit)return false;
		if(battle.Kills.len()>=64){battle.Overflow=true;return false;}
		battle.Seen[key]<-true;if(proof.Regular)battle.Regular=true;
		battle.Kills.push({Family=proof.Original.Family,Actor=proof.ID,XP=proof.Original.XP,Summon=false,Regular=proof.Regular,Repeat=false});return true;
	},
	death=function() {if(this.current(this.Battle) && this.Battle.Deaths<64)this.Battle.Deaths++;},
	commit=function(data,outcome,arena) {
		local battle=this.Battle;
		if(!this.current(battle) || data!=battle.Data) {
			if(this.Battle==battle)this.Battle=null;
			return false;
		}
		this.Battle=null;
		if(battle.Overflow) {
			::logWarning("DCP: family qualification refused because the battle exceeded its bounded observer capacity.");
			return false;
		}
		return ::DynamicCompanyProfile.Character.recordBattle(data,{Token=battle.Token,Day=data.Day,Arena=arena,Outcome=outcome,
			Deaths=battle.Deaths,Regular=battle.Regular,Hostiles=battle.Hostiles,Kills=battle.Kills});
	}
};
D.MH.hook("scripts/entity/tactical/player",function(q) {
	q.getDailyCost = @(__original) function() {
		local value=__original();
		local P=::DynamicCompanyProfile.Passives,ctx=P.context();
		if(ctx==null || !P.actor(ctx,this))return value;
		local pct=::DynamicCompanyProfile.Character.wagePercent(ctx.Data);
		return pct==0 ? value : value*(1.0+pct/100.0);
	};
	q.getDailyFood = @(__original) function() {
		local value=__original();
		local P=::DynamicCompanyProfile.Passives,ctx=P.context();
		if(ctx==null || !P.actor(ctx,this))return value;
		local pct=::DynamicCompanyProfile.Character.foodPercent(ctx.Data);
		return pct==0 ? value : value*(1.0+pct/100.0);
	};
});
D.MH.hook("scripts/entity/tactical/actor",function(q) {
	q.getBravery = @(__original) function() {
		local value=__original(),D=::DynamicCompanyProfile,R=D.CharacterRuntime,P=D.Passives,ctx=P.context(),battle=R.Battle;
		if(ctx==null || !R.current(battle) || battle.Overflow || !P.actor(ctx,this) || !R.current(battle))return value;
		local dominant=D.Character.majority(battle.Hostiles);
		local penalty=D.Character.resolvePenalty(ctx.Data,dominant);
		return penalty==0 ? value : (value>penalty ? value-penalty : 0);
	};
	q.onDamageReceived = @(__original) function(attacker,skill,hitInfo) {
		local D=::DynamicCompanyProfile,depth=D.CharacterRuntime.Depth==null ? 0 : D.CharacterRuntime.Depth;
		local P=D.Passives,ctx=P.context();
		if(depth==0 && ctx!=null && hitInfo!=null) {
			local family=null;try {family=D.CharacterRuntime.family(this);}catch(e){family=null;}
			local hostile=false;try {hostile=!this.isPlayerControlled() && !this.isAlliedWithPlayer();}catch(e){}
			local pct=hostile && P.actor(ctx,attacker) ? D.Character.damagePercent(ctx.Data,family) : 0;
			// DamageDirect is an armor-bypass fraction, not a damage amount.
			if(pct>0 && "DamageRegular" in hitInfo){hitInfo.DamageRegular*=1.0+pct/100.0;if("DamageArmor" in hitInfo)hitInfo.DamageArmor*=1.0+pct/100.0;}
		}
		local epoch=D.Epoch;D.CharacterRuntime.Depth<-depth+1;
		try {local result=__original(attacker,skill,hitInfo);if(D.Epoch==epoch)D.CharacterRuntime.Depth<-depth;return result;}
		catch(e){if(D.Epoch==epoch)D.CharacterRuntime.Depth<-depth;throw e;}
	};
	q.retreat = @(__original) function() {
		local D=::DynamicCompanyProfile,proof=null;
		try {proof=D.LivingRuntime.captureActorProof(this,"retreat");}catch(e){}
		local result=null;
		try {result=__original();}
		catch(e){try {D.LivingRuntime.discardActorProof(proof);}catch(ignored){}throw e;}
		try {D.LivingRuntime.commitActorProof(proof,"retreat");}catch(e){}
		return result;
	};
	q.kill = @(__original) function(_killer=null,_skill=null,_fatalityType=::Const.FatalityType.None,_silent=false) {
		local D=::DynamicCompanyProfile,proof=null,killProof=null;
		try {proof=D.LivingRuntime.captureActorProof(this,"death");}catch(e){}
		try {killProof=D.CharacterRuntime.captureKill(this,_killer);}catch(e){}
		local result=null;
		try {result=__original(_killer,_skill,_fatalityType,_silent);}
		catch(e){
			try {D.LivingRuntime.discardActorProof(proof);}catch(ignored){}
			D.CharacterRuntime.discardKill(killProof);throw e;
		}
		try {D.LivingRuntime.commitActorProof(proof,"death");}catch(e){}
		try {D.CharacterRuntime.commitKill(killProof);}catch(e){}
		return result;
	};
});
