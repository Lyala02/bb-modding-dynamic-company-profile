// Current engine observations only. Reading never reconciles or changes saved history.
::DynamicCompanyProfile.Encounters <- {
    owner=function() {
        local D=::DynamicCompanyProfile;
        if(!D.Ready || D.Loading || D.Data==null)return null;
        local w=D.Runtime.unwrap(::World.State),RT=getroottable();
        if(w==null || w.isInLoadingScreen() || w.getCombatStartTime()!=0 || w.m.CombatProperties!=null)return null;
        if("Tactical" in RT) {
            if(::Tactical.isActive())return null;
            try {if(D.Runtime.unwrap(::Tactical.State)!=null)return null;}catch(e){}
        }
        if(::MSU.Serialization.IsSaving || ::MSU.Serialization.IsLoading)return null;
        local player=D.Runtime.unwrap(w.getPlayer());
        if(player==null || !player.isAlive())return null;
        return {Data=D.Data,Epoch=D.Epoch,Flags=::World.Flags,Assets=::World.Assets,World=w,Player=player,Day=D.Runtime.day(),
            Companies=D.Data.Companies,Charters=D.Data.Rivals.Charters,Living=D.Data.Living,Owners=D.CompanyRuntime.Owners};
    },
    current=function(c) {
        local now=this.owner();
        return now!=null && now.Data==c.Data && now.Epoch==c.Epoch && now.Flags==c.Flags && now.Assets==c.Assets
            && now.World==c.World && now.Player==c.Player && now.Day==c.Day && now.Companies==c.Companies
            && now.Charters==c.Charters && now.Living==c.Living && now.Owners==c.Owners;
    },
    binding=function(c,key,charter,record,party,flags) {
        local D=::DynamicCompanyProfile,k=charter.UID.tostring();
        return c.Charters[key]==charter && charter.State=="live" && charter.UID>1 && charter.NativeID>0
            && k in c.Companies.Records && c.Companies.Records[k]==record && record.UID==charter.UID
            && (record.Owner==D.Rivals.Owner || record.Owner=="dcp_living") && record.Kind=="addon" && record.Status=="active" && record.NativeID==charter.NativeID
            && D.Rivals.Owner+":"+key in c.Companies.Keys && c.Companies.Keys[D.Rivals.Owner+":"+key]==charter.UID
            && k in c.Owners && c.Owners[k]==flags && D.Runtime.unwrap(::World.getEntityByID(charter.NativeID))==party
            && party.getID()==charter.NativeID && party.getFlags()==flags && flags.has("DCP.Charter") && flags.get("DCP.Charter")==key
            && flags.has("DCP.CompanyUID") && flags.get("DCP.CompanyUID")==charter.UID
            && (record.Owner!="dcp_living" || D.LivingRuntime.leased(party)==charter.UID);
    },
    visible=function(c,p) {
        // Check visibility before location or any private party description.
        return p.isAlive() && !p.isInCombat() && !p.isHiddenToPlayer() && c.Player.isAbleToSee(p) && p.isAlliedWithPlayer()
            && c.Player.getTile().getDistanceTo(p.getTile())<=3;
    },
    read=function() {
        try {
            local D=::DynamicCompanyProfile,c=this.owner();if(c==null)return null;
            local rows=[],observed=[];
            foreach(design in D.Rivals.Designs) {
                local key=design.Key,charter=c.Charters[key];
                if(charter.State!="live" || charter.UID==null || charter.NativeID==null)continue;
                local k=charter.UID.tostring();if(!(k in c.Companies.Records) || !(k in c.Owners))continue;
                local r=c.Companies.Records[k],p=D.Runtime.unwrap(::World.getEntityByID(charter.NativeID));if(p==null)continue;
                local flags=p.getFlags();if(!this.binding(c,key,charter,r,p,flags) || !this.visible(c,p))continue;
                local faction=::World.FactionManager.getFaction(p.getFaction());
                local row={UID=charter.UID,Charter=key,Name=D.Runtime.clean(p.getName()),Banner=D.CompanyRuntime.banner(p),
                    Peaceful=p.isAlliedWithPlayer(),Employer=faction==null ? null:D.Runtime.clean(faction.getName())};
                rows.push(row);observed.push({Key=key,Charter=charter,Record=r,Party=p,Flags=flags,Faction=faction,Row=row});
            }
            if(!this.current(c))return null;
            foreach(o in observed) {
                local p=o.Party;
                if(o.Row.UID!=o.Charter.UID || !this.binding(c,o.Key,o.Charter,o.Record,p,o.Flags) || !this.visible(c,p)
                    || p.isAlliedWithPlayer()!=o.Row.Peaceful || D.Runtime.clean(p.getName())!=o.Row.Name
                    || D.CompanyRuntime.banner(p)!=o.Row.Banner)return null;
                local faction=::World.FactionManager.getFaction(p.getFaction());
                if(faction!=o.Faction || (faction==null ? null:D.Runtime.clean(faction.getName()))!=o.Row.Employer)return null;
            }
            if(!this.current(c))return null;
            rows.sort(function(a,b){return a.UID<b.UID ? -1:a.UID>b.UID ? 1:0;});
            return {Epoch=c.Epoch,Day=c.Day,Rows=rows};
        }catch(e){return null;}
    }
};
