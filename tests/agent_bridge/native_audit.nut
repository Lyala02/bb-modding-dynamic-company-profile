// Disposable native integration fixtures; never part of a production ZIP.
::DCPNativeAudit <- {Provider=::CompanyProfile.registerProvider("native_audit"),Battle=null};
local A=::DCPNativeAudit,B=::AgentBridge;
B.register("audit.battle_start",function(args){
    local a=::DCPNativeAudit,w=::World.State,D=::DynamicCompanyProfile;
    local tile=null,size=::World.getMapSize();
    for(local x=3;x<size.X-3 && tile==null;x+=3)for(local y=3;y<size.Y-3;y+=3){
        local t=::World.getTileSquare(x,y);
        if([::Const.World.TerrainType.Ocean,::Const.World.TerrainType.Mountains,::Const.World.TerrainType.Shore].find(t.Type)!=null)continue;
        if(::World.getAllEntitiesAtPos(t.Pos,::Const.World.CombatSettings.CombatPlayerDistance*4.0).len()==0){tile=t;break;}
    }
    if(tile==null)throw "No isolated battle fixture position";
    w.getPlayer().setPos(tile.Pos);
    local ally=::World.spawnEntity("scripts/entity/world/party",tile.Coords),enemy=::World.spawnEntity("scripts/entity/world/party",tile.Coords);
    local alliedFaction=::World.FactionManager.getFactionOfType(::Const.FactionType.Settlement);
    alliedFaction.addPlayerRelation(100-alliedFaction.getPlayerRelation(),"Disposable native fixture");
    ally.setName("Native audit allied company");ally.setFaction(alliedFaction.getID());ally.updatePlayerRelation();
    enemy.setName("Native audit hostile party");enemy.setFaction(::World.FactionManager.getFactionOfType(::Const.FactionType.Bandits).getID());
    foreach(party in [ally,enemy]){
        party.getController().clearOrders();party.setVisibilityMult(1.0);
        local troop=clone ::Const.World.Spawn.Troops.BanditThug;
        troop.Variant <- 0;troop.Name <- "";troop.Faction <- party.getFaction();troop.Party <- ::WeakTableRef(party);
        party.getTroops().push(troop);
    }
    local uid=a.Provider.registerCompany(a.Provider.getContext(),ally,"ally",500);
    if(uid==null)throw "Public native party registration refused";
    a.Battle={UID=uid,Ally=ally,Enemy=enemy,Player=w.getPlayer(),Before=D.Core.copy(D.Data.Companies.Records[uid.tostring()]),Phase=0,Next=0.0};
    B.TacticalStep=function(state){
        local f=::DCPNativeAudit.Battle,now=::Time.getRealTimeF();
        if(::Time.getRound()<1 || now<f.Next)return;
        state.m.IsAIPaused=true;
        if(f.Phase==0){f.Phase=1;return;}
        if(f.Phase==2){
            foreach(e in ::Tactical.Entities.getAllHostilesAsArray())if(e.isAlive())e.kill(::World.getPlayerRoster().getAll()[0],null,::Const.FatalityType.None,true);
            f.Phase=3;f.Next=now+2.0;return;
        }
        if(f.Phase==3 && state.m.TacticalCombatResultScreen.isVisible() && !state.m.TacticalCombatResultScreen.isAnimating()){
            f.Result <- ::Tactical.Entities.getCombatResult();state.tactical_combat_result_screen_onLeavePressed();f.Phase=4;::AgentBridge.TacticalStep=null;
        }
    };
    B.fixtureBattle(enemy,"DCPNativeAudit");
    foreach(party in w.m.PartiesInCombat)if(B.unwrap(party)==B.unwrap(w.getPlayer()))throw "Player world entity admitted to native NPC cleanup";
    return {UID=uid,Before=a.Battle.Before};
});
B.register("audit.battle_status",function(args){local f=::DCPNativeAudit.Battle;return f==null ? null:{Phase=f.Phase,UID=f.UID};},"owned");
B.register("audit.battle_finish",function(args){local f=::DCPNativeAudit.Battle;if(f==null || f.Phase!=1)throw "Battle observation not ready";f.Phase=2;return true;},"owned");
B.register("audit.company_record",function(args){local D=::DynamicCompanyProfile;return D.Data.Companies.Records[args.UID.tostring()];});
