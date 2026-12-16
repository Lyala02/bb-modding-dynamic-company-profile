// Actual ledger qualifications and native XP/item/settlement bodies. World
// services are declared fixtures; no invented game/session acceptance.
return function(root,check,rejects,wrap){
    local D=::DynamicCompanyProfile,C=D.Core,P=D.Passives,old={Data=D.Data,Ready=D.Ready,Loading=D.Loading,Epoch=D.Epoch,World=::World};
    local hadSerde="Serialization" in ::MSU,serde=hadSerde ? ::MSU.Serialization:null;
    ::MSU.Serialization <- hadSerde ? clone serde:{};::MSU.Serialization.IsLoading <- false;::MSU.Serialization.IsSaving <- false;
    local roster=[],drill=false,origin="scenario.early_access",town=null;
    local assets={m={XPMult=1.15,BuyPriceMult=1.08,SellPriceMult=0.94},
        function getName(){return "The Proven Company";},function getBanner(){return "banner_01";},
        function getOrigin(){return {function getID(){return origin;},function getName(){return "A New Company";}};},
        function getBusinessReputation(){return 2500;},function getMoralReputationAsText(){return "Reliable";},function getDifficulty(){return 0;},function getEconomicDifficulty(){return 0;}};
    foreach(method in ["getBuyPriceMult","getSellPriceMult"])assets[method] <- wrap("scripts/states/world/asset_manager",method,::NativeFunctions["scripts/states/world/asset_manager"][method],assets);
    ::World <- {Flags=flags(),State={function getCurrentTown(){return town;}},Assets=assets,Retinue={function hasFollower(id){return drill;}},
        FactionManager={function getFaction(id){return {function getPlayerRelation(){return 61;}};}},function getTime(){return {Days=31};},
        function getPlayerRoster(){return {function getAll(){return roster;},function getSize(){return roster.len();}};}};
    D.Ready=true;D.Loading=false;D.Epoch++;
    local fresh=function(){local a=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});C.member(a,"First Founder",true);C.member(a,"Second Founder",true);return a;};
    local none=fresh(),experience=C.copy(none);experience.Day=7;
    for(local i=1;i<=10;i++){experience.NextBattle=i;C.battle(experience,i,"victory",0,[]);}C.reconcile(experience);
    check(P.read(none).XPPercent==0 && P.read(none).BarterPercent==0,"unearned benefits are zero");
    check(P.read(experience).XPPercent==5 && P.read(experience).BarterPercent==0,"ten ledger victories earn five percent company XP");
    local all=C.copy(experience);all.Day=30;C.reconcile(all);all.Day=31;
    for(local i=1;i<=10;i++){C.accept(all,i,"Completed service "+i);C.finish(all,i,"completed");}C.reconcile(all);
    check(P.read(all).XPPercent==10 && P.read(all).BarterPercent==1,"earned month and contracts reach exact passive caps");
    check(all.Honours.dcp_ten_victories.Day==7 && all.Honours.dcp_thirty_days.Day==30 && all.Honours.dcp_ten_contracts.Day==31,"first-earned dates follow factual ledger qualification");
    local turned=C.copy(all);C.depart(turned,1,"fallen");C.member(turned,"New Recruit");C.validate(turned);
    check(P.read(turned).XPPercent==10 && P.read(turned).BarterPercent==1,"company benefits survive founder loss and new membership");
    local f=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(turned),f);local loaded=D.Persistence.read(f);
    check(P.read(loaded).XPPercent==10 && loaded.Honours.dcp_ten_victories.Day==7,"actual compact and MSU reload retains ownership and first date");
    check(P.read(none).XPPercent==0 && P.read(experience).XPPercent==5,"rollback derives only saved earned honours");
    local foreign=C.copy(none);foreign.Honours.dcp_ten_victories <- {ID="dcp_ten_victories",Owner="example"};
    check(P.read(foreign).XPPercent==0 && P.description("example_witness")==null,"foreign honours have no owned passive mapping");
    local builtins=0;foreach(id,def in D.Definitions)if(def.Owner=="dcp")builtins++;
    check(builtins==9 && all.Schema==6 && !("Passives" in all) && all.Character.Schema==1,"nine builtins stay honour-derived; schema six stores character separately from those benefits");
    local cases={};foreach(pair in [["None",none],["Experience",experience],["All",all],["Turnover",turned]]){D.Data=pair[1];cases[pair[0]] <- D.Runtime.summary();check(cases[pair[0]]!=null,"production summary fixture "+pair[0]);}
    foreach(summary in [cases.All,cases.Turnover])foreach(row in summary.Honours)check(row.PassiveBonus==P.description(row.ID),"server passive description "+row.ID);
    D.Data=all;
    local constants={Combat={GlobalXPMult=1.3,GlobalXPVeteranLevelMult=0.25},Difficulty={XPMult=[1.2]},LevelXP=[]};for(local i=0;i<35;i++)constants.LevelXP.push(i*1000);
    local actor=function(level=1,xp=0,personal=1.0,guest=false,slave=false){return {Alive=true,Flags=flags(),World=::World,Const=constants,Math={floor=::floor,maxf=function(a,b){return a>b ? a:b;}},
        m={Level=level,XP=xp,CurrentProperties={XPGainMult=personal},CombatStats={XPGained=0}},function isAlive(){return this.Alive;},function isGuest(){return guest;},
        function isPlayerControlled(){return true;},function getFlags(){return this.Flags;},function getBackground(){return {function getID(){return slave ? "background.slave":"background.farmhand";}};}};};
    local nativeXP=::NativeFunctions["scripts/entity/tactical/player"].addXP;
    // Fields: level, startingXP, personal multiplier, drill, roster size,
    // origin, slave, scale, amount. Expected calculation is the actual native
    // body receiving one explicitly boosted input, not a copy of its formula.
    foreach(t in [[1,0,1.0,false,3,"scenario.early_access",false,true,100],
        [5,0,1.2,true,3,"scenario.early_access",false,true,37],[1,0,1.0,false,1,"scenario.early_access",false,true,53],
        [11,10000,1.1,true,3,"scenario.early_access",false,true,137],[33,33990,1.2,false,3,"scenario.early_access",false,true,100],
        [5,5990,1.0,true,3,"scenario.manhunters",true,true,100],[5,0,1.2,true,2,"scenario.early_access",false,false,100],
        [1,0,1.0,false,3,"scenario.early_access",false,true,0],[1,1000,1.0,false,3,"scenario.early_access",false,true,-10]]){
        origin=t[5];drill=t[3];local actual=actor(t[0],t[1],t[2],false,t[6]),expected=actor(t[0],t[1],t[2],false,t[6]);
        roster=[actual];for(local i=1;i<t[4];i++)roster.push(actor());
        nativeXP.call(expected,t[8]*(t[7] && t[8]>0 ? 1.1:1.0),t[7]);wrap("scripts/entity/tactical/player","addXP",nativeXP,actual)(t[8],t[7]);
        check(actual.m.XP==expected.m.XP && actual.m.CombatStats.XPGained==expected.m.CombatStats.XPGained,"native XP differential level "+t[0]+" amount "+t[8]+" scale "+t[7]);
    }
    origin="scenario.early_access";drill=false;
    foreach(mode in ["unearned","guest","absent","dead","uncontrolled","loading","saving","scenario"]){
        D.Data=mode=="unearned" ? none:all;local actual=actor(1,0,1.0,mode=="guest"),expected=actor(1,0,1.0,mode=="guest");roster=[actual,actor(),actor()];
        if(mode=="absent")roster[0]=actor();if(mode=="dead")actual.Alive=false;if(mode=="uncontrolled")actual.isPlayerControlled=function(){return false;};D.Loading=mode=="loading";::MSU.Serialization.IsSaving=mode=="saving";
        local state=::World.State;if(mode=="scenario")::World.State=null;
        nativeXP.call(expected,100,true);wrap("scripts/entity/tactical/player","addXP",nativeXP,actual)(100,true);
        check(actual.m.XP==expected.m.XP && actual.m.CombatStats.XPGained==expected.m.CombatStats.XPGained,"native XP bypass "+mode);
        ::World.State=state;D.Loading=false;::MSU.Serialization.IsSaving=false;
    }
    D.Data=all;local changed=actor(),expected=actor();roster=[changed,actor(),actor()];changed.getFlags=function(){D.Epoch++;D.Data=none;return this.Flags;};
    nativeXP.call(expected,100,true);wrap("scripts/entity/tactical/player","addXP",nativeXP,changed)(100,true);check(changed.m.XP==expected.m.XP,"actor getter transition refuses stale XP benefit");D.Data=all;
    D.Data=experience;local five=actor(),fiveExpected=actor();roster=[five,actor(),actor()];nativeXP.call(fiveExpected,105,true);wrap("scripts/entity/tactical/player","addXP",nativeXP,five)(100,true);
    check(five.m.XP==fiveExpected.m.XP,"five percent XP uses the same genuine native calculation path");D.Data=all;
    local buyBase=assets.m.BuyPriceMult,sellBase=assets.m.SellPriceMult;
    for(local i=0;i<5;i++)check(assets.getBuyPriceMult()==buyBase-0.01 && assets.getSellPriceMult()==sellBase+0.01,"passive price getter does not stack "+i);
    check(assets.m.BuyPriceMult==buyBase && assets.m.SellPriceMult==sellBase && assets.m.XPMult==1.15,"native bonus hooks never mutate asset multipliers");
    local market={World=::World,m={Factions=[1],Modifiers={BuyPriceMult=1.12,SellPriceMult=0.93}},function getPriceMult(){return 1.25;}};
    foreach(method in ["getBuyPriceMult","getSellPriceMult"])market[method] <- ::NativeFunctions["scripts/entity/world/settlement"][method];town=market;
    local item={World=::World,Math={max=::Math.max,ceil=::ceil,floor=::floor},Const={World={Assets={BaseSellPrice=0.15}},Difficulty={BuyPriceMult=[1.1],SellPriceMult=[0.9]}},m={IsSold=false,IsBought=false},function getValue(){return 1337;},function getPriceMult(){return 1.06;}};
    foreach(method in ["getBuyPrice","getSellPrice","getBuyPriceMult","getSellPriceMult"])item[method] <- ::NativeFunctions["scripts/items/item"][method];
    local buy=item.getBuyPrice(),sell=item.getSellPrice(),counterfactual=clone assets;counterfactual.m=clone assets.m;counterfactual.m.BuyPriceMult-=0.01;counterfactual.m.SellPriceMult+=0.01;
    foreach(method in ["getBuyPriceMult","getSellPriceMult"])counterfactual[method]=::NativeFunctions["scripts/states/world/asset_manager"][method];
    ::World.Assets=counterfactual;check(item.getBuyPrice()==buy && item.getSellPrice()==sell,"actual native item/settlement price differential preserves relation, modifiers, difficulty and rounding");::World.Assets=assets;
    town=null;D.Data=none;local noTownBuy=item.getBuyPrice(),noTownSell=item.getSellPrice();D.Data=all;check(item.getBuyPrice()==noTownBuy && item.getSellPrice()==noTownSell,"native prices outside settlements remain unchanged");
    local calls=0,stale=wrap("scripts/states/world/asset_manager","getBuyPriceMult",function(){calls++;D.Epoch++;D.Data=none;return this.m.BuyPriceMult;},assets);
    check(stale()==buyBase && calls==1,"price getter transition preserves one native call and refuses stale benefit");
    D.Data=all;
    foreach(mode in ["loading","saving","native_loading","stale_assets"]){
        D.Loading=mode=="loading";::MSU.Serialization.IsSaving=mode=="saving";::MSU.Serialization.IsLoading=mode=="native_loading";
        local reader=mode=="stale_assets" ? clone assets:assets;
        if(mode=="stale_assets")foreach(method in ["getBuyPriceMult","getSellPriceMult"])reader[method]=wrap("scripts/states/world/asset_manager",method,::NativeFunctions["scripts/states/world/asset_manager"][method],reader);
        check(reader.getBuyPriceMult()==buyBase && reader.getSellPriceMult()==sellBase,"native price bypass "+mode);
        D.Loading=false;::MSU.Serialization.IsSaving=false;::MSU.Serialization.IsLoading=false;
    }
    foreach(mode in ["data","flags","assets","loading","ready"]){
        D.Data=all;D.Ready=true;D.Loading=false;local flagsBefore=::World.Flags,a=clone assets;::World.Assets=a;
        a.getName=function(){
            if(mode=="data"){D.Data=none;}else if(mode=="flags"){::World.Flags=flags();}else if(mode=="assets"){::World.Assets=assets;}
            else if(mode=="loading"){D.Loading=true;}else{D.Ready=false;}
            return "Replacement";
        };
        check(D.Runtime.summary()==null,"summary rejects same-epoch "+mode+" owner transition");::World.Flags=flagsBefore;::World.Assets=assets;D.Ready=true;D.Loading=false;
    }
    foreach(stage in ["name","origin","banner","renown","reputation","benefits"]){
        D.Data=all;local priorAssets=::World.Assets,priorBenefits=::CompanyProfile.getBenefits,a=clone assets,replace=function(){D.Epoch++;D.Data=none;};::World.Assets=a;
        if(stage=="name")a.getName=function(){replace();return "Replacement";};if(stage=="origin")a.getOrigin=function(){replace();return {function getName(){return "Replacement";}};};
        if(stage=="banner")a.getBanner=function(){replace();return "banner_01";};if(stage=="renown")a.getBusinessReputation=function(){replace();return 1;};
        if(stage=="reputation")a.getMoralReputationAsText=function(){replace();return "Replacement";};if(stage=="benefits")::CompanyProfile.getBenefits=function(){replace();return {};};
        check(D.Runtime.summary()==null,"summary refuses mixed owner after "+stage+" read");::World.Assets=priorAssets;::CompanyProfile.getBenefits=priorBenefits;
    }
    D.Data=all;local dates=C.copy(all.Honours);for(local i=0;i<5;i++)check(D.Runtime.summary().Passives.XPPercent==10,"repeated summary is read-only "+i);
    foreach(id,row in dates)check(all.Honours[id].Day==row.Day,"first-earned date retained "+id);
    check(all.Honours.len()==dates.len(),"summary creates no new saved honour slots");
    ::World=old.World;D.Data=old.Data;D.Ready=old.Ready;D.Loading=old.Loading;D.Epoch=old.Epoch;
    if(hadSerde)::MSU.Serialization=serde;else delete ::MSU.Serialization;
    return cases;
};
