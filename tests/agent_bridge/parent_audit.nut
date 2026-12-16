// Disposable native regression fixture; never normal mod payload.
::DCP034Audit <- {
    require=function(ok,message){if(!ok)throw "DCP034 audit: "+message;},
    snapshot=function(){
        local D=::DynamicCompanyProfile,O=::OldExchangeRuntime,rows=[],charters={};
        foreach(b in ::World.getPlayerRoster().getAll())rows.push({ID=b.getID(),UID=b.getFlags().get("DCP.UID"),Name=b.getName()});
        foreach(key,r in D.Data.Rivals.Charters){
            local p=r.NativeID==null ? null : D.Runtime.unwrap(::World.getEntityByID(r.NativeID)),troops=[],orders=[];
            if(p!=null && p.isAlive()){
                foreach(t in p.getTroops())troops.push(t.Script);
                foreach(o in p.getController().getOrders())orders.push(o.m.ID);
            }
            charters[key]<-{UID=r.UID,NativeID=r.NativeID,State=r.State,Troops=troops,Orders=orders,MercenaryFlag=p!=null && p.getFlags().has("IsMercenaries")};
        }
        return {Day=::World.getTime().Days,DayType=typeof ::World.getTime().Days,ExchangeDay=O.Native.day(),ExchangeDayType=typeof O.Native.day(),
            ExchangeReady=O.Ready,Account=O.Store.capture().Raw,Members=D.Core.copy(D.Data.Members),Counters=D.Core.copy(D.Data.Counters),
            RankBenefits=D.Core.copy(D.Data.RankBenefits),Roster=rows,Charters=charters,RosterDepth=D.Runtime.RosterDepth,EmployerDepth=D.RivalRuntime.EmployerDepth};
    }
};
local B=::AgentBridge;
B.register("audit034.environment",function(args){local mode=::Settings.getVideoMode();return {DCP=::DynamicCompanyProfile.Version,Exchange=::OldExchangeRuntime.Version,
    Windowed=!mode.Fullscreen && !mode.Borderless,Master=::Settings.getSoundVolume(::Const.Sound.Channel.Master)};},"any");
B.register("audit034.initialize",function(args){
    local w=::World.State;::AgentBridge.IsolateAI=true;::AgentBridge.IsolateEvents=true;::AgentBridge.SuppressAutosaves=true;
    w.setPause(true);w.getPlayer().setVisibilityMult(0.0);w.m.AIEngageCallback=null;return ::DCP034Audit.snapshot();
});
B.register("audit034.snapshot",function(args){return ::DCP034Audit.snapshot();});
B.register("audit034.return",function(args){
    local A=::DCP034Audit,D=::DynamicCompanyProfile,temp=::World.getTemporaryRoster(),roster=::World.getPlayerRoster(),bro=roster.getAll()[0];
    A.require(temp.getSize()==0,"temporary roster must be unoccupied");
    local first=bro.getFlags().get("DCP.UID"),before=D.Core.copy(D.Data.Counters);
    temp.add(bro);roster.remove(bro);D.Runtime.refresh();
    A.require(!bro.getFlags().has("DCP.UID") && !(first.tostring() in D.Data.Members),"closed membership clears actor identity");
    roster.add(bro);temp.remove(bro);D.Runtime.refresh();
    local second=bro.getFlags().get("DCP.UID");D.Core.validate(D.Data);
    A.require(second>first && D.Data.Counters.departed==before.departed+1 && D.Data.Counters.hires==before.hires+1,"new spell of service has a fresh UID");
    return {Actor=bro.getID(),First=first,Second=second,Before=before,After=D.Core.copy(D.Data.Counters)};
});
B.register("audit034.dismiss",function(args){
    local A=::DCP034Audit,D=::DynamicCompanyProfile,temp=::World.getTemporaryRoster(),roster=::World.getPlayerRoster();
    A.require(temp.getSize()==0,"temporary roster must be unoccupied");
    local bro=temp.create("scripts/entity/tactical/player");bro.setStartValuesEx(["militia_background"]);bro.setName("Disposable dismissal witness");bro.setPlaceInFormation(255);
    roster.add(bro);temp.remove(bro);bro.onHired();local uid=bro.getFlags().get("DCP.UID"),before=D.Core.copy(D.Data.Counters),visited=false,refused=false;
    // Supply a reentrant skill observer inside the real native screen callback.
    local skills=bro.getSkills(),original=skills.onDismiss;
    skills.onDismiss=function(){
        visited=true;D.Runtime.refresh();A.require(uid.tostring() in D.Data.Members && D.Runtime.RosterDepth>0,"native removal scope remains owned");
        try{::World.State.saveCampaign(::AgentBridge.checkpoint("MustNotExist"));}catch(e){refused=e.tostring().find("roster removal")!=null;}
        return original.call(skills);
    }.bindenv(skills);
    ::World.State.m.CharacterScreen.onDismissCharacter([bro.getID(),false]);
    D.Core.validate(D.Data);
    A.require(visited && refused && !::MSU.Serialization.IsSaving && D.Runtime.RosterDepth==0,"reentrant save refused before serialization marker");
    A.require(D.Data.Counters.dismissed==before.dismissed+1 && D.Data.Counters.departed==before.departed,"dismissal reason preserved");
    return {UID=uid,ReentrantObserver=visited,SaveRefused=refused,Before=before,After=D.Core.copy(D.Data.Counters)};
});
B.register("audit034.wait",function(args){
    ::AgentBridge.waitDay(args.Day,function(w){
        if(::World.Assets.getMoney()<10000)::World.Assets.addMoney(100000);
        if(::World.Assets.getFood()<50){local food=::new("scripts/items/supplies/bread_item");food.setAmount(100);::World.Assets.getStash().add(food);::World.Assets.updateFood();}
        foreach(bro in ::World.getPlayerRoster().getAll())bro.improveMood(5.0,"Disposable accelerated calendar");
    });return ::AgentBridge.Jobs.len();
});
B.register("audit034.populate",function(args){::World.EntityManager.manageAIMercenaries();return ::DCP034Audit.snapshot();});
B.register("audit034.employer",function(args){
    local A=::DCP034Audit,D=::DynamicCompanyProfile,r=D.Data.Rivals.Charters.pale_sashes,p=D.Runtime.unwrap(::World.getEntityByID(r.NativeID));
    A.require(p!=null && D.RivalRuntime.owned(p)=="pale_sashes","actual day-14 charter exists");
    local listed=false;foreach(raw in ::World.EntityManager.getMercenaries())if(D.Runtime.unwrap(raw)==p)listed=true;
    A.require(!listed && !p.getFlags().has("IsMercenaries"),"charter is separate from vanilla mercenary achievements and cap");
    local controller=p.getController(),saved=controller.getOrders().slice(0),faction=::World.FactionManager.getFaction(p.getFaction());
    controller.clearOrders();A.require(!controller.hasOrders(),"scheduler sees real empty controller");
    faction.m.LastActionTime=-100000.0;faction.update(false,false);
    local added=controller.getOrders().len();A.require(added==0 && !controller.hasOrders() && D.RivalRuntime.EmployerDepth==0,"real employer cannot assign move/despawn orders");
    D.RivalRuntime.schedule(p);A.require(controller.getOrders().len()>0,"DCP scheduler resumes normal orders outside employer update");
    return {NativeID=p.getID(),UID=r.UID,ListedAsNativeMercenary=listed,MercenaryFlag=p.getFlags().has("IsMercenaries"),EmployerOrdersAdded=added,OldOrders=saved.len(),ScheduledOrders=controller.getOrders().len()};
});
B.register("audit034.rank_fixture",function(args){
    local A=::DCP034Audit,D=::DynamicCompanyProfile,C=D.Core,data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});
    for(local i=0;i<4;i++)D.Companies.register(data.Companies,"fixture","addon",100+i,"Other "+i,"",1,1000,"other_"+i);
    D.Companies.publish(data.Companies,1,7000);D.Benefits.update(data,1,7000);
    data.Day=2;D.Benefits.update(data,2,7000);data.Day=4;D.Benefits.update(data,4,7000);
    A.require(data.RankBenefits.Top.Since==1 && data.RankBenefits.Top.Days==1,"unobserved day pauses without credit or reset");
    for(local day=5;day<=15;day++){
        data.Day=day;
        if(day==8 || day==15)D.Companies.publish(data.Companies,day,7000);
        D.Benefits.update(data,day,7000);
    }
    C.validate(data);local restored=D.CompactCodec.unpack(D.CompactCodec.pack(data));C.validate(restored);
    A.require(restored.RankBenefits.Top.Since==1 && restored.RankBenefits.Top.Confirmed==15 && restored.RankBenefits.Top.Days==7,"paused progress and confirmation survive compact codec");
    return {Fixture=true,ActualCampaignCountersChanged=false,RankBenefits=restored.RankBenefits};
});
