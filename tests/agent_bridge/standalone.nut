// Standalone engine fixtures. No production counters, dates or reserves assigned.
::DCPStandaloneAudit <- {Fight=null};
local A=::DCPStandaloneAudit,B=::AgentBridge;
A.party <- function(key){local D=::DynamicCompanyProfile,r=D.Data.Rivals.Charters[key];return D.Runtime.unwrap(::World.getEntityByID(r.NativeID));};
A.snapshot <- function(){
    local D=::DynamicCompanyProfile,rows={};
    foreach(key,r in D.Data.Rivals.Charters) {
        local p=r.NativeID==null ? null : this.party(key),troops=[],orders=[];
        if(p!=null && p.isAlive()) {
            foreach(t in p.getTroops())troops.push({Script=t.Script,Strength=t.Strength});
            foreach(o in p.getController().getOrders()) {
                local row={ID=o.m.ID,ClassNameHash=o.ClassNameHash};
                if("TargetSettlement" in o.m && o.m.TargetSettlement!=null)row.Target <- o.m.TargetSettlement.getID();
                // Native Tile.ID is a process-local handle, not saved identity.
                if("TargetTile" in o.m && o.m.TargetTile!=null)row.Destination <- {X=o.m.TargetTile.Coords.X,Y=o.m.TargetTile.Coords.Y};
                if("Time" in o.m)row.Time <- o.m.Time;
                orders.push(row);
            }
        }
        rows[key] <- {Charter=D.Core.copy(r),Troops=troops,Orders=orders,NativeUID=p!=null && p.isAlive() ? p.getFlags().get("DCP.CompanyUID"):null};
    }
    return {Day=D.Runtime.day(),Options=D.Core.copy(D.Data.Options),Default=D.Settings.RivalSetting.getValue(),
        Counters=D.Core.copy(D.Data.Counters),Rows=rows,Companies=D.Core.copy(D.Data.Companies),Summary=::CompanyProfile.getSummary()};
};
B.register("audit.standalone_default",function(args){
    local D=::DynamicCompanyProfile;D.Settings.RivalSetting.set(args.Enabled);
    return {Default=D.Settings.RivalSetting.getValue(),Saved=D.Ready ? D.Data.Options.Rivals:null};
},"any");
B.register("audit.standalone_snapshot",function(args){return ::DCPStandaloneAudit.snapshot();});
B.register("audit.standalone_isolate",function(args){
    // Native World.update can consume an attack callback queued before AI
    // suspension. Hide this disposable player before accelerated calendars.
    local w=::World.State;w.getPlayer().setVisibilityMult(0.0);w.m.AIEngageCallback=null;w.setPause(true);
    return {Fixture="Invisible disposable calendar actor; pending native AI callback cleared before acceleration"};
});
B.register("audit.standalone_population",function(args){
    if("Dossier" in getroottable() || "NarrativeExpansion" in getroottable() || "OldExchangeRuntime" in getroottable())throw "Not standalone composition";
    local D=::DynamicCompanyProfile;::World.EntityManager.manageAIMercenaries();
    local initial=::World.EntityManager.getMercenaries(),native=[];
    foreach(raw in initial){local p=D.Runtime.unwrap(raw);native.push({ID=p.getID(),UID=p.getFlags().get("DCP.CompanyUID"),Strength=p.getStrength()});}
    return {Native=native,State=::DCPStandaloneAudit.snapshot(),PlayerUID=::World.State.getPlayer().getFlags().get("DCP.CompanyUID")};
});
B.register("audit.standalone_wait",function(args){
    ::AgentBridge.waitDay(args.Day,function(w){
        if(::World.Assets.getMoney()<10000)::World.Assets.addMoney(100000);
        if(::World.Assets.getFood()<50){local food=::new("scripts/items/supplies/bread_item");food.setAmount(100);::World.Assets.getStash().add(food);::World.Assets.updateFood();}
        foreach(bro in ::World.getPlayerRoster().getAll())bro.improveMood(5.0,"Disposable accelerated-calendar fixture");
    });return {Queued=::AgentBridge.Jobs.len()};
});
B.register("audit.standalone_reads",function(args){
    local D=::DynamicCompanyProfile,before=D.Core.copy(D.Data);
    for(local i=0;i<10;i++){::CompanyProfile.getSummary();::CompanyProfile.getCompanies();::CompanyProfile.getBenefits();::CompanyProfile.getChronicle();}
    return {Before=before,After=D.Core.copy(D.Data)};
});
B.register("audit.standalone_dog_battle",function(args){
    local A=::DCPStandaloneAudit,D=::DynamicCompanyProfile,B=::AgentBridge,w=::World.State,p=A.party("cinder_hounds"),tile=null,size=::World.getMapSize();
    if(p==null || !p.isAlive() || D.RivalRuntime.owned(p)!="cinder_hounds")throw "Actual live charter missing";
    for(local x=3;x<size.X-3 && tile==null;x+=3)for(local y=3;y<size.Y-3;y+=3){local t=::World.getTileSquare(x,y);
        if([::Const.World.TerrainType.Ocean,::Const.World.TerrainType.Shore,::Const.World.TerrainType.Mountains].find(t.Type)!=null)continue;
        if(::World.getAllEntitiesAtPos(t.Pos,::Const.World.CombatSettings.CombatPlayerDistance*4.0).len()==0){tile=t;break;}}
    if(tile==null)throw "No isolated native fight tile";
    w.getPlayer().setPos(tile.Pos);w.getPlayer().setVisibilityMult(1.0);p.setPos(tile.Pos);p.setVisibilityMult(1.0);p.getController().clearOrders();
    local faction=::World.FactionManager.getFaction(p.getFaction());faction.addPlayerRelation(-faction.getPlayerRelation(),"Disposable native withdrawal fixture");p.updatePlayerRelation();
    A.Fight={Party=p,UID=p.getFlags().get("DCP.CompanyUID"),Before=p.getTroops().slice(0),Counters=D.Core.copy(D.Data.Counters),Score=D.Data.Companies.Records[p.getFlags().get("DCP.CompanyUID").tostring()].Score,Phase=0,Next=0.0,Dogs=0,Move=[]};
    B.TacticalStep=function(state){
        local A=::DCPStandaloneAudit,B=::AgentBridge,f=A.Fight,now=::Time.getRealTimeF();if(::Time.getRound()<1 || now<f.Next)return;
        state.m.IsAIPaused=true;
        if(f.Phase==0){f.Phase=1;return;}
        if(f.Phase==2){
            local players=::World.getPlayerRoster().getAll(),hero=players[0],skill=null;
            foreach(s in hero.getSkills().getAllSkillsOfType(::Const.SkillType.Active))if(s.isAttack()){skill=s;break;}
            if(skill==null)throw "No actual player attack skill";
            foreach(e in ::Tactical.Entities.getAllHostilesAsArray())if(e.isAlive() && e.getWorldTroop()!=null && e.getWorldTroop().Script=="scripts/entity/tactical/humans/dcp_rival_cinder_dog") {
                if(B.unwrap(e.getWorldTroop().Party)!=f.Party)throw "Unbound charter dog";
                e.kill(hero,skill,::Const.FatalityType.None,true);f.Dogs++;
            }
            if(f.Dogs!=2)throw "Expected two actual charter dogs";
            local y=2;
            foreach(bro in players)if(bro.isAlive() && bro.isPlacedOnMap()) {
                while(!::Tactical.getTileSquare(1,y).IsEmpty)y++;
                local move={Done=false,Actor=bro};f.Move.push(move);
                ::Tactical.getNavigator().teleport(bro,::Tactical.getTileSquare(1,y++),function(entity,tag){tag.Done=true;},move,false,3.0);
            }
            f.Phase=3;f.Next=now+0.5;return;
        }
        if(f.Phase==3){foreach(move in f.Move)if(!move.Done)return;foreach(move in f.Move)move.Actor.retreat();f.Phase=4;f.Next=now+1.0;return;}
        if(f.Phase==4 && state.m.TacticalCombatResultScreen.isVisible() && !state.m.TacticalCombatResultScreen.isAnimating()) {
            f.Result <- ::Tactical.Entities.getCombatResult();
            if(f.Result!=::Const.Tactical.CombatResult.PlayerRetreated)throw "Expected actual native withdrawal";
            state.tactical_combat_result_screen_onLeavePressed();f.Phase=5;B.TacticalStep=null;
        }
    };
    B.fixtureBattle(p,"DCPStandaloneDogAudit");return {UID=A.Fight.UID,Before=A.Fight.Before.len()};
});
B.register("audit.standalone_fight_phase",function(args){return ::DCPStandaloneAudit.Fight.Phase;},"owned");
B.register("audit.standalone_fight_finish",function(args){if(::DCPStandaloneAudit.Fight.Phase!=1)throw "Fight not inspected";::DCPStandaloneAudit.Fight.Phase=2;return true;},"owned");
B.register("audit.standalone_dog_result",function(args){
    local A=::DCPStandaloneAudit,D=::DynamicCompanyProfile,f=A.Fight,p=f.Party,r=D.Data.Rivals.Charters.cinder_hounds,survivors=true,dogs=0;
    foreach(t in p.getTroops()){if(f.Before.find(t)==null)survivors=false;if(D.RivalContent.role(t)=="cinder_dog")dogs++;}
    return {Alive=p.isAlive(),UID=r.UID,Before=f.Before.len(),After=p.getTroops().len(),DogsKilled=f.Dogs,DogsRemaining=dogs,SurvivorObjectsRetained=survivors,
        BeforeCounters=f.Counters,AfterCounters=D.Core.copy(D.Data.Counters),BeforeScore=f.Score,AfterScore=D.Data.Companies.Records[f.UID.tostring()].Score,State=r.State,Credit=r.Credit};
});
B.register("audit.standalone_arrival",function(args){
    local A=::DCPStandaloneAudit,D=::DynamicCompanyProfile,p=A.party("cinder_hounds"),target=null;
    foreach(s in ::World.EntityManager.getSettlements())if(s.isAlive() && !s.isIsolated() && s.isAlliedWith(p)){target=s;break;}
    if(target==null)throw "No friendly charter destination";
    local before=p.getTroops().slice(0),r=D.Data.Rivals.Charters.cinder_hounds,used={Humans=r.UsedHumans,Dogs=r.UsedDogs};
    p.setPos(target.getPos());p.getController().clearOrders();local order=::new("scripts/ai/world/orders/dcp_rival_hire_order");order.setSettlement(target);p.getController().addOrder(order);
    local executed=order.onExecute(p,false),retained=true;foreach(t in before)if(p.getTroops().find(t)==null)retained=false;
    return {Executed=executed,Consumed=p.getController().getOrders().find(order)==null,Target=target.getID(),Day=D.Runtime.day(),Before=before.len(),After=p.getTroops().len(),UsedBefore=used,UsedDogs=r.UsedDogs,UsedHumans=r.UsedHumans,Retained=retained};
});
