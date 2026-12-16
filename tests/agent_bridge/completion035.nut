// Focused live completion. Setup supplies native actors/renown, never DCP counters or rank state.
::DCP035Complete <- {Provider=::CompanyProfile.registerProvider("completion034"),SkipDay=null,SkippedCalls=0,Calls={},Fight=null,
    require=function(ok,label){if(!ok)throw "DCP035 completion: "+label;},
    snapshot=function(){local D=::DynamicCompanyProfile;return {Base=::DCP034Audit.snapshot(),Renown=::World.Assets.getBusinessReputation(),
        Benefits=::CompanyProfile.getBenefits(),Report=D.Core.copy(D.Data.Companies.Current),Honours=D.Core.copy(D.Data.Honours),
        Fallen=::World.Statistics.getFallen().len(),SkippedCalls=this.SkippedCalls,SkipDay=this.SkipDay};},
    party=function(tile,faction,name){
        local p=::World.spawnEntity("scripts/entity/world/party",tile.Coords);p.setName(name);p.setFaction(faction);p.updatePlayerRelation();p.getController().clearOrders();
        local t=clone ::Const.World.Spawn.Troops.BanditThug;t.Variant<-0;t.Name<-"";t.Faction<-faction;t.Party<-::WeakTableRef(p);p.getTroops().push(t);return p;
    }
};
local A=::DCP035Complete,B=::AgentBridge,D=::DynamicCompanyProfile,originalUpdate=D.Benefits.update;
// Declare a one-day observer outage while the unmodified native clock advances.
D.Benefits.update=function(data,day,renown){
    local A=::DCP035Complete,D=::DynamicCompanyProfile;
    if(data==D.Data && day==A.SkipDay){A.SkippedCalls++;return;}
    local result=originalUpdate.call(this,data,day,renown);
    if(data==D.Data)A.Calls[day.tostring()]<-{Day=day,Renown=renown,Top=D.Core.copy(data.RankBenefits.Top),Lead=D.Core.copy(data.RankBenefits.Lead)};
    return result;
}.bindenv(D.Benefits);
B.register("complete.snapshot",function(args){return ::DCP035Complete.snapshot();});
B.register("complete.rank_setup",function(args){
    local A=::DCP035Complete,D=::DynamicCompanyProfile,f=::World.FactionManager.getFactionOfType(::Const.FactionType.Settlement),sites=::World.EntityManager.getSettlements(),uids=[];
    // Native input fixture avoids awarding Steam renown achievements through addBusinessReputation.
    ::World.Assets.m.BusinessReputation=7500;
    for(local i=0;i<4;i++){
        local p=A.party(sites[i].getTile(),f.getID(),"Supplied rank competitor "+(i+1));
        local uid=A.Provider.registerCompany(A.Provider.getContext(),p,"rank_"+i,1000);A.require(uid!=null,"public real-party registration");uids.push(uid);
    }
    ::World.EntityManager.manageAIMercenaries();return {SyntheticNativeInputs=true,CompanyUIDs=uids,Renown=::World.Assets.getBusinessReputation()};
});
B.register("complete.outage",function(args){::DCP035Complete.SkipDay=args.Day;return {SkipDay=args.Day};});
B.register("complete.renown",function(args){::World.Assets.m.BusinessReputation=args.Value;return {SuppliedNativeRenown=::World.Assets.getBusinessReputation()};});
B.register("complete.readonly",function(args){
    local D=::DynamicCompanyProfile,before=D.Core.copy(D.Data.RankBenefits);
    for(local i=0;i<20;i++){::CompanyProfile.getBenefits();::CompanyProfile.getSummary();::CompanyProfile.getCompanies();}
    return {Before=before,After=D.Core.copy(D.Data.RankBenefits)};
});
B.register("complete.death_start",function(args){
    local A=::DCP035Complete,D=::DynamicCompanyProfile,w=::World.State,temp=::World.getTemporaryRoster(),roster=::World.getPlayerRoster(),used={};
    A.require(temp.getSize()==0,"unoccupied temporary roster");foreach(b in roster.getAll())used[b.getPlaceInFormation().tostring()]<-true;
    local victim=temp.create("scripts/entity/tactical/player");victim.setStartValuesEx(["militia_background"]);victim.setName("Disposable native death witness");
    for(local slot=0;slot<18;slot++)if(!(slot.tostring() in used)){victim.setPlaceInFormation(slot);break;}
    roster.add(victim);temp.remove(victim);victim.onHired();
    victim.updateAchievement<-function(id,current,maximum){}; // Session actor only; do not advance Steam death achievements.
    local obituary=victim.getObituaryInfo;
    victim.getObituaryInfo=function(skill,killer,fatality){
        local A=::DCP035Complete,D=::DynamicCompanyProfile;D.Runtime.refresh();
        A.require(D.Runtime.RosterDepth>0 && A.Fight.UID.tostring() in D.Data.Members,"reentrant death refresh retains terminal ownership");
        A.Fight.Reentrant=true;return obituary.call(this,skill,killer,fatality);
    }.bindenv(victim);
    local tile=null,size=::World.getMapSize();
    for(local x=3;x<size.X-3 && tile==null;x+=3)for(local y=3;y<size.Y-3;y+=3){local t=::World.getTileSquare(x,y);
        if([::Const.World.TerrainType.Ocean,::Const.World.TerrainType.Mountains,::Const.World.TerrainType.Shore].find(t.Type)!=null)continue;
        if(::World.getAllEntitiesAtPos(t.Pos,::Const.World.CombatSettings.CombatPlayerDistance*4.0).len()==0){tile=t;break;}}
    A.require(tile!=null,"isolated native encounter tile");w.getPlayer().setPos(tile.Pos);w.m.AIEngageCallback=null;
    local enemy=A.party(tile,::World.FactionManager.getFactionOfType(::Const.FactionType.Bandits).getID(),"Disposable native death opponent");
    A.Fight={Phase=0,Next=0.0,UID=victim.getFlags().get("DCP.UID"),Victim=victim,Reentrant=false,Before=D.Core.copy(D.Data.Counters),FallenBefore=::World.Statistics.getFallen().len(),Enemy=enemy};
    B.TacticalStep=function(state){
        local A=::DCP035Complete,D=::DynamicCompanyProfile,f=A.Fight,now=::Time.getRealTimeF();if(::Time.getRound()<1 || now<f.Next)return;
        state.m.IsAIPaused=true;
        if(f.Phase==0){A.require(f.Victim.isPlacedOnMap(),"death witness actually deployed");f.Phase=1;return;}
        if(f.Phase==2){
            local enemies=::Tactical.Entities.getAllHostilesAsArray(),killer=enemies[0],skill=null;
            foreach(s in killer.getSkills().getAllSkillsOfType(::Const.SkillType.Active))if(s.isAttack()){skill=s;break;}
            A.require(skill!=null,"real opponent attack skill");f.Victim.kill(killer,skill,::Const.FatalityType.Decapitated,true);
            A.require(f.Reentrant && D.Runtime.RosterDepth==0 && D.Data.Counters.fallen==f.Before.fallen+1 && D.Data.Counters.departed==f.Before.departed,"actual death has one fallen record and no unknown departure");
            A.require(::World.Statistics.getFallen().len()==f.FallenBefore+1,"native fallen list independently records death");
            local hero=::World.getPlayerRoster().getAll()[0];foreach(e in enemies)if(e.isAlive())e.kill(hero,null,::Const.FatalityType.None,true);
            f.Phase=3;f.Next=now+2.0;return;
        }
        if(f.Phase==3 && state.m.TacticalCombatResultScreen.isVisible() && !state.m.TacticalCombatResultScreen.isAnimating()){
            f.Result<-::Tactical.Entities.getCombatResult();state.tactical_combat_result_screen_onLeavePressed();f.Phase=4;::AgentBridge.TacticalStep=null;
        }
    };
    B.fixtureBattle(enemy,"DCP035CompletionDeath");return {UID=A.Fight.UID,Before=A.Fight.Before};
});
B.register("complete.death_phase",function(args){return ::DCP035Complete.Fight.Phase;},"owned");
B.register("complete.death_finish",function(args){local A=::DCP035Complete;A.require(A.Fight.Phase==1,"battle ready for driver settlement");A.Fight.Phase=2;return true;},"owned");
B.register("complete.death_result",function(args){
    local A=::DCP035Complete,D=::DynamicCompanyProfile,f=A.Fight;D.Core.validate(D.Data);
    A.require(f.Phase==4 && f.Reentrant && D.Runtime.RosterDepth==0 && D.Data.Counters.fallen==f.Before.fallen+1 && D.Data.Counters.departed==f.Before.departed,"settled death counters");
    A.require(!(f.UID.tostring() in D.Data.Members) && !f.Victim.getFlags().has("DCP.UID"),"terminal actor identity cleared");
    return {UID=f.UID,Reentrant=f.Reentrant,Before=f.Before,After=D.Core.copy(D.Data.Counters),NativeFallenBefore=f.FallenBefore,NativeFallenAfter=::World.Statistics.getFallen().len(),RosterDepth=D.Runtime.RosterDepth};
});
B.register("complete.unwind",function(args){
    local D=::DynamicCompanyProfile,caught=false;
    try{D.Runtime.rosterCall(function(){throw "supplied completion fault";});}catch(e){caught=e=="supplied completion fault";}
    ::DCP035Complete.require(caught && D.Runtime.RosterDepth==0,"native VM exception scope restored");return {FaultCaught=caught,Depth=D.Runtime.RosterDepth};
});
B.register("complete.exchange_display",function(args){
    local O=::OldExchangeRuntime,c=O.Store.capture(),s=c.State,town=null,day=O.Native.day();
    foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer()){town=t;break;}
    ::DCP035Complete.require(town!=null,"allied Exchange anchor");::World.State.getPlayer().setPos(town.getTile().Pos);
    if(!s.Unlocked)O.Core.intro(s,day,true);s.Expires=0;s.NextVisit=day;s.BrokerDue=day;
    ::DCP035Complete.require(O.Core.open(s,day,town.getID(),town.getName(),0),"supplied display appointment");O.Native.prepareStock(s);O.Store.save(c,s);
    return {SyntheticAppointment=true,Opened=O.UI.open(),Day=day};
});
