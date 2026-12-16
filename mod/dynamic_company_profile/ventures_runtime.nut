// Native halves of the bounded hybrid ledger. No global contract or town stock.
local D=::DynamicCompanyProfile;
D.VentureRuntime <- {
    Attempts={},
    RoleNames=["front","support","ranged"],
    Loadouts=[
        [["weapons/militia_spear","shields/wooden_shield","armor/padded_leather","helmets/full_leather_cap"],
         ["weapons/fighting_spear","shields/heater_shield","armor/mail_shirt","helmets/mail_coif"],
         ["weapons/arming_sword","shields/kite_shield","armor/reinforced_mail_hauberk","helmets/full_helm"]],
        [["weapons/pitchfork","armor/padded_leather","helmets/full_leather_cap"],
         ["weapons/pike","armor/mail_shirt","helmets/kettle_hat"],
         ["weapons/billhook","armor/reinforced_mail_hauberk","helmets/full_helm"]],
        [["weapons/short_bow","ammo/quiver_of_arrows","armor/padded_leather","helmets/full_leather_cap"],
         ["weapons/hunting_bow","ammo/quiver_of_arrows","armor/mail_shirt","helmets/mail_coif"],
         ["weapons/war_bow","ammo/quiver_of_arrows","armor/basic_mail_shirt","helmets/kettle_hat"]]
    ],
    reset=function(){this.Attempts={};},
    path=function(role,tier) {
        ::DynamicCompanyProfile.Core.integer(role,0,2);::DynamicCompanyProfile.Core.integer(tier,0,2);
        return "scripts/entity/tactical/humans/dcp_venture_"+this.RoleNames[role]+"_"+tier;
    },
    equip=function(actor,role,tier) {
        foreach(item in this.Loadouts[role][tier])actor.getItems().equip(::new("scripts/items/"+item));
        if(role==2)actor.getItems().addToBag(::new("scripts/items/weapons/dagger"));
    },
    add=function(p,role,tier) {
        local troop=clone ::Const.World.Spawn.Unit;
        troop.ID=role==2 ? ::Const.EntityType.MercenaryRanged : ::Const.EntityType.Mercenary;
        troop.Variant=0;troop.Strength=20+tier*15;troop.Row=role==0 ? 0 : 1;
        troop.Name="";troop.Script=this.path(role,tier);troop.Party=::WeakTableRef(p);troop.Faction=p.getFaction();
        p.getTroops().push(troop);p.updateStrength();return troop;
    },
    row=function(key) {
        local D=::DynamicCompanyProfile;
        return D.Data!=null && "Ventures" in D.Data && key in D.Data.Ventures.Companies ? D.Data.Ventures.Companies[key] : null;
    },
    owned=function(p) {
        local D=::DynamicCompanyProfile;
        if(!D.Ready || D.Loading || p==null || !D.CompanyRuntime.live(p))return null;
        local key=p.getFlags().get("DCP.Venture"),r=typeof key=="string" ? this.row(key) : null;
        if(r==null || r.State!="physical" || r.NativeID!=p.getID() || r.UID!=p.getFlags().get("DCP.CompanyUID"))return null;
        local id=r.UID.tostring(),s=D.Data.Companies;
        return p.getName()==r.Name && D.CompanyRuntime.banner(p)==r.Banner && id in s.Records && s.Records[id].Owner=="dcp_ventures" && s.Records[id].Status=="active"
            && s.Records[id].NativeID==p.getID() && "dcp_ventures:"+key in s.Keys && s.Keys["dcp_ventures:"+key]==r.UID ? key : null;
    },
    counts=function(p,r) {
        local out=[0,0,0];
        foreach(t in p.getTroops()) {
            local found=false;
            for(local role=0;role<3;role++)if(t.Script==this.path(role,r.Tier)){out[role]++;found=true;break;}
            if(!found)throw "DCP foreign or tier-changed venture troop";
        }
        return out;
    },
    syncParty=function(p) {
        local D=::DynamicCompanyProfile,key=this.owned(p);
        if(key==null || p.isInCombat())return false;
        local r=this.row(key);D.Ventures.syncPhysical(D.Data,key,D.Runtime.day(),this.counts(p,r));return true;
    },
    reacquire=function() {
        local D=::DynamicCompanyProfile;
        if(!D.Ready || D.Loading || D.Data==null || !("Ventures" in D.Data))return;
        foreach(key,r in D.Data.Ventures.Companies)if(r.State=="physical") {
            local p=D.Runtime.unwrap(::World.getEntityByID(r.NativeID));
            if(this.owned(p)==key)D.CompanyRuntime.Owners[r.UID.tostring()]<-p.getFlags();
            else D.Ventures.close(D.Data,key,D.Runtime.day(),false);
        }
    },
    reportSeen=function(record) {
        local D=::DynamicCompanyProfile;
        if(!("Ventures" in D.Data))return false;
        foreach(key,r in D.Data.Ventures.Companies)if(r.UID==record.UID) {
            if(r.State=="offscreen" && record.NativeID==0)return true;
            if(r.State!="physical")return false;
            local p=D.Runtime.unwrap(::World.getEntityByID(r.NativeID));
            if(this.owned(p)==key) {
                D.CompanyRuntime.Owners[record.UID.tostring()]<-p.getFlags();
                D.CompanyRuntime.observe(p,record);return true;
            }
            D.Ventures.close(D.Data,key,D.Runtime.day(),false);return false;
        }
        return false;
    },
    lost=function(p,uid) {
        local D=::DynamicCompanyProfile;if(D.Data==null || !("Ventures" in D.Data))return;
        foreach(key,r in D.Data.Ventures.Companies)if(r.UID==uid && r.State=="physical" && r.NativeID==p.getID()) {
            D.Ventures.close(D.Data,key,D.Runtime.day(),true);return;
        }
    },
    settlements=function(p=null,unseen=false) {
        local D=::DynamicCompanyProfile,player=D.Runtime.unwrap(::World.State.getPlayer()),out=[];
        foreach(raw in ::World.EntityManager.getSettlements()) {
            local s=D.Runtime.unwrap(raw);
            if(s==null || !s.isAlive() || s.isIsolated() || !s.isAlliedWithPlayer() || (p!=null && !s.isAlliedWith(p)))continue;
            if(::World.FactionManager.getFaction(D.RivalRuntime.faction(s))==null)continue;
            if(unseen && (s.getTile().getDistanceTo(player.getTile())<18 || player.isAbleToSee(s)))continue;
            out.push(s);
        }
        out.sort(function(a,b){return a.getID()-b.getID();});return out;
    },
    atSettlement=function(p) {
        foreach(s in this.settlements(p))if(s.getTile().ID==p.getTile().ID)return s;
        return null;
    },
    transitionSafe=function(p,s) {
        local D=::DynamicCompanyProfile;
        try {
            if(this.owned(p)==null || p.isInCombat() || s==null || !s.isAlive() || s.isIsolated() || !s.isAlliedWithPlayer() || !s.isAlliedWith(p)
                || s.getTile().ID!=p.getTile().ID)return false;
            local state=D.Runtime.unwrap(::World.State),player=D.Runtime.unwrap(state.getPlayer());
            if(player.isAbleToSee(p) || player.isAbleToSee(s) || p.getTile().getDistanceTo(player.getTile())<18)return false;
            // These are the installed native world-state pursuit/interaction
            // references. Unreadable state is a reason to retain the party.
            if(state.m.IsStartingCombat || state.m.CurrentActionState!=null || state.m.PartiesInCombat.len()!=0)return false;
            foreach(field in ["AutoAttack","AutoEnterLocation","EscortedEntity","LastEntityHovered"])
                if(D.Runtime.unwrap(state.m[field])==p)return false;
            if(p.getController().getKnownOpponents().len()!=0)return false;
            return true;
        }catch(e){return false;}
    },
    occupied=function() {
        local D=::DynamicCompanyProfile,seen={},count=0;
        foreach(key,r in D.Data.Ventures.Companies)if(r.NativeID!=null) {
            local id=r.NativeID.tostring(),reserved=r.State=="physical";
            // Closing an ambiguous binding does not remove its native party.
            // Even an unrelated actor reusing that ID conservatively reserves
            // the slot until the native registry proves it is gone.
            try {local p=D.Runtime.unwrap(::World.getEntityByID(r.NativeID));reserved=reserved || (p!=null && p.isAlive());}
            catch(e){reserved=true;}
            if(reserved && !(id in seen)){seen[id]<-true;count++;}
        }
        return count;
    },
    transitionState=function(data) {
        // Full deterministic bytes for the two bounded ledgers a transition
        // replaces. The much larger company Chronicle is not copied here.
        local wire=::DynamicCompanyProfile.CompactCodec.pack({Day=data.Day,Ventures=data.Ventures,Companies=data.Companies},"tags"),text="";
        foreach(chunk in wire.Chunks)text+=chunk;return text;
    },
    materialize=function(key) {
        local D=::DynamicCompanyProfile,r=this.row(key),day=D.Runtime.day();
        if(r==null || r.State!="offscreen" || r.UID==null || !r.Job.Settled || r.LastDay!=day || day<r.NextTransition)return false;
        if(this.occupied()>=2 || (key in this.Attempts && this.Attempts[key]==day))return false;
        this.Attempts[key]<-day;
        local sites=this.settlements(null,true);if(sites.len()==0)return false;
        local site=sites[r.UID%sites.len()];
        if(r.HomeID!=0) {
            site=null;foreach(candidate in sites)if(candidate.getID()==r.HomeID){site=candidate;break;}
            if(site==null)return false;
        }
        local dest=site;
        local job=D.Ventures.job(D.Data.Ventures.Seed,D.Ventures.Keys.find(key),r.Job.Sequence+1,day,true,site.getID(),site.getID());
        if(job.Kind=="patrol") {
            local all=this.settlements();if(all.len()<2)return false;
            foreach(s in all)if(s.getID()!=site.getID()){dest=s;break;}
        }
        local banner=r.Banner!="" ? r.Banner : D.RivalRuntime.banner();if(banner==null)return false;
        local epoch=D.Epoch,worldFlags=::World.Flags,p=null;
        try {
            p=::World.spawnEntity("scripts/entity/world/party",site.getTile().Coords);
            p.getFlags().set("DCP.Venture",key);p.getFlags().set("DCP.CompanyUID",r.UID);
            p.setName(r.Name);p.setDescription("A hired company serving between settlements.");
            p.setFaction(D.RivalRuntime.faction(site));p.setFootprintType(::Const.World.FootprintsType.Mercenaries);
            p.getSprite("base").setBrush("world_base_07");p.getSprite("body").setBrush("figure_mercenary_01");p.getSprite("banner").setBrush(banner);
            for(local role=0;role<3;role++)for(local i=0;i<r.Troops[role];i++)this.add(p,role,r.Tier);
            p.setOriginalStrength(p.getStrength());p.getLoot().Money=120+40*r.Tier;p.getLoot().Ammo=15;p.getLoot().Medicine=5;p.getLoot().ArmorParts=8;
            if(!D.Runtime.current(epoch,worldFlags))throw "DCP campaign changed during venture creation";
            if(!D.Ventures.beginPhysical(D.Data,key,p.getID(),day,banner,site.getID(),dest.getID())) {
                p.fadeOutAndDie();return false;
            }
            D.CompanyRuntime.Owners[r.UID.tostring()]<-p.getFlags();this.schedule(p);return true;
        }catch(e) {
            // Only positively owned, never-bound creations can be discarded.
            if(p!=null && D.Runtime.current(epoch,worldFlags) && this.row(key).State=="offscreen" && p.isAlive()
                && p.getFlags().get("DCP.Venture")==key && p.getFlags().get("DCP.CompanyUID")==r.UID)p.fadeOutAndDie();
            throw e;
        }
    },
    dematerialize=function(p) {
        local D=::DynamicCompanyProfile,key=this.owned(p);if(key==null)return false;
        local r=this.row(key),day=D.Runtime.day();
        if(!r.Job.Settled || day<r.PhysicalSince+7 || day<r.NextTransition)return false;
        local site=this.atSettlement(p);if(!this.transitionSafe(p,site))return false;
        local originalData=D.Data,originalVentures=D.Data.Ventures,originalCompanies=D.Data.Companies,originalDay=D.Data.Day;
        local originalState=this.transitionState(D.Data);
        local candidate=clone D.Data;
        candidate.Ventures=D.Core.copy(D.Data.Ventures);candidate.Companies=D.Core.copy(D.Data.Companies);
        if(!D.Ventures.finishPhysical(candidate,key,day,this.counts(p,r),site.getID()))return false;
        local epoch=D.Epoch,worldFlags=::World.Flags;
        // Native fadeOutAndDie synchronously marks IsAlive=false. Commit the
        // offscreen ledger only after that, never while a live party remains.
        p.fadeOutAndDie();if(!D.Runtime.current(epoch,worldFlags) || p.isAlive())return false;
        // Native fade callbacks can reenter the same campaign. Never replace
        // their newer treasury, roster, observations or published reports with
        // the staged pre-callback ledgers. Reconciliation will close the dead
        // physical binding honestly on the next scan.
        if(D.Data!=originalData || D.Data.Ventures!=originalVentures || D.Data.Companies!=originalCompanies
            || D.Data.Day!=originalDay || this.transitionState(D.Data)!=originalState)return false;
        D.Data.Ventures=candidate.Ventures;D.Data.Companies=candidate.Companies;D.Data.Day=candidate.Day;
        if(r.UID.tostring() in D.CompanyRuntime.Owners)delete D.CompanyRuntime.Owners[r.UID.tostring()];
        return true;
    },
    schedule=function(p) {
        local D=::DynamicCompanyProfile,key=this.owned(p);if(key==null || p.isInCombat() || p.getController().hasOrders())return;
        local r=this.row(key),target=D.Runtime.unwrap(::World.getEntityByID(r.Job.Settled ? r.HomeID : r.Job.Destination));
        if(target==null || !target.isAlive() || target.isIsolated() || !target.isAlliedWith(p)) {
            D.Ventures.cancelPhysical(D.Data,key,D.Runtime.day(),this.counts(p,r));
            local sites=this.settlements(p);if(sites.len()==0)return;target=sites[0];
            r=this.row(key);
        }
        if(r.Job.Settled) {
            if(target.getTile().ID==p.getTile().ID)return;
            local move=::new("scripts/ai/world/orders/move_order");move.setDestination(target.getTile());move.setRoadsOnly(false);p.getController().addOrder(move);return;
        }
        local job=::new("scripts/ai/world/orders/dcp_venture_order");job.configure(target,r.Job.Sequence);p.getController().addOrder(job);
    },
    service=function(p,target,sequence,arrived) {
        local D=::DynamicCompanyProfile,key=this.owned(p);if(key==null || p.isInCombat())return false;
        local r=this.row(key),day=D.Runtime.day();
        if(r.Job.Sequence!=sequence || r.Job.Settled)return true;
        if(target==null || !target.isAlive() || target.isIsolated() || !target.isAlliedWith(p)) {
            D.Ventures.cancelPhysical(D.Data,key,day,this.counts(p,r));return true;
        }
        if(target.getID()!=r.Job.Destination || target.getTile().ID!=p.getTile().ID || arrived<=0 || day<arrived+1 || day<r.Job.Due)return false;
        return D.Ventures.completePhysical(D.Data,key,day,this.counts(p,r));
    },
    tick=function() {
        local D=::DynamicCompanyProfile;if(!D.Runtime.writable() || !("Ventures" in D.Data) || !D.Data.Ventures.Enabled)return;
        local day=D.Runtime.day();D.Data.Day=day;D.Ventures.tick(D.Data,day);
        local keys=[];foreach(key,r in D.Data.Ventures.Companies)keys.push(key);keys.sort();
        foreach(key in keys) {
            local r=this.row(key);
            if(r.State=="physical") {
                local p=D.Runtime.unwrap(::World.getEntityByID(r.NativeID));
                if(this.owned(p)!=key){D.Ventures.close(D.Data,key,day,false);continue;}
                if(p.isInCombat())continue;
                this.syncParty(p);p.updatePlayerRelation();
                if(this.owned(p)!=null) {if(!this.dematerialize(p))this.schedule(p);}
                else if(p.isAlive() && p.getTroops().len()==0)p.fadeOutAndDie();
            } else if(r.State=="offscreen")this.materialize(key);
        }
    }
};
