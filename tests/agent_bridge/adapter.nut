// External developer plugin. Never included in the normal mod package.
local B=::AgentBridge;
::DCPBridgeAudit <- {Provider=::CompanyProfile.registerProvider("bridge_audit"),Personal=null,StaleContext=null,StaleHandle=null};
local A=::DCPBridgeAudit;
A.Provider.defineHonour("witness",{Name="A Witness to the Road",Description="Developer fixture: three accepted observations.",Goal=3,Tier="Common",Icon="ui/icons/contract_scroll.png"});
if("Dossier" in getroottable()){
    A.Personal=::Dossier.getExtension("mod_bridge_audit",1);
    A.Personal.registerStoryDistinction("mod_bridge_audit:fixture",{Name="Roadside Witness",Description="Developer fixture definition.",Flavor="",Icon="",Tier="Common",Hidden=true,Title="",Benefit=""});
}
A.outcome <- function(){return {Event="mod_bridge_audit:departure",Choice="mod_bridge_audit:leave",Instance="mod_bridge_audit:departure_1",Title="A Different Road",Text="He took his share and went his own way.",Participants=[],Item=""};};
A.capture <- function(){
    local rows=[],D=::DynamicCompanyProfile;
    foreach(b in ::World.getPlayerRoster().getAll()){
        local row={ID=b.getID(),Name=b.getName(),DCP=b.getFlags().get("DCP.UID"),Guest=b.isGuest(),Alive=b.isAlive(),Traits=[]};
        foreach(s in b.getSkills().getAllSkillsOfType(::Const.SkillType.Trait))row.Traits.push(s.getID());
        row.Traits.sort();
        if("Dossier" in getroottable()){local data=::Dossier.get(b);row.DCD <- data.UID;row.Counters <- data.Counters;row.Recruitment <- data.Recruitment;}
        rows.push(row);
    }
    local result={Name=::World.Assets.getName(),Money=::World.Assets.getMoney(),MoneyType=typeof ::World.Assets.getMoney(),Ironman=::World.Assets.isIronman(),Roster=rows,Summary=::CompanyProfile.getSummary(),Companies=::CompanyProfile.getCompanies(),Stories=::CompanyProfile.getChronicle(0,"stories"),NECompleted=::World.Flags.get("NEStage1.Stranger.Completed"),NEStatus=::World.Flags.get("NEStage1.Stranger.ChoiceStatus")};
    if("OldExchangeRuntime" in getroottable())result.Account <- ::OldExchangeRuntime.Store.capture().State;
    if("Dossier" in getroottable())result.Former <- ::DynamicCharacterDossier.FormerArchive.count(::DynamicCharacterDossier.FormerBrothers.current());
    return result;
};
B.register("audit.observe",function(args){return ::DCPBridgeAudit.capture();});
B.register("audit.initialize",function(args){
    local b=::AgentBridge;b.IsolateEvents=true;b.IsolateAI=true;
    ::World.State.m.IsAutosaving=true;
    return {DCP=::DynamicCompanyProfile.Version,DCD=("Dossier" in getroottable() ? ::DynamicCharacterDossier.Version:null),NE=("NarrativeExpansion" in getroottable() ? ::NarrativeExpansion.Version:null),OldExchange=("OldExchangeRuntime" in getroottable() ? ::OldExchangeRuntime.Version:null),Suppressed=b.SuppressAutosaves};
});
B.register("audit.provider",function(args){
    local a=::DCPBridgeAudit,ctx=a.Provider.getContext(),people=::CompanyProfile.getSummary().Members;
    a.StaleContext=ctx;if(a.Personal!=null)a.StaleHandle=a.Personal.capture(::World.getPlayerRoster().getAll()[0]);
    local p=[];foreach(row in people)p.push({UID=row.UID,Name=row.Name,DossierUID=row.DossierUID});
    local entry={Instance="road_1",Title="A Road Remembered",Text="The company left a witness to its passage.",Participants=p};
    local accepted=a.Provider.recordStory(ctx,entry),duplicate=a.Provider.recordStory(ctx,entry);
    local progress=a.Provider.setProgress(ctx,"witness",3),again=a.Provider.setProgress(ctx,"witness",3);
    return {Accepted=accepted,Duplicate=duplicate,Progress=progress,Again=again,Participants=p};
});
B.register("audit.stale",function(args){
    local a=::DCPBridgeAudit,result={Provider=a.Provider.setProgress(a.StaleContext,"witness",4)};
    if(a.Personal!=null)result.Personal <- a.Personal.recordOutcome(a.StaleHandle,a.outcome());
    return result;
});
B.register("audit.depart",function(args){
    local a=::DCPBridgeAudit,rows=::World.getPlayerRoster().getAll(),bro=rows[rows.len()-1],uid=::Dossier.get(bro).UID,name=bro.getName(),old=::World.Statistics.getFallen().len();
    local ok=a.Personal.observeDeparture(a.Personal.capture(bro),a.outcome(),function(){bro.getItems().transferToStash(::World.Assets.getStash());::World.getPlayerRoster().remove(bro);});
    return {Accepted=ok,UID=uid,Name=name,FallenBefore=old,FallenAfter=::World.Statistics.getFallen().len()};
});
B.register("audit.event",function(args){
    local b=::AgentBridge,ok=b.withEvent(function(){return ::World.Events.fire(args.ID,false);});
    return {Requested=ok};
});
B.register("audit.choice_index",function(args){
    local event=::World.Events.m.ActiveEvent,want=args.ID,label=null;
    if(event==null)throw "No active native event";
    if("NEDefinition" in event.m && event.m.NEDefinition!=null){
        foreach(choice in event.m.NEDefinition.Choices){if(choice.ID==want)label=choice.Label;}
    }
    foreach(index,option in event.m.ActiveScreen.Options){
        if(("ID" in option && option.ID==want) || (label!=null && option.Text==label))return index;
    }
    if(want=="Close" && event.m.ActiveScreen.Options.len()==1)return 0;
    throw "Missing authored choice "+want;
},"owned");
B.register("audit.road",function(args){
    local w=::World.State,anchor=null,tile=null,O=::OldExchangeRuntime;
    // Declared discovery/placement fixture; native dispatch admission is unchanged.
    foreach(town in ::World.EntityManager.getSettlements())if(town.isAlive() && town.isAlliedWithPlayer())town.setDiscovered(true);
    foreach(town in ::World.EntityManager.getSettlements())if(town.isAlive() && town.isAlliedWithPlayer()){
        local dispatch=O.Native.selectDispatch(O.Store.capture().State,town);if(dispatch==null)continue;
        local target=::World.getEntityByID(dispatch.ID).getTile();
        for(local x=town.getTile().SquareCoords.X-3;x<=town.getTile().SquareCoords.X+3 && tile==null;x++)for(local y=town.getTile().SquareCoords.Y-3;y<=town.getTile().SquareCoords.Y+3;y++){
            if(!::World.isValidTileSquare(x,y))continue;local candidate=::World.getTileSquare(x,y);
            if(candidate.HasRoad && !candidate.IsOccupied && candidate.getDistanceTo(town.getTile())<=3 && O.Native.route(candidate,target)){tile=candidate;break;}
        }
        if(tile!=null){anchor=town;break;}
    }
    if(tile==null)throw "No native allied road anchor";
    w.getPlayer().setPos(tile.Pos);::World.getCamera().moveTo(w.getPlayer());
    return {Town=anchor.getID(),Name=anchor.getName(),Tile=tile.ID};
});
B.register("audit.wait_day",function(args){
    ::AgentBridge.waitDay(args.Day,function(w){
        if(::World.Assets.getFood()<50){local food=::new("scripts/items/supplies/bread_item");food.setAmount(100);::World.Assets.getStash().add(food);::World.Assets.updateFood();}
        foreach(b in ::World.getPlayerRoster().getAll()){b.m.Mood=5.0;b.m.MoodChanges=[];}
    });return {Scheduled=true};
});
B.register("audit.dispatch",function(args){local O=::OldExchangeRuntime,c=O.Store.capture();return O.Service.acceptJob({Epoch=O.Epoch,Visit=c.State.Visit,Revision=c.State.Revision,Kind="dispatch"});});
B.register("audit.deliver",function(args){local O=::OldExchangeRuntime,s=O.Store.capture().State,town=::World.getEntityByID(s.JobTown);if(town==null)throw "No native dispatch target";::World.State.getPlayer().setPos(town.getTile().Pos);::World.State.enterLocation(town);return {Town=town.getID()};});
B.register("audit.review",function(args){::AgentBridge.waitSeconds(args.Seconds);return {Scheduled=true};},"owned");
