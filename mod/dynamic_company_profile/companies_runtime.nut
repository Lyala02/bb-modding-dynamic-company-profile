local D=::DynamicCompanyProfile;
D.CompanyRuntime <- {
    Owners={}, Battle=null, Finishing=null,
    reset=function(){this.Owners={};this.Battle=null;this.Finishing=null;},
    reacquire=function() {
        local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null)return;
        // A paused load can enter combat before the next world-manager scan.
        // Restore only saved live bindings, without publishing or restoring gaps.
        foreach(k,r in D.Data.Companies.Records)if(r.UID!=1 && r.Status=="active" && r.NativeID!=0) {
            local p=D.Runtime.unwrap(::World.getEntityByID(r.NativeID));
            if(this.live(p) && p.getFlags().get("DCP.CompanyUID")==r.UID) {
                local v=D.Living.resident(D.Data,r.UID);
                if(v==null || (v.Phase==D.Living.Physical && v.PartyID==p.getID() && p.getFlags().get("DCP.LeaseGeneration")==v.LeaseGen))this.Owners[k]<-p.getFlags();
            }
        }
        if("CaptainRuntime" in D)D.CaptainRuntime.reacquire();
    },
    pruneOwners=function() {
        local records=::DynamicCompanyProfile.Data.Companies.Records,remove=[];
        foreach(k,flags in this.Owners)if(!(k in records) || records[k].Status=="destroyed")remove.push(k);
        foreach(k in remove)delete this.Owners[k];
    },
    live=function(p) {
        p=::DynamicCompanyProfile.Runtime.unwrap(p);
        return p!=null && p.isAlive() && ::DynamicCompanyProfile.Runtime.unwrap(::World.getEntityByID(p.getID()))==p;
    },
    banner=function(p) {
        local value=p.getBanner();try{return ::DynamicCompanyProfile.Companies.banner(value);}catch(e){return "";}
    },
    initialEstimate=function(p) {
        local K=::DynamicCompanyProfile.Companies,estimate=K.estimate(p.getOriginalStrength());
        // Native roaming mercenaries leave OriginalStrength at zero. Capture
        // their first valid troop strength once; later refills never reset fame.
        return estimate==null ? K.estimate(p.getStrength()) : estimate;
    },
    bind=function(p,owner,kind,key=null,estimate=null) {
        local D=::DynamicCompanyProfile,C=D.Core,s=D.Data.Companies;
        p=D.Runtime.unwrap(p);if(!this.live(p))return null;
        local flags=p.getFlags(),uid=flags.has("DCP.CompanyUID") ? flags.get("DCP.CompanyUID") : null;
        if(uid!=null) {
            C.integer(uid,2,s.NextUID);local k=uid.tostring();
            if(!(k in s.Records))return null; // Pruned or terminal flags never allocate a replacement.
            local r=s.Records[k];
            if(r.NativeID!=p.getID() || r.Owner!=owner || r.Kind!=kind || (k in this.Owners && this.Owners[k]!=flags))return null;
            if(kind=="addon" && (key==null || !(owner+":"+key in s.Keys) || s.Keys[owner+":"+key]!=uid))return null;
            if(!D.Companies.restore(s,r,D.Data.Day))return null;
        } else {
            uid=D.Companies.register(s,owner,kind,p.getID(),D.Runtime.clean(p.getName()),this.banner(p),D.Data.Day,estimate,key);
            if(uid==null)return null;flags.set("DCP.CompanyUID",uid);
        }
        this.Owners[uid.tostring()]<-flags;
        local r=s.Records[uid.tostring()];r.Name=D.Runtime.clean(p.getName());r.Banner=this.banner(p);
        D.Companies.account(r,D.Data.Day);
        if(r.Score==null && kind=="native")r.Score=this.initialEstimate(p);
        this.observe(p,r);return uid;
    },
    observe=function(p,r) {
        local D=::DynamicCompanyProfile;
        // Engine visibility, not distance or a discovered map tile, controls private details.
        if(p.isHiddenToPlayer() || !::World.State.getPlayer().isAbleToSee(p))return;
        local faction=::World.FactionManager.getFaction(p.getFaction());
        r.Employer=faction==null ? null : {Name=D.Runtime.clean(faction.getName()),Day=D.Data.Day};
        local region=::World.State.getTileRegion(p.getTile());
        r.Region=region==null || !("Name" in region) ? null : {Name=D.Runtime.clean(region.Name),Day=D.Data.Day};
    },
    player=function() {
        local D=::DynamicCompanyProfile,r=D.Data.Companies.Records["1"];
        r.Name=D.Runtime.clean(::World.Assets.getName());
        try{r.Banner=D.Companies.banner(::World.Assets.getBanner());}catch(e){r.Banner="";}
        local p=D.Runtime.unwrap(::World.State.getPlayer());
        r.NativeID=p.getID();p.getFlags().set("DCP.CompanyUID",1);
    },
    score=function() {local n=::World.Assets.getBusinessReputation();return ::Math.max(0,n.tointeger());},
    scan=function(reconcile=false,publish=true) {
        local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null || !("EntityManager" in ::World))return;
        D.Data.Day=D.Runtime.day();local s=D.Data.Companies,seen={},mercs=::World.EntityManager.getMercenaries();this.player();
        if("LivingRuntime" in D)D.LivingRuntime.account(seen);
        foreach(raw in mercs) {
            local p=D.Runtime.unwrap(raw);if(p==null || !p.isAlive())continue;
            local existing=p.getFlags().get("DCP.CompanyUID");
            if(typeof existing=="integer" && D.Living.resident(D.Data,existing)!=null){seen[existing.tostring()]<-true;continue;}
            local uid=this.bind(p,"native","native",null,this.initialEstimate(p));
            if(uid!=null)seen[uid.tostring()]<-true;
        }
        // Rebind addon parties by native ID only when their saved UID and charter also match.
        local addons=[];foreach(k,r in s.Records)if(r.Kind=="addon" && r.Status!="destroyed")addons.push(r.UID);
        foreach(addonUID in addons) {
            s=D.Data.Companies;local id=addonUID.tostring();if(!(id in s.Records))continue;
            local r=s.Records[id];
            if(r.Owner=="dcp_ventures") {
                if("VentureRuntime" in D && D.VentureRuntime.reportSeen(r))seen[r.UID.tostring()]<-true;
                continue;
            }
            local p=D.Runtime.unwrap(::World.getEntityByID(r.NativeID)),charter=null;
            foreach(key,uid in s.Keys)if(uid==r.UID)charter=split(key,":")[1];
            if(p!=null && p.isAlive() && p.getFlags().get("DCP.CompanyUID")==r.UID) {
                local uid=this.bind(p,r.Owner,"addon",charter);if(uid!=null)seen[uid.tostring()]<-true;
            }
        }
        s=D.Data.Companies;
        if(reconcile && s.Current!=null) {
            local missing=[];foreach(k,r in s.Records)if(r.UID!=1 && r.Status=="active" && !(k in seen))missing.push(r.UID);
            foreach(uid in missing)D.Companies.close(s,uid,D.Data.Day);
        }
        local expected=::World.FactionManager.isCivilWar() ? 3 : 2;
        D.Rivals.sync(D.Data);
        if(publish && (mercs.len()>=expected || s.Current!=null))D.Companies.publish(s,D.Data.Day,this.score());
        if(publish)D.Benefits.update(D.Data,D.Data.Day,this.score());
        this.pruneOwners();
    },
    register=function(owner,context,party,key,estimate) {
        local D=::DynamicCompanyProfile;D.Core.id(key);D.Core.integer(estimate,0,1000000);
        if(owner=="dcp_living")return null;
        if(!D.Runtime.writable() || typeof context!="integer" || context!=D.Epoch)return null;
        party=D.Runtime.unwrap(party);if(!this.live(party) || party.isLocation() || party==D.Runtime.unwrap(::World.State.getPlayer()))return null;
        foreach(native in ::World.EntityManager.getMercenaries())if(D.Runtime.unwrap(native)==party)return null;
        local existing=party.getFlags().has("DCP.CompanyUID");
        if(!existing && !D.Rivals.mayRegister(D.Data,owner,key))return null;
        D.Data.Day=D.Runtime.day();return this.bind(party,owner,"addon",key,estimate);
    },
    capture=function() {
        local D=::DynamicCompanyProfile;this.Battle=null;
        local state=D.Runtime.unwrap(::World.State),people=[],seen={},data=D.Data,epoch=D.Epoch,worldFlags=::World.Flags,parties=null;
        try {parties=state.m.PartiesInCombat;}catch(e){return;}
        if(typeof parties!="array")return;
        foreach(raw in parties) {
            local p=D.Runtime.unwrap(raw);if(p==null || !p.isAlive())continue;
            local flags=p.getFlags(),uid=flags.get("DCP.CompanyUID");if(typeof uid!="integer" || uid<=1)continue;
            local k=uid.tostring(),s=D.Data.Companies;
            if(!(k in s.Records) || !(k in this.Owners) || this.Owners[k]!=flags || s.Records[k].NativeID!=p.getID() || s.Records[k].Status!="active")continue;
            if(k in seen)continue;seen[k]<-true;
            people.push({UID=uid,Party=p,Flags=flags,Hostile=!p.isAlliedWithPlayer()});
        }
        if(!D.Runtime.current(epoch,worldFlags) || D.Data!=data)return;
        this.Battle={Epoch=epoch,Flags=worldFlags,Data=data,People=people,Outcome=null,Settled=false,Changes=[]};
    },
    outcome=function(value,arena) {if(this.Battle!=null)this.Battle.Outcome=arena ? null : value;},
    lost=function(p,epoch,worldFlags,flags,uid,residentBinding=false) {
        local D=::DynamicCompanyProfile;
        if(!D.Runtime.current(epoch,worldFlags) || p.isAlive() || typeof uid!="integer" || uid<=1 || p.getFlags()!=flags)return;
        if(this.Battle!=null && this.Battle.Data!=D.Data)return;
        local k=uid.tostring(),s=D.Data.Companies;
        local living=D.Living.resident(D.Data,uid);
        if(living!=null) {
            local binding=residentBinding==false ? D.LivingRuntime.lossBinding(p,flags,uid) : residentBinding;
            if(binding==null)return;
            local result=D.LivingRuntime.resolveLoss(uid,binding);
            if(result==null)return;
            if(result=="destroyed") {
                local credit=false,witnessed=false,b=this.Battle;
                if(b!=null && this.Finishing==b && b.Epoch==epoch && b.Flags==worldFlags && b.Data==D.Data && b.Outcome!=null && !b.Settled)
                    foreach(person in b.People)if(person.UID==uid && person.Party==p && person.Flags==flags){witnessed=true;credit=person.Hostile && b.Outcome=="victory";}
                local r=s.Records[k];if(credit && r.Status=="destroyed" && !r.PlayerCredit){r.PlayerCredit=true;if(s.Defeated<D.Core.Max)s.Defeated++;}
                if(living.Charter!="")D.Data.Rivals.Charters[living.Charter].Credit=credit;
                if(witnessed && b.Changes.find(uid)==null) {
                    D.Core.row(D.Data,"stories",D.Runtime.clean(r.Name+" was destroyed"),credit ? "This company was destroyed in the company's victorious battle." : "This company's destruction was witnessed in battle.");
                    b.Changes.push(uid);
                }
            }
            D.Rivals.sync(D.Data);D.Core.reconcile(D.Data);this.pruneOwners();return;
        }
        if(!(k in s.Records) || !(k in this.Owners) || this.Owners[k]!=flags || s.Records[k].NativeID!=p.getID())return;
        local witnessed=false,credit=false,b=this.Battle;
        if(b!=null && this.Finishing==b && b.Epoch==epoch && b.Flags==worldFlags && b.Outcome!=null && !b.Settled)
            foreach(person in b.People)if(person.Party==p && person.Flags==flags && person.UID==uid){witnessed=true;credit=person.Hostile && b.Outcome=="victory";}
        D.Data.Day=D.Runtime.day();
        local name=s.Records[k].Name;
        if(D.Companies.close(s,uid,D.Data.Day,true,credit) && witnessed) {
            D.Core.row(D.Data,"stories",D.Runtime.clean(name+" was destroyed"),credit ? "This company was destroyed in the company's victorious battle." : "This company's destruction was witnessed in battle.");
            b.Changes.push(uid);
        }
        if("VentureRuntime" in D)D.VentureRuntime.lost(p,uid);
        D.Rivals.sync(D.Data);D.Core.reconcile(D.Data);this.pruneOwners();
    },
    settle=function() {
        local D=::DynamicCompanyProfile,b=this.Battle,runtime=D.Runtime,data=D.Data,owner=this,epoch=D.Epoch,flags=::World.Flags;
        local current=function(){return ::DynamicCompanyProfile==D && D.Runtime==runtime && D.CompanyRuntime==owner
            && runtime.current(epoch,flags) && D.Data==data && owner.Battle==b;};
        if(b==null || b.Settled || !current() || b.Epoch!=epoch || b.Flags!=flags || b.Data!=data)return;
        b.Settled=true;local day=runtime.day();if(!current())return;data.Day=day;local s=data.Companies;
        if(b.Outcome=="victory" || b.Outcome=="defeat")foreach(person in b.People) {
            if(!current())return;s=data.Companies;
            local k=person.UID.tostring();if(!(k in s.Records))continue;
            local r=s.Records[k],p=person.Party;
            if(r.Status!="active" || !p.isAlive() || p.getFlags()!=person.Flags)continue;
            if(!current())return;
            if(!(k in this.Owners) || this.Owners[k]!=person.Flags)continue;
            D.Companies.account(r,data.Day);
            if(r.Score!=null) {
                local won=(b.Outcome=="victory")!=person.Hostile;
                r.Score=won ? ::Math.min(1000000,r.Score+25) : ::Math.max(0,r.Score-25);
            }
            if("VentureRuntime" in D)D.VentureRuntime.syncParty(p);
        }
        if(!current())return;s=data.Companies;
        // Witnessed fates remain recorded while the native population starts.
        // Only an existing complete report can receive an early update.
        if(b.Changes.len()>0 && s.Current!=null){
            this.player();if(!current())return;
            local score=this.score();if(!current())return;
            D.Companies.publish(s,data.Day,score,true,b.Changes);
        }
        if(!current())return;local score=this.score();if(!current())return;
        D.Benefits.update(data,data.Day,score);
        if(current())this.Battle=null;
    }
};
D.MH.hook("scripts/entity/world/entity_manager",function(q) {
    q.manageAIMercenaries = @(__original) function() {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,data=D.Data,before={};
        try {foreach(raw in this.getMercenaries()){local p=D.Runtime.unwrap(raw);if(p!=null)before[p.getID()]<-p;}}catch(e){return __original();}
        local scope=D.LivingRuntime.beginBirth(this,before),result;
        try {result=__original();}catch(e){if(D.LivingRuntime.BirthScope==scope)D.LivingRuntime.BirthScope=null;throw e;}
        if(D.Runtime.current(epoch,flags) && D.Data==data) {
            D.LivingRuntime.after(scope);D.CompanyRuntime.scan(true,false);D.CompanyRuntime.scan(false);
        }
        else if(D.LivingRuntime.BirthScope==scope)D.LivingRuntime.BirthScope=null;
        return result;
    };
});
D.MH.hook("scripts/entity/world/party",function(q) {
    q.onInit = @(__original) function() {local result=__original();::DynamicCompanyProfile.LivingRuntime.noteBirth(this);return result;};
    q.onCombatStarted = @(__original) function() {::DynamicCompanyProfile.LivingRuntime.beginCombat(this);return __original();};
    q.onCombatWon = @(__original) function() {
        local D=::DynamicCompanyProfile,R=D.LivingRuntime,runtime=D.Runtime,data=D.Data,epoch=D.Epoch,worldFlags=::World.Flags;
        local proofs=R.Proof,id=this.getID().tostring(),proof=id in proofs ? proofs[id] : null;
		local result=__original();
		if(::DynamicCompanyProfile==D && D.Runtime==runtime && runtime.current(epoch,worldFlags) && D.Data==data && D.LivingRuntime==R && R.Proof==proofs
			&& proof!=null && id in proofs && proofs[id]==proof) {
			local accepted=D.CaptainRuntime.settleSurviving(proof,this);
			if(accepted!=false && ::DynamicCompanyProfile==D && D.Runtime==runtime && runtime.current(epoch,worldFlags) && D.Data==data && D.LivingRuntime==R && R.Proof==proofs
				&& id in proofs && proofs[id]==proof)delete proofs[id];
		}
        return result;
    };
    q.onCombatLost = @(__original) function() {
        local D=::DynamicCompanyProfile,R=D.CompanyRuntime,L=D.LivingRuntime,runtime=D.Runtime,owner=runtime.owner();
        local flags=this.getFlags(),uid=flags.get("DCP.CompanyUID");
        local binding=L.lossBinding(this,flags,uid);
        local result=__original();
        if(runtime.owns(owner) && D.CompanyRuntime==R && D.LivingRuntime==L)R.lost(this,owner.Epoch,owner.Flags,flags,uid,binding);
        return result;
    };
});
D.MH.hook("scripts/entity/world/combat_manager",function(q) {
    q.tickCombat = @(__original) function(combat) {
        local R=::DynamicCompanyProfile.LivingRuntime,scope=R.beginWorldTick(this,combat);
        try {local result=__original(combat);if(R.WorldScope==scope)R.WorldScope=null;return result;}
        catch(e){if(R.WorldScope==scope)R.WorldScope=null;throw e;}
    };
});
D.MH.hook("scripts/states/world_state",function(q) {
    q.onCombatFinished = @(__original) function() {
        local D=::DynamicCompanyProfile,R=D.CompanyRuntime,L=D.LivingRuntime,runtime=D.Runtime,data=D.Data,epoch=D.Epoch,worldFlags=::World.Flags;
        local b=R.Battle,previous=R.Finishing,proofs=L.Proof,snapshot=clone proofs;
        local owner=function(){return ::DynamicCompanyProfile==D && D.Runtime==runtime && runtime.current(epoch,worldFlags) && D.Data==data && D.CompanyRuntime==R && D.LivingRuntime==L;};
        local tracked=owner() && R.Battle==b && R.Finishing==previous && L.Proof==proofs;
        if(tracked)R.Finishing=b;
        local cleanupAllowed=function(){return tracked && owner() && R.Finishing==b && L.Proof==proofs && (R.Battle==b || R.Battle==null);};
        local restoreFinishing=function(){if(tracked && owner() && R.Finishing==b)R.Finishing=previous;};
        local clearCaptured=function(){
            if(!owner() || L.Proof!=proofs || R.Finishing!=previous || (R.Battle!=b && R.Battle!=null))return;
            // A new proof row may reuse the same physical ID during callbacks.
            // Retire only the exact rows captured before native cleanup.
            foreach(id,proof in snapshot)if(id in proofs && proofs[id]==proof
                && (!("CaptainRetry" in proof) || !proof.CaptainRetry || proof.CaptainApplied))delete proofs[id];
        };
        try {
            // Player-battle cleanup calls onCombatLost only for empty parties;
            // a surviving party never receives the world-autoresolve onCombatWon.
            // Apply its completed actor proof before native cleanup can autosave
            // or run a sync that interprets the removed troop as unexplained.
            if(tracked && owner() && R.Battle==b && R.Finishing==b && L.Proof==proofs && b!=null && "People" in b
                && b.Epoch==epoch && b.Flags==worldFlags && b.Data==data && !b.Settled && (b.Outcome=="victory" || b.Outcome=="defeat" || b.Outcome=="withdrawal")) {
                local admitted=function(){return owner() && R.Battle==b && R.Finishing==b && L.Proof==proofs && !b.Settled
                    && b.Epoch==epoch && b.Flags==worldFlags && b.Data==data && (b.Outcome=="victory" || b.Outcome=="defeat" || b.Outcome=="withdrawal");};
                foreach(person in b.People) {
                    if(!admitted())break;
                    local party=person.Party,id=party.getID().tostring();
                    if(!(id in snapshot) || !(id in proofs) || proofs[id]!=snapshot[id])continue;
                    local proof=snapshot[id];
                    if(proof.Party!=party || proof.UID!=person.UID || proof.Flags!=person.Flags || !party.isAlive() || party.getFlags()!=person.Flags || party.getTroops().len()==0)continue;
                    if(admitted() && id in proofs && proofs[id]==proof) {
                        local accepted=D.CaptainRuntime.settleSurviving(proof,party,admitted);
                        if(accepted==true && admitted() && id in proofs && proofs[id]==proof
                            && b.Changes.find(person.UID)==null)b.Changes.push(person.UID);
                    }
                }
            }
            local result=__original();
            if(tracked && owner() && R.Battle==b && R.Finishing==b && L.Proof==proofs)R.settle();
            local clean=cleanupAllowed();restoreFinishing();if(clean)clearCaptured();return result;
        }
        catch(e) {
            local clean=cleanupAllowed();
            if(clean && R.Battle==b)R.Battle=null;
            restoreFinishing();if(clean)clearCaptured();throw e;
        }
    };
});
