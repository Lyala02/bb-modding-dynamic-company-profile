// Supplemental DCP 0.5 / Old Exchange 0.6 developer fixture. Never normal payload.
// Loading this source registers probes; it does not launch, place or drive a game.
// Every mutator requires an explicitly armed disposable campaign. Forced meetings,
// actor names, controlled battles and the bandage claim do not prove natural pacing.
if(!("DynamicCompanyProfile" in getroottable()) || ::DynamicCompanyProfile.Version!="0.5.1")throw "preview050 requires exact DCP 0.5.1";
::DCP050Backlog <- {
    Provider=::CompanyProfile.registerProvider("backlog050"),ArmedEpoch=null,ArmedFlags=null,
    Context=null,StaleRequest=null,Battle=null,ClaimReady=false,
    Claim="mod_dcp050_backlog:collection_fixture",
    require=function(ok,message){if(!ok)throw "preview050: "+message;},
    arm=function(args) {
        this.require("ConfirmDisposable" in args && args.ConfirmDisposable==true,"ConfirmDisposable=true required");
        local D=::DynamicCompanyProfile;
        this.require(D.Runtime.writable() && ::World.Assets.getName().find("DCP050")!=null,"name the disposable campaign with DCP050");
        this.ArmedEpoch=D.Epoch;this.ArmedFlags=::World.Flags;
        return {Armed=true,Name=::World.Assets.getName(),Epoch=D.Epoch,SyntheticFixtures=true};
    },
    owned=function() {
        local D=::DynamicCompanyProfile;
        this.require(D.Runtime.writable() && D.Epoch==this.ArmedEpoch && ::World.Flags==this.ArmedFlags,"re-arm the current disposable campaign after load");
    },
    encoded=function(){local p=::DynamicCompanyProfile.CompactCodec.pack(::DynamicCompanyProfile.Data,"tags"),raw="";foreach(chunk in p.Chunks)raw+=chunk;return raw;},
    exchange=function() {
        if(!("OldExchangeRuntime" in getroottable()) || !("OldExchange" in getroottable()))return {Applicable=false,Reason="Old Exchange absent; no 0.6 acceptance claimed"};
        if(::OldExchangeRuntime.Version!="0.6.1" || !("Stock" in ::OldExchange) || ::OldExchange.Stock.APIVersion!=1)
            return {Applicable=false,Reason="Exact Old Exchange 0.6.1 / Stock API 1 required",Version=::OldExchangeRuntime.Version};
        if(!::OldExchangeRuntime.Ready)return {Applicable=false,Reason="Exchange campaign unavailable"};
        return null;
    },
    account=function() {
        local absent=this.exchange();if(absent!=null)return absent;
        local O=::OldExchangeRuntime,s=O.Store.capture().State;
        return {Applicable=true,Version=O.Version,Schema=s.Schema,Day=O.Native.day(),Epoch=O.Epoch,
            State=O.Core.defaults().Schema==6 ? O.Store.decode(O.Store.encode(s)):null,
            View=O.Service.view(),Access=::OldExchange.Stock.getAccessState(),Claim=::OldExchange.Stock.getOrderStatus(this.Claim),
            Slots=O.Native.slots(),Fixture="Agent diagnostic account, not player-facing company data"};
    }
};
local A=::DCP050Backlog,B=::AgentBridge;
A.Provider.defineHonour("unicode_earned",{Name="Une étape partagée",Description="Disposable provider fixture: three accepted observations.",Goal=3,Tier="Common",Icon="ui/icons/contract_scroll.png"});
// Fixture collection uses an installed ordinary bandage, not an NE-owned reward.
if("OldExchange" in getroottable() && "Stock" in ::OldExchange && ::OldExchange.Stock.APIVersion==1
    && "OldExchangeRuntime" in getroottable() && ::OldExchangeRuntime.Version=="0.6.1") {
    local S=::OldExchange.Stock;
    A.require(S.registerProvider("mod_dcp050_backlog",{Name="Disposable claim contract fixture",Version="0.5.1"}).OK,"fixture claim provider registration");
    A.require(S.registerOffer(A.Claim,{Channel="order",Limit="company_once",Category="special",Price=0,Free=true,MinDay=0,
        Items=[{Script="scripts/items/accessory/bandage_item",ID="accessory.bandage",Count=1}]}).OK,"free finite fixture claim registration");
    A.ClaimReady=true;
}
B.register("preview050.environment",function(args){
    local D=::DynamicCompanyProfile,A=::DCP050Backlog;
    return {DCP=D.Version,CompanyAPI=::CompanyProfile.APIVersion,Exchange=A.exchange(),ClaimFixtureRegistered=A.ClaimReady,
        Backlog="Native 0.4 presentation/admission plus 0.6 Exchange paths; natural visits and actual NE producers remain separate"};
});
B.register("preview050.arm",function(args){return ::DCP050Backlog.arm(args);});
B.register("preview050.company_probe",function(args){
    local D=::DynamicCompanyProfile,rows=[];
    foreach(filter in ["active","destroyed","unknown"]) {
        local query=::CompanyProfile.getCompanies(0,filter),profiles=[];
        if(query!=null){profiles=D.Rivals.profiles(D.Data,query.Rows);foreach(p in D.Ventures.profiles(D.Data,query.Rows))profiles.push(p);}
        rows.push({Filter=filter,Companies=query,Charters=profiles});
    }
    return {Summary=::CompanyProfile.getSummary(),Stories=::CompanyProfile.getChronicle(0,"stories"),Reports=rows,
        Progress=::DynamicCompanyProfile.Core.copy(D.Data.Progress),Honours=::DynamicCompanyProfile.Core.copy(D.Data.Honours)};
});
B.register("preview050.company_unicode",function(args){
    local A=::DCP050Backlog,D=::DynamicCompanyProfile;A.owned();
    local brothers=::World.getPlayerRoster().getAll();A.require(brothers.len()>0,"a real player brother is required");
    local bro=D.Runtime.unwrap(brothers[0]),oldRawName=bro.getNameOnly(),oldFullName=bro.getName(),oldTitle=bro.getTitle();
    bro.setName("Jürgen Łukasz 李");D.Runtime.refresh();
    local uid=bro.getFlags().get("DCP.UID"),name=D.Runtime.clean(bro.getName());
    A.require(typeof uid=="integer" && uid>0,"actual observed company member UID");
    A.Context=A.Provider.getContext();
    local entry={Instance="observed_unicode",Title="L'étape de Jürgen",Text="The captain read the shared account aloud. Jürgen checked the names before the roll went back into its case.",Participants=[{UID=uid,Name=name,DossierUID=null}]};
    local accepted=A.Provider.recordStory(A.Context,entry),progress=A.Provider.setProgress(A.Context,"unicode_earned",3);
    bro.setName(oldRawName);D.Runtime.refresh();
    A.require(bro.getNameOnly()==oldRawName && bro.getName()==oldFullName && bro.getTitle()==oldTitle,"native raw/full name and title restored");
    return {SyntheticNativeName=true,Accepted=accepted,Progress=progress,ObservedUID=uid,RecordedName=name,RestoredNativeName=bro.getName(),
        NativeNameRestored=bro.getNameOnly()==oldRawName && bro.getName()==oldFullName,NativeTitleRetained=bro.getTitle()==oldTitle,
        Row=::CompanyProfile.getChronicle(0,"stories").Rows[0],Honour=D.Core.copy(D.Data.Honours.backlog050_unicode_earned)};
});
B.register("preview050.company_refusals",function(args){
    local A=::DCP050Backlog,D=::DynamicCompanyProfile;A.owned();
    A.require("backlog050_unicode_earned" in D.Data.Honours,"run company_unicode before testing unchanged/decreasing progress");
    local ctx=A.Provider.getContext(),cases=[],before=A.encoded();
    local run=function(label,callback) {
        local raw=A.encoded(),value=null,caught=false;try{value=callback();}catch(error){caught=true;}
        cases.push({Case=label,Refused=caught || value==false,Caught=caught,Unchanged=A.encoded()==raw});
    };
    run("unchanged_progress",function(){return A.Provider.setProgress(ctx,"unicode_earned",3);});
    run("decreasing_progress",function(){return A.Provider.setProgress(ctx,"unicode_earned",2);});
    run("stale_context",function(){return A.Provider.setProgress(ctx-1,"unicode_earned",4);});
    run("invalid_progress",function(){return A.Provider.setProgress(ctx,"unicode_earned",-1);});
    run("unknown_honour",function(){return A.Provider.setProgress(ctx,"missing",1);});
    run("stale_story_context",function(){return A.Provider.recordStory(ctx-1,{Instance="stale_story",Title="Refused",Text="An old company context must not write an outcome.",Participants=[]});});
    run("control_text",function(){return A.Provider.recordStory(ctx,{Instance="invalid_text",Title="Refused",Text="A"+format("%c",0)+"B",Participants=[]});});
    run("unobserved_participant",function(){return A.Provider.recordStory(ctx,{Instance="invalid_person",Title="Refused",Text="This participant was never observed.",Participants=[{UID=D.Data.NextUID+1,Name="Not observed",DossierUID=null}]});});
    local duplicate=A.Provider.recordStory(ctx,{Instance="observed_unicode",Title="Duplicate",Text="No new outcome.",Participants=[]});
    return {Cases=cases,Duplicate=duplicate,Unchanged=A.encoded()==before,Day=D.Data.Day,
        FirstEarned="backlog050_unicode_earned" in D.Data.Honours ? D.Data.Honours.backlog050_unicode_earned.Day:null};
});
B.register("preview050.company_advance",function(args){
    local A=::DCP050Backlog,D=::DynamicCompanyProfile;A.owned();
    A.require("backlog050_unicode_earned" in D.Data.Honours,"run company_unicode before advancing earned progress");
    local before="backlog050_unicode_earned" in D.Data.Honours ? D.Data.Honours.backlog050_unicode_earned.Day:null;
    local accepted=A.Provider.setProgress(A.Provider.getContext(),"unicode_earned",4);
    return {Accepted=accepted,FirstEarnedBefore=before,FirstEarnedAfter=D.Data.Honours.backlog050_unicode_earned.Day,Day=D.Data.Day};
});
B.register("preview050.exchange_probe",function(args){return ::DCP050Backlog.account();});
B.register("preview050.exchange_publish",function(args){
    local A=::DCP050Backlog;A.owned();local absent=A.exchange();if(absent!=null)return absent;
    return {Applicable=true,SyntheticProviderClaim=true,ActualNEProducerCertified=false,
        Result=::OldExchange.Stock.publishOrder(A.Claim,"accepted_fixture_outcome",{Witness="fixture only"}),Account=A.account()};
});
B.register("preview050.exchange_collect",function(args){
    local A=::DCP050Backlog;A.owned();local absent=A.exchange();if(absent!=null)return absent;
    local O=::OldExchangeRuntime,s=O.Store.capture().State,r={Epoch=O.Epoch,Visit=s.Visit,Revision=s.Revision,Channel="order",Index=A.Claim};
    return {Applicable=true,SyntheticProviderClaim=true,ActualNEProducerCertified=false,Result=O.Service.purchase(r),Account=A.account()};
});
B.register("preview050.exchange_meeting",function(args){
    local A=::DCP050Backlog;A.owned();local absent=A.exchange();if(absent!=null)return absent;
    local O=::OldExchangeRuntime,C=O.Core,c=O.Store.capture(),s=c.State,day=O.Native.day(),anchor=null,road=null,dispatch=null;
    A.require("Broker" in args && typeof args.Broker=="integer" && args.Broker>=0 && args.Broker<=1,"Broker 0 (Factor) or 1 (Wayfinder)");
    A.require(day>=13 && ["active","spawning","blocked"].find(s.JobStatus)==null,"day 13+ with no active/ambiguous job");
    A.require(O.Native.idle(true),"close existing events, contracts, towns and screens");
    local suppliedIntro=false;
    if(!s.IntroPaid){A.require("SupplyIntro" in args && args.SupplyIntro==true,"earn the introduction or explicitly SupplyIntro=true");A.require(C.intro(s,day,true),"supplied introduction admitted");suppliedIntro=true;}
    // Supplied discovery/placement and appointments are never natural visit evidence.
    foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer())t.setDiscovered(true);
    foreach(t in ::World.EntityManager.getSettlements())if(t.isAlive() && t.isAlliedWithPlayer()){
        local d=O.Native.selectDispatch(s,t);if(d==null)continue;
        local tile=t.getTile();
        for(local x=tile.SquareCoords.X-3;x<=tile.SquareCoords.X+3 && road==null;x++)for(local y=tile.SquareCoords.Y-3;y<=tile.SquareCoords.Y+3;y++){
            if(!::World.isValidTileSquare(x,y))continue;local candidate=::World.getTileSquare(x,y);
            if(candidate.HasRoad && !candidate.IsOccupied && candidate.getDistanceTo(tile)<=3 && O.Native.route(candidate,::World.getEntityByID(d.ID).getTile())){road=candidate;break;}
        }
        if(road!=null){anchor=t;dispatch=d;break;}
    }
    A.require(road!=null,"reachable allied meeting/dispatch pair");::World.State.getPlayer().setPos(road.Pos);
    for(local attempt=0;attempt<2;attempt++){
        s.Expires=day;s.NextVisit=day;s.BrokerDue=day;
        A.require(C.open(s,day,anchor.getID(),anchor.getName(),0,dispatch.ID,dispatch.Name),"supplied appointment admitted");
        if(s.Broker==args.Broker)break;
    }
    A.require(s.Broker==args.Broker,"exact requested broker context");O.Native.prepareStock(s);O.Store.save(c,s);
    return {Applicable=true,SyntheticAppointment=true,SuppliedDiscovery=true,SuppliedPlacement=true,SuppliedIntro=suppliedIntro,Account=A.account()};
});
B.register("preview050.exchange_accept",function(args){
    local A=::DCP050Backlog;A.owned();local absent=A.exchange();if(absent!=null)return absent;
    A.require("Kind" in args && ["recovery","dispatch"].find(args.Kind)!=null,"Kind recovery or dispatch");
    local O=::OldExchangeRuntime,s=O.Store.capture().State,r={Epoch=O.Epoch,Visit=s.Visit,Revision=s.Revision,Kind=args.Kind};A.StaleRequest=clone r;
    return {Applicable=true,Result=O.Service.acceptJob(r),Account=A.account()};
});
B.register("preview050.exchange_stale",function(args){
    local A=::DCP050Backlog;A.owned();local absent=A.exchange();if(absent!=null)return absent;
    if(A.StaleRequest==null)return {Applicable=false,Reason="No retained warm-process request; cold process cannot fabricate an old handle"};
    local O=::OldExchangeRuntime,before=O.Store.capture().Raw,result=O.Service.acceptJob(A.StaleRequest);
    return {Applicable=true,Result=result,Unchanged=before==O.Store.capture().Raw,Account=A.account()};
});
B.register("preview050.exchange_abandon",function(args){
    local A=::DCP050Backlog;A.owned();local absent=A.exchange();if(absent!=null)return absent;
    local O=::OldExchangeRuntime,s=O.Store.capture().State;
    return {Applicable=true,Result=O.Service.abandon({Epoch=O.Epoch,Visit=s.Visit,Revision=s.Revision}),Account=A.account()};
});
B.register("preview050.exchange_deliver",function(args){
    local A=::DCP050Backlog;A.owned();local absent=A.exchange();if(absent!=null)return absent;
    local O=::OldExchangeRuntime,s=O.Store.capture().State;
    A.require(s.JobStatus=="active" && s.JobKind=="dispatch","accepted dispatch");
    local town=::World.getEntityByID(s.JobTown);A.require(town!=null && O.Native.dispatchValid(s.JobTown),"valid saved native destination");
    ::World.State.getPlayer().setPos(town.getTile().Pos);::World.State.enterLocation(town);
    return {Applicable=true,SuppliedTravel=true,NativeTownEntryRequested=true,Town=s.JobTown,Note="Wait for actual town presentation, leave it, then probe settlement; no direct core proof was written"};
});
B.register("preview050.exchange_recovery_start",function(args){
    local A=::DCP050Backlog;A.owned();local absent=A.exchange();if(absent!=null)return absent;
    local O=::OldExchangeRuntime,s=O.Store.capture().State,target=::World.getEntityByID(s.JobParty);
    A.require(s.JobStatus=="active" && s.JobKind=="recovery" && O.Native.owns(target,s),"accepted marked native recovery party");
    A.require(::AgentBridge.TacticalStep==null,"no other tactical driver owns the session");
    ::World.State.getPlayer().setPos(target.getTile().Pos);A.Battle={Phase=0,Next=0.0,Job=s.Job,Party=s.JobParty};
    ::AgentBridge.TacticalStep=function(state){
        local A=::DCP050Backlog,f=A.Battle,now=::Time.getRealTimeF();if(::Time.getRound()<1 || now<f.Next)return;
        state.m.IsAIPaused=true;
        if(f.Phase==0){f.Phase=1;return;}
        if(f.Phase==1){
            local hero=::World.getPlayerRoster().getAll()[0];foreach(enemy in ::Tactical.Entities.getAllHostilesAsArray())if(enemy.isAlive())enemy.kill(hero,null,::Const.FatalityType.None,true);
            f.Phase=2;f.Next=now+2.0;return;
        }
        if(f.Phase==2 && state.m.TacticalCombatResultScreen.isVisible() && !state.m.TacticalCombatResultScreen.isAnimating()){
            f.Result<-::Tactical.Entities.getCombatResult();state.tactical_combat_result_screen_onLeavePressed();f.Phase=3;::AgentBridge.TacticalStep=null;
        }
    };
    ::AgentBridge.fixtureBattle(target,"DCP050ExchangeRecovery");
    return {Applicable=true,ControlledNativeBattle=true,SuppliedTravel=true,ForcedEnemyDeaths=true,Job=s.Job,Party=s.JobParty};
});
B.register("preview050.exchange_recovery_result",function(args){
    local A=::DCP050Backlog,absent=A.exchange();if(absent!=null)return absent;
    return {Applicable=true,Phase=A.Battle==null ? null:A.Battle.Phase,Account=A.account(),NativeGameplayAccepted=false};
},"owned");
