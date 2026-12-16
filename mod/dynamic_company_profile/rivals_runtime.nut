local D=::DynamicCompanyProfile;
// The same public facade is used by ordinary providers. Reserve one built-in owner,
// leaving eight external providers and ten external honour definitions available.
D.RivalProvider <- ::CompanyProfile.registerProvider("dcp_rivals");
D.RivalRuntime <- {
    EmployerDepth=0,
    owned=function(p) {
        local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null || !D.Data.Options.Rivals || p==null)return null;
        local key=p.getFlags().get("DCP.Charter");if(typeof key!="string" || !(key in D.Data.Rivals.Charters))return null;
        local r=D.Data.Rivals.Charters[key];
        return r.UID!=null && r.NativeID==p.getID() && r.UID==p.getFlags().get("DCP.CompanyUID") && r.State=="live"
            && D.CompanyRuntime.live(p) ? key : null;
    },
    faction=function(s) {return s.getFactions().len()==1 ? s.getOwner().getID() : s.getFactionOfType(::Const.FactionType.Settlement).getID();},
    banner=function() {
        local D=::DynamicCompanyProfile,used={};used[::World.Assets.getBanner()]<-true;
        foreach(k,r in D.Data.Companies.Records)if(r.Banner!="")used[r.Banner]<-true;
        foreach(b in ::Const.PlayerBanners)if(!(b in used))return b;
        return null;
    },
    site=function() {
        local player=::World.State.getPlayer(),candidates=[];
        foreach(raw in ::World.EntityManager.getSettlements()) {
            local s=::DynamicCompanyProfile.Runtime.unwrap(raw);
            if(!s.isAlive() || s.isIsolated() || !s.isAlliedWithPlayer() || s.getTile().getDistanceTo(player.getTile())<18 || player.isAbleToSee(s))continue;
            if(::World.FactionManager.getFaction(this.faction(s))!=null)candidates.push(s);
        }
        return candidates.len()==0 ? null : candidates[::Math.rand(0,candidates.len()-1)];
    },
    spawn=function(def) {
        local D=::DynamicCompanyProfile,r=D.Data.Rivals.Charters[def.Key],day=D.Runtime.day();
        if(r.State!="pending" || day<def.Day || r.Attempt==day)return false;
        r.Attempt=day;
        if(!D.Rivals.mayRegister(D.Data,D.Rivals.Owner,def.Key) || D.Companies.count(D.Data.Companies)>=16
            || D.Companies.count(D.Data.Companies,"addon")>=12 || D.Data.Companies.Keys.len()>=64)return false;
        local site=this.site(),banner=this.banner();if(site==null || banner==null)return false;
        local epoch=D.Epoch,flags=::World.Flags,p=null;
        try {
            p=::World.spawnEntity("scripts/entity/world/party",site.getTile().Coords);
            p.getFlags().set("DCP.Charter",def.Key);
            p.setName(def.Name);p.setDescription("A chartered mercenary company travelling between friendly settlements.");
            p.setFaction(this.faction(site));p.setFootprintType(::Const.World.FootprintsType.Mercenaries);
            p.getSprite("base").setBrush("world_base_07");p.getSprite("body").setBrush("figure_mercenary_01");p.getSprite("banner").setBrush(banner);
            foreach(role,count in def.Roles)for(local i=0;i<count;i++)D.RivalContent.add(p,role);
            p.setOriginalStrength(p.getStrength());p.getLoot().Money=300;p.getLoot().Ammo=25;p.getLoot().Medicine=10;p.getLoot().ArmorParts=15;
            if(!D.Runtime.current(epoch,flags))throw "DCP campaign changed during rival creation";
            local uid=D.RivalProvider.registerCompany(D.RivalProvider.getContext(),p,def.Key,def.Estimate);
            if(uid==null)throw "DCP rival registration refused";
            r.UID=uid;r.NativeID=p.getID();r.Banner=banner;r.Spawned=day;r.Recruited=day;r.State="live";
            this.schedule(p);return true;
        }catch(e) {
            // A registered or ambiguous party must never be silently replaced.
            if(p!=null && D.Runtime.current(epoch,flags) && p.isAlive() && p.getFlags().get("DCP.Charter")==def.Key && !p.getFlags().has("DCP.CompanyUID"))p.fadeOutAndDie();
            throw e;
        }
    },
    hire=function(p,settlement) {
        local D=::DynamicCompanyProfile,key=this.owned(p);if(key==null || p.isInCombat() || !settlement.isAlive() || settlement.isIsolated()
            || !settlement.isAlliedWith(p) || settlement.getTile().ID!=p.getTile().ID)return false;
        D.Data.Day=D.Runtime.day();local r=D.Data.Rivals.Charters[key],def=D.Rivals.design(key),day=D.Data.Day;
        p.setFaction(this.faction(settlement));p.updatePlayerRelation();
        if(day-r.Recruited<7 || day-r.Spawned<7)return false;
        local counts={};foreach(role,n in def.Roles)counts[role]<-0;
        foreach(t in p.getTroops()){local role=D.RivalContent.role(t);if(!(role in counts))throw "DCP foreign role in charter";counts[role]++;}
        local added=0;
        foreach(role,max in def.Roles) {
            if(counts[role]>max)throw "DCP charter exceeds role cap";
            local dog=D.RivalContent.Roles[role].Dog;
            while(counts[role]<max && added<2 && (dog ? r.UsedDogs<def.Dogs : r.UsedHumans<def.Humans)) {
                D.RivalContent.add(p,role);counts[role]++;added++;if(dog)r.UsedDogs++;else r.UsedHumans++;
            }
        }
        if(added>0)r.Recruited=day;
        return added>0;
    },
    schedule=function(p) {
        local D=::DynamicCompanyProfile;if(this.owned(p)==null || p.isInCombat() || p.getController().hasOrders())return;
        local candidates=[];
        foreach(raw in ::World.EntityManager.getSettlements()) {
            local s=D.Runtime.unwrap(raw);if(s.isAlive() && !s.isIsolated() && s.isAlliedWith(p) && s.getTile().ID!=p.getTile().ID)candidates.push(s);
        }
        if(candidates.len()==0)return;
        local target=candidates[::Math.rand(0,candidates.len()-1)],c=p.getController();
        local wait=::new("scripts/ai/world/orders/wait_order");wait.setTime(30.0);c.addOrder(wait);
        local move=::new("scripts/ai/world/orders/move_order");move.setDestination(target.getTile());move.setRoadsOnly(false);c.addOrder(move);
        local hire=::new("scripts/ai/world/orders/dcp_rival_hire_order");hire.setSettlement(target);c.addOrder(hire);
    },
    tick=function() {
        local D=::DynamicCompanyProfile;if(!D.Runtime.writable() || !D.Data.Options.Rivals)return;
        foreach(def in D.Rivals.Designs)this.spawn(def);
        foreach(key,r in D.Data.Rivals.Charters)if(r.State=="live") {
            local p=D.Runtime.unwrap(::World.getEntityByID(r.NativeID));
            if(this.owned(p)!=null){p.updatePlayerRelation();this.schedule(p);}
        }
    }
};
// The native employer checks hasOrders before assigning move/despawn orders.
// Suppress that admission only while its faction update is running; the charter
// scheduler and every ordinary party still see the actual controller state.
D.MH.hook("scripts/factions/faction",function(q) {
    q.update = @(__original) function(ignoreDelay=false,isNewCampaign=false) {
        local D=::DynamicCompanyProfile,R=D.RivalRuntime,epoch=D.Epoch,previous=R.EmployerDepth;
        R.EmployerDepth++;
        try {local result=__original(ignoreDelay,isNewCampaign);if(D.Epoch==epoch)R.EmployerDepth=previous;return result;}
        catch(e){if(D.Epoch==epoch)R.EmployerDepth=previous;throw e;}
    };
});
D.MH.hook("scripts/ai/world/world_controller",function(q) {
    q.hasOrders = @(__original) function() {
        if(__original())return true;
        local D=::DynamicCompanyProfile,R=D.RivalRuntime;
        return R.EmployerDepth>0 && (R.owned(this.getEntity())!=null || ("VentureRuntime" in D && D.VentureRuntime.owned(this.getEntity())!=null) || ("LivingRuntime" in D && D.LivingRuntime.leased(this.getEntity())!=null));
    };
});
