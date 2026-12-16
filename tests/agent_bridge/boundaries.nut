// Optional second external plugin for the pressure/encounter batch.
::DCPBridgeBoundaries <- {Providers=[::DCPBridgeAudit.Provider],Sources=[],Battle=null};
local A=::DCPBridgeBoundaries,B=::AgentBridge;
for(local i=1;i<8;i++)A.Providers.push(::CompanyProfile.registerProvider("bridge_pressure_"+i));
B.register("audit.pressure",function(args){
    local a=::DCPBridgeBoundaries,D=::DynamicCompanyProfile,before=D.Core.copy(D.Data.Counters),people=[];
    foreach(row in ::CompanyProfile.getSummary().Members){people.push({UID=row.UID,Name=row.Name,DossierUID=row.DossierUID});if(people.len()==3)break;}
    if(people.len()!=3)throw "Pressure fixture needs three real observed members";
    local firstName=people[0].Name,start=D.Data.NextRow;
    foreach(owner,api in a.Providers){local context=api.getContext();
        for(local i=0;i<128;i++){
            if(!api.recordStory(context,{Instance="pressure_"+i,Title="Bounded storage fixture",Text="An explicitly synthetic provider observation.",Participants=people}))throw "Story quota refused within declared capacity";
        }
        if(api.recordStory(context,{Instance="overflow",Title="Overflow",Text="Refused fixture.",Participants=people}))throw "Story quota overflow accepted";
        if(api.recordStory(context,{Instance="pressure_0",Title="Duplicate",Text="Refused fixture.",Participants=people}))throw "Pruned key replayed";
    }
    local participants=0;foreach(row in D.Data.History)participants+=row.Participants.len();
    if(D.Data.NextRow!=start+1024 || D.Data.History.len()>512 || participants>1024 || participants<1020)throw "Native bounded provider pressure mismatch";
    foreach(key,value in before)if(D.Data.Counters[key]!=value)throw "Provider storage pressure changed gameplay counters";
    local bro=::World.getPlayerRoster().getAll()[0];bro.setName("A Renamed Roadside Witness");
    foreach(row in D.Data.History)foreach(person in row.Participants)if(person.UID==people[0].UID && person.Name!=firstName)throw "Historical participant renamed retroactively";
    return {Synthetic=true,RowsAdded=1024,Retained=D.Data.History.len(),Participants=participants,Counters=before,HistoricalName=firstName,ActualNewName=bro.getName()};
});
B.register("audit.mirror_prepare",function(args){
    local a=::DCPBridgeBoundaries,r=::World.getTemporaryRoster();
    while(::World.getPlayerRoster().getSize()<8){
        local b=r.create("scripts/entity/tactical/player");b.setStartValuesEx(["farmhand_background"]);b.setTitle("");
        ::World.getPlayerRoster().add(b);r.clear();b.onHired();
    }
    foreach(i,b in ::World.getPlayerRoster().getAll()){
        b.setName("Bridge Mirror Witness "+i);b.setTitle("");
        if(i==0 && !b.getSkills().hasSkill("trait.determined"))b.getSkills().add(::new("scripts/skills/traits/determined_trait"));
        if(i==1 && !b.getSkills().hasSkill("perk.gifted"))b.getSkills().add(::new("scripts/skills/perks/perk_gifted"));
        b.getSkills().update();
    }
    ::World.Assets.addMoney(100000); // Declared upkeep fixture, unrelated to contract income.
    return {NativeRoster=::World.getPlayerRoster().getSize(),Fixture="Five actual native hires; Determined/Gifted and upkeep money supplied, no company counters assigned"};
});
B.register("audit.pressure_replay",function(args){
    local api=::DCPBridgeBoundaries.Providers[0],people=[];
    foreach(row in ::CompanyProfile.getSummary().Members){people.push({UID=row.UID,Name=row.Name,DossierUID=row.DossierUID});if(people.len()==3)break;}
    return {Accepted=api.recordStory(api.getContext(),{Instance="pressure_0",Title="Pruned replay",Text="Refused historical-key fixture.",Participants=people})};
});
B.register("audit.mirror_enter",function(args){
    local a=::DCPBridgeBoundaries,N=::NarrativeExpansion,D=::DynamicCompanyProfile;
    if(!N.Mirror.available())throw "Native Mirror eligibility unavailable";
    a.Sources=[];
    foreach(b in N.Mirror.players())a.Sources.push({Name=b.getNameOnly(),UID=b.getFlags().get("DCP.UID"),PersonalUID=::Dossier.get(b).UID,Level=b.getLevel(),Pending=b.getLevelUps(),Mood=b.getMoodState(),Gifted=b.getSkills().hasSkill("perk.gifted"),Determined=b.getSkills().hasSkill("trait.determined"),Battles=b.getLifetimeStats().Battles});
    a.Before <- D.Core.copy(D.Data.Counters);
    local location=null;
    foreach(raw in ::World.EntityManager.getLocations()){local l=D.Runtime.unwrap(raw);if(l.getTypeID()=="location.ne_third_witness")location=l;}
    local placed=false;
    if(location==null){
        local size=::World.getMapSize(),tile=null;
        for(local x=2;x<size.X-2 && tile==null;x++)for(local y=2;y<size.Y-2;y++){
            local t=::World.getTileSquare(x,y);if(t.Type!=::Const.World.TerrainType.Hills)continue;
            local far=true;foreach(town in ::World.EntityManager.getSettlements())if(t.getDistanceTo(town.getTile())<10)far=false;
            if(far && ::World.getAllEntitiesAtPos(t.Pos,1.0).len()==0){tile=t;break;}
        }
        if(tile==null)throw "No valid remote native hill for declared location fixture";
        location=::World.spawnLocation("scripts/entity/world/locations/ne_third_witness_location",tile.Coords);location.onSpawned();placed=true;
    }
    location.setDiscovered(true);
    ::World.State.getPlayer().setPos(location.getTile().Pos);
    ::AgentBridge.withEvent(function(){return ::World.State.enterLocation(location);});
    return {Location=location.getID(),LocationPlacementFixture=placed,Sources=a.Sources,Before=a.Before};
});
B.register("audit.mirror_arm",function(args){
    local a=::DCPBridgeBoundaries;a.Battle={Phase=0,Observed=null,Next=0.0};
    ::AgentBridge.TacticalStep=function(state){
        local a=::DCPBridgeBoundaries,f=a.Battle,now=::Time.getRealTimeF();
        if(now<f.Next || ::Time.getRound()<1)return;
        if(f.Phase==0){
            if(state.m.StrategicProperties.CombatID!=::NarrativeExpansion.Mirror.ID)throw "Foreign tactical context";
            local enemies=::Tactical.Entities.getAllHostilesAsArray(),counts={};
            if(enemies.len()!=a.Sources.len()*2)throw "Native reflection count";
            foreach(e in enemies){
                local source=null;foreach(row in a.Sources)if(row.Name==e.getName())source=row;
                if(source==null || e.getLevel()!=source.Level || e.getMoodState()!=source.Mood)throw "Native reflected level/mood context";
                if(e.getSkills().hasSkill("trait.determined")!=source.Determined || e.getSkills().hasSkill("perk.gifted")!=source.Gifted)throw "Native reflected required traits";
                if(source.Gifted && !e.getSkills().getSkillByID("perk.gifted").m.IsApplied)throw "Native NPC Gifted reapplied";
                if(e.getFlags().has("DCP.UID") || e.getFlags().has("DCD.UID") || "DCDData" in e.m)throw "Reflection gained campaign identity";
                if(!(source.Name in counts))counts[source.Name] <- 0;counts[source.Name]++;
            }
            foreach(name,count in counts)if(count!=2)throw "Reflection front mismatch";
            foreach(b in ::World.getPlayerRoster().getAll())foreach(source in a.Sources)if(source.PersonalUID==::Dossier.get(b).UID && (b.getLevel()!=source.Level || b.getLevelUps()!=source.Pending))throw "Source progression changed during native projection";
            if(::DynamicCompanyProfile.Data.Counters.hires!=a.Before.hires)throw "Reflections counted as company hires";
            f.Observed={Round=::Time.getRound(),Sources=a.Sources.len(),Reflections=enemies.len(),Counts=counts,CompanyHires=::DynamicCompanyProfile.Data.Counters.hires};
            f.Phase=1;return;
        }
        if(f.Phase==2){
            local killer=::World.getPlayerRoster().getAll()[0];
            foreach(e in ::Tactical.Entities.getAllHostilesAsArray())if(e.isAlive())e.kill(killer,null,::Const.FatalityType.None,true);
            f.Phase=3;f.Next=now+2.0;return;
        }
        if(f.Phase==3 && state.m.TacticalCombatResultScreen.isVisible() && !state.m.TacticalCombatResultScreen.isAnimating()){
            state.tactical_combat_result_screen_onLeavePressed();f.Phase=4;::AgentBridge.TacticalStep=null;
        }
    };
    return {Armed=true};
});
B.register("audit.mirror_status",function(args){local a=::DCPBridgeBoundaries;return a.Battle==null ? null:{Phase=a.Battle.Phase,Observed=a.Battle.Observed};},"owned");
B.register("audit.mirror_finish",function(args){if(::DCPBridgeBoundaries.Battle.Phase!=1)throw "Native reflection observation not complete";::DCPBridgeBoundaries.Battle.Phase=2;return {Requested=true};},"owned");
