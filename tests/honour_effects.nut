// Production registration, qualification, projection and MSU persistence.
return function(check,rejects,flags) {
    local D=::DynamicCompanyProfile,C=D.Core,H=D.Honours,P=D.Passives;
    local old={Data=D.Data,Ready=D.Ready,Loading=D.Loading,Epoch=D.Epoch,Started=D.Started,
        Providers=D.Providers,Definitions=D.Definitions,Effects=H.Effects,World=::World};
    D.Ready=true;D.Loading=false;D.Started=false;D.Providers={};
    D.Definitions=clone old.Definitions;H.Effects=clone old.Effects;
    ::World=clone old.World;
    local day=12, unit={function isAlive(){return true;},function isGuest(){return false;},
        function isPlayerControlled(){return true;},function getFlags(){return this.Flags;}, Flags=flags()};
    ::World.getTime=function(){return {Days=day};};
    ::World.getPlayerRoster=function(){return {function getAll(){return [unit];}};};
    D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});

    local expected=[
        ["first_victory","First Blood","victories",1,"Common",0,0],
        ["ten_victories","A Proven Company","victories",10,"Notable",5,0],
        ["five_streak","Unbroken","best_streak",5,"Notable",0,0],
        ["ten_contracts","A Word Kept","completed",10,"Notable",0,1],
        ["thirty_days","A Month Under Arms","days",30,"Common",5,0],
        ["twelve_members","A Full Company","peak_roster",12,"Common",0,0],
        ["top_three","A Name Worth Hiring","top_three",7,"Renowned",0,0],
        ["unique_lead","First Among Free Companies","unique_lead",7,"Legendary",0,0],
        ["rival_defeated","A Rival Laid Low","rival_defeated",1,"Renowned",0,0]
    ];
    foreach(row in expected) {
        local id="dcp_"+row[0],def=D.Definitions[id],effect=H.effect(id);
        check(def.ID==id && def.Owner=="dcp" && def.Name==row[1] && def.Metric==row[2] && def.Goal==row[3] && def.Tier==row[4]
            && def.Icon=="ui/mods/dynamic_company_profile/honours/"+row[0]+".png","exact built-in honour "+id);
        check(row[5]+row[6]==0 ? effect==null : effect.XP==row[5] && effect.Barter==row[6],"exact built-in effect "+id);
    }
    check(::CompanyProfile.APIVersion==1 && ::CompanyProfile.hasCapability("company_honour_effects_v1"),"additive honour capability");
    local road=::CompanyProfile.registerProvider("road"),company=::CompanyProfile.registerProvider("road_co");
    local spec={Name="An Old Road Kept",Description="Complete the two duties the broker set down.",Goal=2,Tier="Notable",Icon="ui/icons/ambition.png"};
    local legacy=company.defineHonour("watch",spec);
    local xp={XP=2,Barter=0};
    local owned=road.defineHonourWithEffect("co_watch",spec,xp);
    check(legacy=="road_co_watch" && legacy!=owned && owned.find("_")==null,"effect IDs cannot claim a legacy owner/local split");
    xp.XP=10;
    check(H.effect(owned).XP==2,"registration copies effect values");
    local other=company.defineHonourWithEffect("market_watch",spec,{XP=0,Barter=1});
    check(other!=owned,"providers have distinct new identities");
    rejects(function(){road.defineHonour("co_watch",spec);},"legacy route cannot register an existing local effect ID");
    rejects(function(){company.defineHonourWithEffect("watch",spec,xp);},"effect route cannot reuse an existing local legacy ID");
    rejects(function(){road.defineHonourWithEffect("bad",spec,null);},"effect method requires a declaration");
    rejects(function(){road.defineHonourWithEffect("bad",spec,{XP=0,Barter=0});},"no implied effect");
    rejects(function(){road.defineHonourWithEffect("bad",spec,{XP=11,Barter=0});},"XP declaration cap");
    rejects(function(){road.defineHonourWithEffect("bad",spec,{XP=0,Barter=2});},"barter declaration cap");
    rejects(function(){road.defineHonourWithEffect("bad",spec,{XP=0,Barter=0,Wages=3});},"unsupported effect channel");
    rejects(function(){road.defineHonourWithEffect("bad",spec,{XP=2.0,Barter=0});},"effect values are integers");
    rejects(function(){road.defineHonourWithEffect("a_long_identity_that_will_not_fit",spec,xp);},"bounded serialized ID");
    rejects(function(){company.setProgress(company.getContext(),"co_watch",2);},"owner cannot write another provider's effect honour");
    D.Started=true;
    rejects(function(){road.defineHonourWithEffect("late",spec,xp);},"effect registration stays startup-only");

    local context=road.getContext();
    check(road.setProgress(context,"co_watch",1) && P.read(D.Data).XPPercent==0,"partly earned effect stays off");
    check(company.setProgress(context,"watch",2) && legacy in D.Data.Honours && P.read(D.Data).XPPercent==0,"legacy award carries no effect or foreign progress");
    local projected={ID=owned,Pending=::CompanyProfile.getSummary()};
    check(road.setProgress(context,"co_watch",2) && !road.setProgress(context,"co_watch",2),"effect award earned once");
    check(D.Data.Honours[owned].Owner=="road" && D.Data.Honours[owned].Day==12,"effect belongs to the provider and first earned day");
    check(P.read(D.Data).XPPercent==2 && P.experience(unit,100,true)==102 && P.experience(unit,100,false)==100,
        "provider XP uses the existing scaled, regular roster path");
    local market=::World.Assets,basePrice=function(){return 1.0;};
    check(company.setProgress(context,"market_watch",2) && P.read(D.Data).BarterPercent==1
        && P.price(market,basePrice,-1)==0.99 && P.price(market,basePrice,1)==1.01,"provider barter uses both directions of the existing channel");
    local savedFlags=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(D.Data),savedFlags);
    D.Data=D.Persistence.read(savedFlags);D.Epoch++;
    check(D.Data.Schema==6 && D.Data.Honours[owned].Day==12 && D.Data.Progress[owned]==2 && P.read(D.Data).XPPercent==2,
        "unchanged schema and actual MSU roundtrip keep ownership and benefit");
    check(!road.setProgress(context,"co_watch",3),"prior epoch cannot add progress after load");
    projected.Earned <- ::CompanyProfile.getSummary();
    local originalDef=D.Definitions[owned];delete D.Definitions[owned];
    check(P.read(D.Data).XPPercent==0 && owned in D.Data.Honours,"absent provider disables effect and retains earned record");
    projected.Absent <- ::CompanyProfile.getSummary();
    D.Definitions[owned] <- originalDef;
    local realOwner=D.Data.Honours[owned].Owner;D.Data.Honours[owned].Owner="road_co";
    check(P.read(D.Data).XPPercent==0,"reused key requires the saved owner");D.Data.Honours[owned].Owner=realOwner;

    D.Data.Day=30;
    for(local i=1;i<=10;i++) {
        D.Data.NextBattle=i;C.battle(D.Data,i,"victory",0,[]);
        C.accept(D.Data,i,"Completed road duty");C.finish(D.Data,i,"completed");
    }
    C.reconcile(D.Data);
    check(P.read(D.Data).XPPercent==10 && P.read(D.Data).BarterPercent==1,"external and native awards share the existing caps");
    D.Loading=true;check(P.experience(unit,100,true)==100 && P.price(market,basePrice,-1)==1.0,"existing load guards cover provider effects");D.Loading=false;

    D.Started=false;delete D.Definitions[owned];
    local changed=road.defineHonourWithEffect("co_watch",spec,{XP=3,Barter=0});
    check(changed!=owned && owned in D.Data.Honours && !(changed in D.Data.Honours) && !(changed in D.Data.Progress),
        "changed recipe never borrows the earlier award or progress");
    check(H.effect(owned)==null,"the historical recipe cannot apply its effect after replacement");
    foreach(i in [0,1,2,3,4,5])company.defineHonour("extra_"+i,spec);
    check(D.Definitions.len()==H.Limit,"new provider effects occupy the existing honour slots");
    rejects(function(){road.defineHonourWithEffect("overflow",spec,xp);},"registration shares the existing limit");

    ::World=old.World;D.Data=old.Data;D.Ready=old.Ready;D.Loading=old.Loading;D.Epoch=old.Epoch;
    D.Started=old.Started;D.Providers=old.Providers;D.Definitions=old.Definitions;H.Effects=old.Effects;
    return projected;
};
