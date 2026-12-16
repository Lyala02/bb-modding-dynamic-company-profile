// Native admission seam. A captain is one existing human world troop.
// Saved identity is the person UID. Reacquisition uses the troop's index plus
// ID, variant, strength, row, name and script. A mismatch refuses. It never
// selects another troop by name and never invents a replacement.
// Strength on the serialized troop is an F32. Nine significant digits preserve
// that descriptor without adding floats to the save payload. Only an exact
// natural role may be rematerialized; fractional troops keep their native lease.
local D=::DynamicCompanyProfile;
D.CaptainRuntime <- {
	Bindings={},
	reset=function(){this.Bindings={};},
	natural=function(script) {
		local D=::DynamicCompanyProfile,prefix="scripts/entity/tactical/humans/dcp_";
		if(typeof script!="string" || script.len()<=prefix.len() || script.slice(0,prefix.len())!=prefix)return null;
		local rest=script.slice(prefix.len());
		if(rest.len()>=8 && rest.slice(0,8)=="venture_") {
			local body=rest.slice(8),tier=body.slice(body.len()-1).tointeger();
			if(body!="front_"+tier && body!="support_"+tier && body!="ranged_"+tier)return null;
			if(tier<0 || tier>2)return null;
			return 20+tier*15;
		}
		if(rest.len()<7 || rest.slice(0,6)!="rival_")return null;
		local role=rest.slice(6);
		if(!(role in D.RivalContent.Roles) || D.RivalContent.Roles[role].Dog)return null;
		return D.RivalContent.Roles[role].Strength;
	},
	human=function(troop) {
		return troop!=null && (troop.ID==::Const.EntityType.Mercenary || troop.ID==::Const.EntityType.MercenaryRanged);
	},
	native=function(value) {
		if((typeof value!="integer" && typeof value!="float") || value<=0 || value>400 || value!=value)return null;
		return format("%.9g",value.tofloat());
	},
	nativeValue=function(text) {
		if(typeof text!="string" || text.len()<1 || text.len()>16)return null;
		foreach(ch in text)if(!((ch>=48 && ch<=57) || ch==46 || ch==101 || ch==45 || ch==43))return null;
		local value=null;try {value=text.tofloat();}catch(e){return null;}
		return this.native(value)==text ? value : null;
	},
	units=function(value) {
		if(typeof value=="integer" && value>0 && value<=400)return value;
		if(typeof value=="float" && value>0) {
			local whole=value.tointeger();
			if(whole>=1 && whole<=400 && value==whole.tofloat())return whole;
		}
		return 0;
	},
	bound=function(uid) {
		local key=uid.tostring();return key in this.Bindings ? this.Bindings[key] : null;
	},
	forget=function(uid) {local key=uid.tostring();if(key in this.Bindings)delete this.Bindings[key];},
	clear=function(v) {
		// The party object is gone. Keep the saved troop descriptor so the next
		// lease can repeat that same captain script, row and strength.
		if(v!=null && v.Captain!=null)v.Captain.Index=-1;
		if(v!=null)this.forget(v.UID);
	},
	descriptor=function(troop,cap) {
		local strength=this.native(troop.Strength);
		return strength!=null && strength==cap.NativeStrength && troop.ID==cap.TroopID && troop.Variant==cap.Variant && this.units(troop.Strength)==cap.Strength
			&& troop.Row==cap.TroopRow && troop.Name==cap.TroopName && troop.Script==cap.Script;
	},
	owner=function(party) {
		local D=::DynamicCompanyProfile,R=D.LivingRuntime,runtime=D.Runtime,data=D.Data,epoch=D.Epoch,flags=::World.Flags;
		local uid=R.leased(party);if(uid==null)return null;
		local v=D.Living.resident(data,uid),pf=party.getFlags();
		if(v==null || v.Captain==null)return null;
		local c={Root=D,Module=this,Captains=D.Captains,CompanyRuntime=D.CompanyRuntime,Owners=D.CompanyRuntime.Owners,Runtime=runtime,LivingRuntime=R,Data=data,Living=data.Living,Epoch=epoch,Flags=flags,Party=party,PartyFlags=pf,UID=uid,Resident=v,Captain=v.Captain,Generation=v.LeaseGen};
		return this.current(c) ? c : null;
	},
	owned=function(c) {
		return c!=null && ::DynamicCompanyProfile==c.Root && c.Root.Ready && !c.Root.Loading && c.Root.CaptainRuntime==c.Module && c.Root.Captains==c.Captains && c.Root.CompanyRuntime==c.CompanyRuntime && c.Root.CompanyRuntime.Owners==c.Owners && c.Root.Runtime==c.Runtime && c.Root.LivingRuntime==c.LivingRuntime
			&& c.Root.Data==c.Data && c.Root.Epoch==c.Epoch && ::World.Flags==c.Flags && c.Data.Living==c.Living
			&& c.Root.Living.resident(c.Data,c.UID)==c.Resident && c.Resident.Captain==c.Captain && c.Resident.LeaseGen==c.Generation;
	},
	current=function(c) {
		if(!this.owned(c))return false;
		local uid=c.LivingRuntime.leased(c.Party),flags=c.Party.getFlags();
		return this.owned(c) && uid==c.UID && flags==c.PartyFlags;
	},
	remember=function(v,party,troop) {
		local c=this.owner(party);if(c==null || c.Resident!=v || c.Captain.Status!="present")return false;
		local troops=party.getTroops(),index=troops.find(troop),cap=c.Captain;
		if(index==null || !this.human(troop))return false;
		local nativeStrength=this.native(troop.Strength);if(nativeStrength==null)return false;
		local strength=this.units(troop.Strength),cohort=[],at=-1;
		foreach(t in troops)if(this.human(t)) {
			local n=this.units(t.Strength);if(n<1){cohort=null;break;}
			if(t==troop)at=cohort.len();cohort.push(n);
		}
		if(!this.current(c) || party.getTroops()!=troops || troops.find(troop)!=index || !this.current(c))return false;
		troop.Name=cap.Name;
		cap.Strength=strength;cap.NativeStrength=nativeStrength;cap.Index=index;cap.LeaseGen=v.LeaseGen;cap.TroopID=troop.ID;cap.Variant=troop.Variant;
		cap.TroopRow=troop.Row;cap.TroopName=troop.Name;cap.Script=troop.Script;
		if(cohort!=null && cohort.len()==v.Humans && at>=0){v.Cohort=cohort;cap.CohortAt=at;}
		else {v.Cohort=null;cap.CohortAt=-1;}
		this.Bindings[v.UID.tostring()]<-{Party=party,Flags=c.PartyFlags,LeaseGen=v.LeaseGen,Troop=troop,PersonUID=cap.PersonUID};
		c.Root.Captains.project(c.Data,v);return true;
	},
	retrySurviving=function(party) {
		if(party==null)return true;
		local D=::DynamicCompanyProfile,R=D.LivingRuntime,runtime=D.Runtime,data=D.Data,epoch=D.Epoch,flags=::World.Flags,company=D.CompanyRuntime,module=this;
		local id=party.getID().tostring(),proofs=R.Proof,proof=id in proofs ? proofs[id] : null;
		if(proof==null || !("CaptainRetry" in proof) || !proof.CaptainRetry)return true;
		local accepted=this.settleSurviving(proof,party);
		if(accepted==false)return false;
		if(::DynamicCompanyProfile==D && D.Runtime==runtime && runtime.current(epoch,flags) && D.Data==data && D.LivingRuntime==R && D.CompanyRuntime==company && D.CaptainRuntime==module && R.Proof==proofs
			&& id in proofs && proofs[id]==proof && proof.CaptainApplied)delete proofs[id];
		return true;
	},
	ensure=function(party) {
		// A completed combat can retain one exact proof after a refused force
		// synchronization. Resolve it before classifying the absent old troop.
		if(!this.retrySurviving(party))return null;
		local c=this.owner(party);if(c==null || c.Captain.Status!="present")return null;
		local D=c.Root,v=c.Resident,cap=c.Captain,held=this.bound(c.UID),troops=party.getTroops(),troop=null;
		if(held!=null) {
			if(held.Party==party && held.Flags==c.PartyFlags && held.LeaseGen==c.Generation && held.PersonUID==cap.PersonUID && troops.find(held.Troop)!=null)troop=held.Troop;
		} else if(cap.Index>=0 && cap.Index<troops.len() && cap.LeaseGen==v.LeaseGen && this.descriptor(troops[cap.Index],cap))troop=troops[cap.Index];
		if(!this.current(c))return null;
		if(troop!=null)return this.remember(v,party,troop) ? troop : null;
		// A positive binding disappeared or the saved descriptor mismatched.
		// Neither fact says whether that person died or escaped.
		local day=D.Runtime.day();if(!this.current(c))return null;
		cap.Index=-1;this.forget(c.UID);
		if(c.Data.Day<day)c.Data.Day=day;
		D.Captains.lose(c.Data,v,day,"unknown","observed");return null;
	},
	refreshParty=function(party) {this.ensure(party);},
	refreshForSave=function() {
		local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null)return;
		foreach(k,v in D.Data.Living.Residents) {
			if(v.Phase!=D.Living.Physical)continue;
			local party=D.Runtime.unwrap(::World.getEntityByID(v.PartyID));
			if(D.LivingRuntime.leased(party)==v.UID) {
				if(!this.retrySurviving(party))throw "DCP captain combat proof is awaiting a valid force synchronization; refusing save";
				this.refreshParty(party);
			}
		}
	},
	reacquire=function() {
		local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null)return;
		this.Bindings={};
		foreach(k,v in D.Data.Living.Residents) {
			if(v.Phase!=D.Living.Physical || v.Captain==null || v.Captain.Status!="present")continue;
			local party=D.Runtime.unwrap(::World.getEntityByID(v.PartyID));
			if(D.LivingRuntime.leased(party)!=v.UID){v.Captain.Index=-1;continue;}
			// Index plus descriptor, or nothing. No name search and no silent substitute.
			this.ensure(party);
		}
	},
	scriptFor=function(v,strength,salt,captainSlot) {
		local D=::DynamicCompanyProfile,cap=v.Captain;
		if(captainSlot && cap!=null && cap.Script!="" && this.natural(cap.Script)==strength && cap.TroopID!=0)
			return {Script=cap.Script,Strength=strength,Row=cap.TroopRow,ID=cap.TroopID,Variant=cap.Variant,Name=""};
		if(v.Charter!="" && v.Tier>0) {
			local matches=[];
			foreach(role,count in D.Rivals.design(v.Charter).Roles) {
				local def=D.RivalContent.Roles[role];if(!def.Dog && def.Strength==strength)matches.push(role);
			}
			if(matches.len()>0) {
				matches.sort();local role=matches[salt%matches.len()],def=D.RivalContent.Roles[role];
				local id=def.Base=="mercenary_ranged" ? ::Const.EntityType.MercenaryRanged : ::Const.EntityType.Mercenary;
				return {Script=D.RivalContent.path(role),Strength=strength,Row=def.Row,ID=id,Variant=0,Name=""};
			}
		}
		local tier=strength==20 ? 0 : strength==35 ? 1 : strength==50 ? 2 : -1;
		if(tier<0 || tier>v.Tier)return null;
		local weights=D.LivingDefs.focus(v.Focus).Roles,span=weights.front+weights.pole+weights.ranged;
		if(span<=0)return null;
		local roll=(v.UID*37+salt*29)%span,group=roll<weights.front ? 0 : roll<weights.front+weights.pole ? 1 : 2;
		return {Script=D.VentureRuntime.path(group,tier),Strength=strength,Row=group==0 ? 0 : 1,ID=group==2 ? ::Const.EntityType.MercenaryRanged : ::Const.EntityType.Mercenary,Variant=0,Name=""};
	},
	plan=function(v,day,humanOnly=false) {
		local D=::DynamicCompanyProfile,L=D.LivingRuntime,out=[],total=0;
		if(v.Humans<=0 || v.HumanMilli+v.DogMilli>D.Living.envelope(day)*1000 || (!humanOnly && v.DogMilli<v.Dogs*5000))return null;
		local cap=v.Captain!=null && v.Captain.Status=="present" ? v.Captain : null;
		if(cap!=null && (cap.Strength<=0 || this.nativeValue(cap.NativeStrength)!=cap.Strength.tofloat()))return null;
		if(v.Cohort!=null && v.Cohort.len()==v.Humans) {
			local seen=cap==null;
			for(local i=0;i<v.Cohort.len();i++) {
				local captainSlot=cap!=null && (i==cap.CohortAt || (!seen && cap.CohortAt<0 && v.Cohort[i]==cap.Strength));
				local def=this.scriptFor(v,v.Cohort[i],i,captainSlot);if(def==null)return null;
				if(captainSlot){def.Name=cap.Name;def.Captain<-true;seen=true;}
				out.push(def);total+=v.Cohort[i]*1000;
			}
			if(!seen || total!=v.HumanMilli)return null;
		} else if(cap!=null) {
			local need=cap.Strength*1000,others=v.Humans-1;
			if(need>v.HumanMilli || v.HumanMilli-need<others*20000)return null;
			local chief=this.scriptFor(v,cap.Strength,0,true);if(chief==null)return null;
			chief.Name=cap.Name;chief.Captain<-true;out.push(chief);total+=need;
			local room=v.HumanMilli-need;
			for(local i=0;i<others;i++) {
				local def=L.role(v,i+1,room-(others-i-1)*20000);
				if(def==null || def.Strength*1000>room)return null;
				out.push(def);room-=def.Strength*1000;total+=def.Strength*1000;
			}
		} else {
			local room=v.HumanMilli;
			for(local i=0;i<v.Humans;i++) {
				local def=L.role(v,i,room-(v.Humans-i-1)*20000);if(def==null)return null;
				out.push(def);room-=def.Strength*1000;total+=def.Strength*1000;
			}
		}
		for(local i=0;i<v.Dogs;i++)out.push({Script=v.Charter=="cinder_hounds" ? D.RivalContent.path("cinder_dog") : "scripts/entity/tactical/wardog",Strength=5,Row=0,ID=::Const.EntityType.Wardog,Name=""});
		return {Troops=out,HumanMilli=total,DogMilli=v.Dogs*5000};
	},
	bindPlan=function(v,party,prepared,plan) {
		local index=null;
		foreach(i,def in plan.Troops)if("Captain" in def && def.Captain)index=i;
		if(index==null)return false;
		return this.remember(v,party,prepared[index]);
	},
	promoteTroop=function(data,v,day,party,provenance) {
		local c=this.owner(party),cap=v.Captain;
		if(c==null || c.Data!=data || c.Resident!=v || cap==null || (cap.Status!="dead" && cap.Status!="escaped") || v.Humans<=0)return false;
		local troops=party.getTroops(),choice=null;
		foreach(t in troops)if(this.human(t) && this.native(t.Strength)!=null){choice=t;break;}
		if(choice==null || !this.current(c) || party.getTroops()!=troops || !this.current(c))return false;
		local previous=c.Captains.publicCaptain(cap);
		if(!c.Captains.appoint(data,v,day,provenance,"succeeded",previous,this.units(choice.Strength),this.native(choice.Strength)))return false;
		return this.remember(v,party,choice);
	},
	reconcile=function(party) {
		local c=this.owner(party);if(c==null)return;
		local D=c.Root,v=c.Resident,cap=c.Captain,day=c.Runtime.day();if(!this.current(c))return;
		if(c.Data.Day<day)c.Data.Day=day;
		if(v.Humans==0) {
			if(cap.Status=="present")D.Captains.lose(c.Data,v,day,"unknown","observed");
			this.forget(c.UID);return;
		}
		if(cap.Status=="present"){this.ensure(party);return;}
		if(cap.Status=="dead" || cap.Status=="escaped")this.promoteTroop(c.Data,v,day,party,"observed");
	},
	noteProof=function(proof,troop,kind,dog) {
		if(proof==null || !("Events" in proof))return;
		local milli=::DynamicCompanyProfile.LivingRuntime.milli(troop.Strength);
		proof.Events.push({Kind=kind,Milli=milli,NativeStrength=this.native(troop.Strength),Dog=dog,Captain=proof.CaptainTroop!=null && troop==proof.CaptainTroop});
	},
	coveredRetreat=function(v,proof) {
		if(proof==null || !("Events" in proof) || proof.Events.len()==0)return null;
		local humans=0,milli=0,dogs=0,dogMilli=0,dogRetreats=0;
		foreach(ev in proof.Events) {
			if(typeof ev.Milli!="integer" || ev.Milli<=0)return null;
			if(ev.Dog) {
				dogs++;if(ev.Kind=="retreat"){dogMilli+=ev.Milli;dogRetreats++;}
			} else {
				if(!("NativeStrength" in ev) || this.nativeValue(ev.NativeStrength)==null)return null;
				humans++;if(ev.Kind=="retreat")milli+=ev.Milli;
			}
		}
		if(humans!=proof.Before || humans!=proof.Deaths+proof.Retreats)return null;
		if(milli<=0 || milli>v.HumanMilli)return null;
		// Positive dog retreats carry their own exact strength. A missing
		// companion's fate cannot turn that known weak survivor into an average.
		if(dogs>proof.DogBefore || dogs!=proof.DogDeaths+proof.DogRetreats || dogRetreats!=proof.DogRetreats || dogMilli>v.DogMilli)return null;
		return {Human=milli,Dog=dogMilli};
	},
	settleResolved=function(data,v,day,proof,result) {
		local C=D.Captains;if(v==null || v.Captain==null || proof==null || proof.CaptainApplied)return;
		if(result=="unknown"){C.lose(data,v,day,"unknown","observed");return;}
		if(result!="rebuilding")return;
		local exact=this.coveredRetreat(v,proof);
		if(exact==null){C.lose(data,v,day,"unknown","observed");return;}
		if(!("CaptainPersonUID" in proof) || proof.CaptainPersonUID!=v.Captain.PersonUID)return;
		proof.CaptainApplied=true;
		local ev=null,escaped=[],cohort=[],whole=true,at=-1;
		foreach(e in proof.Events)if(!e.Dog && e.Kind=="retreat") {
			if(e.Captain)at=escaped.len();escaped.push(e);
			local strength=this.units(this.nativeValue(e.NativeStrength));if(strength<=0)whole=false;cohort.push(strength);
		}
		foreach(e in proof.Events)if(e.Captain)ev=e;
		if(ev==null || ev.Kind!="retreat") {
			if(ev!=null && ev.Kind=="death")C.lose(data,v,day,"dead","observed");
			else C.lose(data,v,day,"unknown","observed");
			if(v.Captain.Status=="dead" && escaped.len()==v.Humans && escaped.len()>0 && v.Phase<D.Living.Destroyed) {
				local previous=C.publicCaptain(v.Captain),first=escaped[0];
				if(C.appoint(data,v,day,"observed","succeeded",previous,this.units(this.nativeValue(first.NativeStrength)),first.NativeStrength)) {
					if(whole){v.Cohort=cohort;v.Captain.CohortAt=0;}
					C.project(data,v);
				}
			}
		} else {
			v.Captain.Strength=this.units(this.nativeValue(ev.NativeStrength));v.Captain.NativeStrength=ev.NativeStrength;this.clear(v);
			if(whole && cohort.len()==v.Humans && at>=0){v.Cohort=cohort;v.Captain.CohortAt=at;}
		}
		C.noteRebuilding(data,v,day,"observed");
	},
	settleSurviving=function(proof,party,admit=null) {
		local c=this.owner(party);if(c==null || proof==null || proof.CaptainApplied || c.Captain.Status!="present")return;
		local D=c.Root,R=c.LivingRuntime,v=c.Resident,proofs=R.Proof,id=party.getID().tostring();
		if(proof.UID!=c.UID || proof.Generation!=c.Generation || proof.Party!=party || proof.Flags!=c.PartyFlags || proof.Data!=c.Data || proof.Epoch!=c.Epoch || proof.WorldFlags!=c.Flags
			|| !("CaptainPersonUID" in proof) || proof.CaptainPersonUID!=c.Captain.PersonUID || !(id in proofs) || proofs[id]!=proof || !("Events" in proof))return;
		local events=proof.Events,ev=null;foreach(e in events)if(e.Captain)ev=e;
		if(ev==null || (ev.Kind!="retreat" && ev.Kind!="death"))return;
		local module=this,kind=ev.Kind;
		local valid=function(){return module.current(c) && (admit==null || admit()) && R.Proof==proofs && id in proofs && proofs[id]==proof && proof.Events==events && !proof.CaptainApplied
			&& proof.UID==c.UID && proof.Generation==c.Generation && proof.Party==party && proof.Flags==c.PartyFlags && proof.Data==c.Data && proof.Epoch==c.Epoch && proof.WorldFlags==c.Flags
			&& proof.CaptainPersonUID==c.Captain.PersonUID && ev.Kind==kind && ev.Captain && !ev.Dog;};
		local measured=R.measure(party),day=D.Runtime.day();
		if(!valid())return;
		if(c.Data.Day<day)c.Data.Day=day;
		local accepted=D.Living.syncDown(c.Data,c.UID,day,measured.Humans,measured.Dogs,measured.HumanMilli,measured.DogMilli);
		if(!valid())return;
		if(!accepted){proof.CaptainRetry<-true;return false;}
		if(!D.Captains.lose(c.Data,v,day,ev.Kind=="retreat" ? "escaped" : "dead","observed"))return;
		proof.CaptainApplied=true;proof.CaptainRetry<-false;
		if(measured.Humans>0)this.promoteTroop(c.Data,v,day,party,"observed");
		return true;
	},
	paint=function(actor) {
		local D=::DynamicCompanyProfile;
		try {if(actor==null || actor.isPlayerControlled())return;}catch(e){return;}
		local troop=null;try {troop=actor.getWorldTroop();}catch(e){return;}
		if(troop==null)return;
		local party=D.Runtime.unwrap(troop.Party),uid=D.LivingRuntime.leased(party);if(uid==null)return;
		local held=this.bound(uid),v=D.Living.resident(D.Data,uid);
		if(held==null || held.Troop!=troop || v==null || v.Captain==null || v.Captain.Status!="present" || held.PersonUID!=v.Captain.PersonUID)return;
		try {actor.setName(v.Captain.Name);}catch(e){}
	},
	readContacts=function() {
		try {
			local D=::DynamicCompanyProfile,E=D.Encounters,c=E.owner();if(c==null)return null;
			local rows=[],observed=[];
			foreach(k,v in c.Living.Residents) {
				if(v.Phase!=D.Living.Physical || v.Captain==null || v.Captain.Status!="present")continue;
				local party=D.Runtime.unwrap(::World.getEntityByID(v.PartyID));if(party==null || !E.visible(c,party))continue;
				local own=this.owner(party);if(own==null || own.Data!=c.Data || own.Resident!=v || own.Captain!=v.Captain)continue;
				local held=this.bound(v.UID);
				if(held==null || held.Party!=party || held.Flags!=own.PartyFlags || held.LeaseGen!=v.LeaseGen || held.PersonUID!=v.Captain.PersonUID || party.getTroops().find(held.Troop)==null || !this.descriptor(held.Troop,v.Captain))continue;
				if(!this.current(own))return null;
				local row={CompanyUID=v.UID,PersonUID=v.Captain.PersonUID,CompanyName=v.Name,Name=v.Captain.Name,Focus=v.Focus};
				rows.push(row);observed.push({Owner=own,Held=held,Row=row});
			}
			if(!E.current(c))return null;
			foreach(o in observed) {
				local own=o.Owner,v=own.Resident,cap=own.Captain,held=o.Held,row=o.Row;
				if(!this.current(own) || cap.Status!="present" || this.bound(v.UID)!=held || held.Party!=own.Party || held.Flags!=own.PartyFlags || held.LeaseGen!=own.Generation || held.PersonUID!=cap.PersonUID
					|| !E.visible(c,own.Party) || own.Party.getTroops().find(held.Troop)==null || !this.descriptor(held.Troop,cap)
					|| row.PersonUID!=cap.PersonUID || row.Name!=cap.Name || row.CompanyName!=v.Name || row.Focus!=v.Focus || !this.current(own))return null;
			}
			if(!E.current(c))return null;
			rows.sort(function(a,b){return a.CompanyUID<b.CompanyUID ? -1 : a.CompanyUID>b.CompanyUID ? 1 : 0;});
			while(rows.len()>3)rows.remove(3);
			local out=[];foreach(row in rows)out.push({CompanyUID=row.CompanyUID,PersonUID=row.PersonUID,CompanyName=row.CompanyName,Name=row.Name,Focus=row.Focus});
			return {Epoch=c.Epoch,Day=c.Day,Contacts=out};
		}catch(e){return null;}
	}
};
local paintInit=function(q) {
	q.onInit = @(__original) function() {
		local result=__original();
		try {::DynamicCompanyProfile.CaptainRuntime.paint(this);}catch(e){}
		return result;
	};
};
// Ranged captains inherit mercenary_ranged, not mercenary. Both onInit hooks are
// backups. The engine associates the world troop through actor.setWorldTroop,
// which is the identity the captain name has to follow.
D.MH.hook("scripts/entity/tactical/humans/mercenary",paintInit);
D.MH.hook("scripts/entity/tactical/humans/mercenary_ranged",paintInit);
D.MH.hook("scripts/entity/tactical/actor",function(q) {
	q.setWorldTroop = @(__original) function(_t) {
		local result=__original(_t);
		try {::DynamicCompanyProfile.CaptainRuntime.paint(this);}catch(e){}
		return result;
	};
});
