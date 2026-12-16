return function(check) {
    local D=::DynamicCompanyProfile,C=D.Core,oldData=D.Data,oldEpoch=D.Epoch,oldReady=D.Ready,oldLoading=D.Loading,
        oldWorld=::World,oldTactical=::Tactical,oldOwners=D.CompanyRuntime.Owners,oldDay=::TestDay,
        hadSerialization="Serialization" in ::MSU,oldSerialization=hadSerialization ? ::MSU.Serialization:null;
    ::MSU.Serialization <- {IsSaving=false,IsLoading=false};
    ::Tactical={State=null,isActive=function(){return false;}};
    local entities={},faction={Name="The [Known] Employer",getName=function(){return this.Name;}},visible=true,loading=false,combat=0;
    local player={isAlive=function(){return true;},isAbleToSee=function(p){return visible;},getTile=function(){return {getDistanceTo=function(t){return t.Distance;}};}};
    local w={m={CombatProperties=null,EventVisible=true,MenuStack={Backsteps=true}},isInLoadingScreen=function(){return loading;},getCombatStartTime=function(){return combat;},getPlayer=function(){return player;}};
    ::World={State=w,Flags=flags(),Assets={},getTime=function(){return {Days=::TestDay};},getEntityByID=function(id){return id in entities ? entities[id]:null;},
        FactionManager={getFaction=function(id){return id==1 ? faction:null;}}};
    D.Data=C.fresh(1,{Schema=1,Rivals=true,RankPay=false});D.Data.Day=60;::TestDay=60;D.Ready=true;D.Loading=false;D.Epoch=91;D.CompanyRuntime.Owners={};
    local parties=[],keys=["red_account","pale_sashes","iron_measure","cinder_hounds"];
    foreach(i,key in keys) {
        local id=100+i,def=D.Rivals.design(key),banner="banner_0"+(i+1),uid=D.Companies.register(D.Data.Companies,D.Rivals.Owner,"addon",id,def.Name,banner,def.Day,1000,key),f=flags();
        f.set("DCP.CompanyUID",uid);f.set("DCP.Charter",key);
        local r=D.Data.Rivals.Charters[key];r.State="live";r.UID=uid;r.NativeID=id;r.Banner=banner;r.Spawned=def.Day;r.Attempt=def.Day;r.Recruited=def.Day;
        local p={ID=id,Flags=f,Alive=true,Combat=false,Hidden=false,Distance=3,Name=def.Name,Banner=banner,Peaceful=true,Faction=1,Reads=0,AfterName=null,
            getID=function(){return this.ID;},getFlags=function(){return this.Flags;},isAlive=function(){return this.Alive;},isInCombat=function(){return this.Combat;},
            isHiddenToPlayer=function(){return this.Hidden;},getTile=function(){if(this.Hidden)throw "Hidden location read";return {Distance=this.Distance};},
            getName=function(){this.Reads++;if(this.AfterName!=null)this.AfterName();return this.Name;},getBanner=function(){return this.Banner;},
            getFaction=function(){return this.Faction;},isAlliedWithPlayer=function(){return this.Peaceful;}};
        entities[id] <- p;parties.push(p);D.CompanyRuntime.Owners[uid.tostring()] <- f;
    }
    local wire=function(data){local packed=D.CompactCodec.pack(data),out="";foreach(chunk in packed.Chunks)out+=chunk;return out;};
    C.validate(D.Data);local encoded=wire(D.Data),rawFlags=clone ::World.Flags.m,owners=D.CompanyRuntime.Owners;
    check(::CompanyProfile.APIVersion==1 && ::CompanyProfile.hasCapability("company_observed_encounters_v1"),"observed capability remains additive API1");
    local result=::CompanyProfile.getObservedEncounters();
    check(result!=null && result.Epoch==91 && result.Day==60 && result.Rows.len()==4,"paused event modal permits four positively visible authored observations");
    for(local i=0;i<4;i++) {
        local r=result.Rows[i];C.fields(r,["UID","Charter","Name","Banner","Peaceful","Employer"]);
        check(r.UID==i+2 && r.Charter==keys[i] && r.Peaceful && r.Employer=="The  Known  Employer","detached rows are UID sorted and employer text is plain");
    }
    result.Rows[0].Name="Consumer edit";result.Rows.clear();
    check(::CompanyProfile.getObservedEncounters().Rows[0].Name=="The Red Account" && wire(D.Data)==encoded,"consumer mutations never reach live ledger or future snapshots");
    local p=parties[0],charter=D.Data.Rivals.Charters.red_account,uid=charter.UID,k=uid.tostring();
    p.Hidden=true;p.Reads=0;check(::CompanyProfile.getObservedEncounters().Rows.len()==3 && p.Reads==0,"hidden party exposes no description or tile");p.Hidden=false;
    visible=false;check(::CompanyProfile.getObservedEncounters().Rows.len()==0,"engine sight is independently required");visible=true;
    p.Distance=4;check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"nearby boundary excludes fourth hex");p.Distance=3;
    p.Alive=false;check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"dead entity is never an encounter");p.Alive=true;
    p.Combat=true;check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"native combatant is excluded");p.Combat=false;
    p.Peaceful=false;p.Reads=0;check(::CompanyProfile.getObservedEncounters().Rows.len()==3 && p.Reads==0,"native current hostility excludes the party before description reads");p.Peaceful=true;
    p.Faction=0;check(::CompanyProfile.getObservedEncounters().Rows[0].Employer==null,"unknown employer remains null");p.Faction=1;
    p.Flags.set("DCP.CompanyUID",uid+1);check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"reused native identity with wrong company UID refused");p.Flags.set("DCP.CompanyUID",uid);
    p.Flags.set("DCP.Charter","pale_sashes");check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"wrong authored charter refused");p.Flags.set("DCP.Charter","red_account");
    local saved=p.Flags;p.Flags=flags();p.Flags.set("DCP.CompanyUID",uid);p.Flags.set("DCP.Charter","red_account");
    check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"copied flags cannot replace exact known owner");p.Flags=saved;
    delete owners[k];check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"read never reacquires an absent positive runtime binding");owners[k] <- saved;
    charter.State="unknown";check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"unknown/offscreen identity excluded");charter.State="live";
    local record=D.Data.Companies.Records[k];record.Status="destroyed";check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"destroyed ledger binding excluded");record.Status="active";
    delete entities[p.ID];check(::CompanyProfile.getObservedEncounters().Rows.len()==3,"missing native registry identity excluded");entities[p.ID] <- p;
    foreach(mode in ["loading","saving","tactical","combat","properties","unready","dataload"]) {
        if(mode=="loading")loading=true;else if(mode=="saving")::MSU.Serialization.IsSaving=true;
        else if(mode=="tactical")::Tactical.State={};else if(mode=="combat")combat=1;else if(mode=="properties")w.m.CombatProperties={};
        else if(mode=="unready")D.Ready=false;else D.Loading=true;
        check(::CompanyProfile.getObservedEncounters()==null,"unsafe native mode refuses whole read: "+mode);
        loading=false;::MSU.Serialization.IsSaving=false;::Tactical.State=null;combat=0;w.m.CombatProperties=null;D.Ready=true;D.Loading=false;
    }
    p.AfterName=function(){p.Peaceful=false;};check(::CompanyProfile.getObservedEncounters()==null,"party becoming hostile during a read refuses the entire snapshot");p.AfterName=null;p.Peaceful=true;
    p.AfterName=function(){D.Epoch++;};check(::CompanyProfile.getObservedEncounters()==null,"getter changing epoch refuses entire snapshot");p.AfterName=null;D.Epoch=91;
    local worldFlags=::World.Flags;p.AfterName=function(){::World.Flags=flags();};check(::CompanyProfile.getObservedEncounters()==null,"getter changing campaign flags refuses entire snapshot");p.AfterName=null;::World.Flags=worldFlags;
    local data=D.Data;p.AfterName=function(){D.Data=clone data;};check(::CompanyProfile.getObservedEncounters()==null,"getter changing data owner refuses entire snapshot");p.AfterName=null;D.Data=data;
    p.Name="<unsafe>[tag]";check(::CompanyProfile.getObservedEncounters().Rows[0].Name==" unsafe  tag ","current text is sanitized rather than interpreting provider markup");p.Name="The Red Account";
    check(wire(D.Data)==encoded && D.CompanyRuntime.Owners==owners && ::World.Flags.m.len()==rawFlags.len(),"all observation calls leave full serialized state and native owner flags untouched");
    D.Data=oldData;D.Epoch=oldEpoch;D.Ready=oldReady;D.Loading=oldLoading;D.CompanyRuntime.Owners=oldOwners;::World=oldWorld;::Tactical=oldTactical;::TestDay=oldDay;
    if(hadSerialization)::MSU.Serialization=oldSerialization;else delete ::MSU.Serialization;
};
