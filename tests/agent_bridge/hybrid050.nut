// Owned disposable native probes. Never included in the production ZIP.
if(::DynamicCompanyProfile.Version!="0.5.1")throw "hybrid050 requires exact DCP 0.5.1";
::DCP050Native <- {
    States={},Transitions=[],LastDay=0,Observer=null,
    require=function(ok,message){if(!ok)throw "hybrid050: "+message;},
    snapshot=function() {
        local D=::DynamicCompanyProfile;D.Core.validate(D.Data);
        local parties=[],native=[],charters=[];
        foreach(key,v in D.Data.Ventures.Companies)if(v.NativeID!=null) {
            local p=D.Runtime.unwrap(::World.getEntityByID(v.NativeID));
            if(p==null || !p.isAlive())continue;
            local troops=[],orders=[];
            foreach(t in p.getTroops())troops.push({Script=t.Script,Strength=t.Strength,Row=t.Row});
            foreach(o in p.getController().getOrders())orders.push({ID=o.m.ID,Class=o.ClassNameHash});
            parties.push({Key=key,UID=v.UID,NativeID=p.getID(),Name=p.getName(),Banner=p.getBanner(),
                Owned=D.VentureRuntime.owned(p)==key,Troops=troops,Orders=orders,X=p.getTile().SquareCoords.X,Y=p.getTile().SquareCoords.Y,
                Visible=::World.State.getPlayer().isAbleToSee(p),InCombat=p.isInCombat(),
                NativeMercenary=p.getFlags().has("IsMercenaries"),LootMoney=p.getLoot().Money});
        }
        foreach(raw in ::World.EntityManager.getMercenaries()) {
            local p=D.Runtime.unwrap(raw);if(p!=null && p.isAlive())native.push({ID=p.getID(),Name=p.getName(),Troops=p.getTroops().len()});
        }
        foreach(key,v in D.Data.Rivals.Charters)charters.push({Key=key,State=v.State,UID=v.UID,NativeID=v.NativeID});
        local packed=D.CompactCodec.pack(D.Data);
        return {Version=D.Version,Schema=D.Data.Schema,Day=D.Runtime.day(),Company=::World.Assets.getName(),
            Ventures=D.Core.copy(D.Data.Ventures),Physical=parties,Native=native,Charters=charters,
            CompanyData=D.Core.copy(D.Data.Companies),LedgerDigest=D.CompactCodec.digest(packed.Tokens,packed.Chunks),
            ProviderSlots=D.Providers.len(),Transitions=D.Core.copy(this.Transitions)};
    },
    observe=function(w) {
        local D=::DynamicCompanyProfile;if(!D.Runtime.writable())return;
        foreach(key,v in D.Data.Ventures.Companies) {
            local signature=v.State+":"+(v.NativeID==null ? 0:v.NativeID)+":"+v.Job.Sequence+":"+v.Job.Outcome;
            if(!(key in this.States) || this.States[key]!=signature) {
                this.States[key]<-signature;
                if(this.Transitions.len()>=128)this.Transitions.remove(0);
                this.Transitions.push({Day=D.Runtime.day(),Key=key,UID=v.UID,Name=v.Name,State=v.State,
                    NativeID=v.NativeID,Sequence=v.Job.Sequence,Outcome=v.Job.Outcome,Treasury=v.Treasury,Tier=v.Tier});
            }
        }
    },
    supply=function(w) {
        // Player resources only. Rival treasuries, jobs and troops are untouched.
        if(::World.Assets.getMoney()<5000)::World.Assets.addMoney(20000);
        if(::World.Assets.getFood()<50) {
            local food=::new("scripts/items/supplies/bread_item");food.setAmount(100);
            local slot=::World.Assets.getStash().add(food);
            this.require(slot!=null && ::World.Assets.getStash().getItems()[slot]==food,"supplied food fits stash");::World.Assets.updateFood();
        }
        foreach(bro in ::World.getPlayerRoster().getAll())bro.improveMood(5.0,"Disposable accelerated calendar");
    }
};
local A=::DCP050Native,B=::AgentBridge;
B.register("hybrid050.environment",function(args){local mode=::Settings.getVideoMode();return {DCP=::DynamicCompanyProfile.Version,
    Windowed=!mode.Fullscreen && !mode.Borderless,Master=::Settings.getSoundVolume(::Const.Sound.Channel.Master),
    Exchange=("OldExchangeRuntime" in getroottable() ? ::OldExchangeRuntime.Version:null),
    DCD=("DynamicCharacterDossier" in getroottable() ? ::DynamicCharacterDossier.Version:null),
    NE=("NarrativeExpansion" in getroottable() ? ::NarrativeExpansion.Version:null)};},"any");
B.register("hybrid050.defaults",function(args){local D=::DynamicCompanyProfile;
    D.Settings.RivalSetting.set(true,true,false);return {AdditionalRivals=D.Settings.snapshot().Rivals,DisposableCampaignDefaults=true};},"menu");
B.register("hybrid050.initialize",function(args){
    local A=::DCP050Native,B=::AgentBridge;A.require(::World.Assets.getName().find("DCP050")!=null,"owned disposable company name");
    A.require(B.WorldStep==null || B.WorldStep==A.Observer,"unoccupied observer callback");
    B.IsolateAI=false;B.IsolateEvents=true;B.SuppressAutosaves=true;::World.State.setPause(true);
    ::World.State.getPlayer().setVisibilityMult(0.0);::World.State.m.AIEngageCallback=null;
    A.States={};A.Transitions=[];
    if(A.Observer==null)A.Observer=function(w){::DCP050Native.observe(w);};B.WorldStep=A.Observer;A.observe(::World.State);
    return A.snapshot();
});
B.register("hybrid050.snapshot",function(args){return ::DCP050Native.snapshot();});
B.register("hybrid050.advance",function(args){
    local D=::DynamicCompanyProfile,B=::AgentBridge;D.Core.integer(args.Day,D.Runtime.day()+1,D.Runtime.day()+60);
    local target=args.Day;
    B.job(function(w){w.setPause(true);w.m.LastWorldSpeedMult=1.0;},function(w){
        local A=::DCP050Native;
        if(::World.getTime().Days>=target){w.setPause(true);w.m.LastWorldSpeedMult=1.0;return ::AgentBridge.ready();}
        A.supply(w);w.setAutoPause(false);w.setPause(false);w.m.LastWorldSpeedMult=25.0;return false;
    });return {Queued=B.Jobs.len(),Target=target,AcceleratedCalendar=25,IsolateAI=B.IsolateAI,IsolateEvents=B.IsolateEvents};
});
B.register("hybrid050.populate",function(args){::World.EntityManager.manageAIMercenaries();return ::DCP050Native.snapshot();});
