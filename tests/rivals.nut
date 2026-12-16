return function(root,check,rejects,wrap,provider) {
    local D=::DynamicCompanyProfile,C=D.Core,K=D.Companies,B=D.Benefits,R=D.Rivals;
    local oldData=D.Data,oldWorld=::World,oldDay=::TestDay,oldConst=::Const,oldStarted=D.Started,oldDefs=C.copy(D.Definitions),oldProviders=C.copy(D.Providers);
    local reputation=7000;
    // Qualification from production reports, with genuinely observed intervening days.
    ::World.Assets={getBusinessReputation=function(){return reputation;}};
    function ranked(score=7000,competitors=4,scores=null) {
        reputation=score;
        local data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});
        for(local i=0;i<competitors;i++)K.register(data.Companies,"test","addon",10+i,"Other "+i,"",1,scores==null ? 1000 : scores[i],"other_"+i);
        K.publish(data.Companies,1,score);B.update(data,1,score);return data;
    }
    function observe(data,day,score=7000) {reputation=score;data.Day=day;B.update(data,day,score);}
    D.Data=ranked();local data=D.Data;
    check(data.RankBenefits.Top.Since==1 && data.RankBenefits.Lead.Since==1 && !("dcp_unique_lead" in data.Honours),"normal report starts both durations without premature honour");
    for(local day=2;day<=7;day++){observe(data,day);observe(data,day);}
    check(B.progress(data,"Lead")==6 && !("dcp_top_three" in data.Honours),"six full days and repeated callbacks cannot earn seven-day honour");
    data.Day=8;K.publish(data.Companies,8,7000);B.update(data,8,7000);
    check(data.Honours.dcp_top_three.Day==8 && data.Honours.dcp_unique_lead.Day==8 && B.read(data).EligiblePercent==4 && B.read(data).ProspectivePercent==0,"seventh interval and normal report confirm nonstacking descriptive honours");
    local qualified=B.read(data);C.validate(data);
    observe(data,9,5999);check(data.RankBenefits.Lead.Since==1 && data.RankBenefits.Lead.Confirmed==8 && B.read(data).EligiblePercent==2,"live renown loss deactivates lead without erasing published progress");
    reputation=5999;check(B.read(data).EligiblePercent==2 && data.Honours.dcp_unique_lead.Day==8,"lower eligibility remains and first lead honour date survives");
    reputation=2499;observe(data,9,2499);check(B.read(data).EligiblePercent==0 && data.Honours.dcp_top_three.Day==8,"below top threshold stops qualification without erasing honour");
    local inactive=B.read(data);check(!inactive.TopActive && !inactive.LeadActive && inactive.TopEarned && inactive.LeadEarned,"earned ledger and active qualification are separate");
    reputation=7000;
    D.Data=ranked();::TestDay=1;
    wrap("scripts/states/world/asset_manager","update",function(state){reputation=2499;},::World.Assets)(::World.State);
    check(D.Data.RankBenefits.Top.Since==1 && D.Data.RankBenefits.Lead.Since==1 && !B.read(D.Data).TopActive,"direct daily decay pauses qualification without erasing the reported hold");
    reputation=7000;
    data=ranked();data.Day=8;K.publish(data.Companies,8,7000);B.update(data,8,7000);
    check(data.RankBenefits.Top.Since==1 && data.RankBenefits.Top.Days==0 && !("dcp_top_three" in data.Honours),"time jump pauses the hold without inventing observed days");
    data=ranked();observe(data,2);observe(data,4);
    check(data.RankBenefits.Top.Since==1 && data.RankBenefits.Top.Days==1,"one missed calendar day preserves the one observed interval");
    for(local d=5;d<=8;d++)observe(data,d);
    K.publish(data.Companies,8,7000);B.update(data,8,7000);
    for(local d=9;d<=10;d++)observe(data,d);
    check(data.RankBenefits.Top.Days==7 && B.progress(data,"Top")==6 && !("dcp_top_three" in data.Honours),"paused hold needs seven actual daily observations and still waits for a normal report");
    for(local d=11;d<=15;d++)observe(data,d);
    K.publish(data.Companies,15,7000);B.update(data,15,7000);C.validate(data);
    check(data.RankBenefits.Top.Since==1 && data.RankBenefits.Top.Confirmed==15 && data.Honours.dcp_top_three.Day==15,"next scheduled normal report confirms resumed observations without rewriting the original start");
    local rankRoundtrip=D.CompactCodec.unpack(D.CompactCodec.pack(data));C.validate(rankRoundtrip);
    check(rankRoundtrip.RankBenefits.Top.Days==7 && rankRoundtrip.RankBenefits.Top.Confirmed==15,"observed-day state survives the production compact codec");
    data=ranked();observe(data,2);observe(data,3,2499);observe(data,4);
    check(data.RankBenefits.Top.Since==1 && data.RankBenefits.Top.Days==2,"a low-renown observation pauses rather than counts or deletes the hold");
    data.Day=8;K.publish(data.Companies,8,2499);B.update(data,8,2499);
    check(data.RankBenefits.Top.Since==null && data.RankBenefits.Top.Days==0,"a published disqualifying report resets the hold");
    data=ranked();for(local d=2;d<=9;d++)observe(data,d);
    K.publish(data.Companies,9,7000);B.update(data,9,7000);check(data.RankBenefits.Top.Since==9 && !("dcp_top_three" in data.Honours),"overdue normal report restarts confirmation");
    data=ranked(7000,3);for(local d=2;d<=8;d++)observe(data,d);
    data.Day=8;K.publish(data.Companies,8,7000);B.update(data,8,7000);check(data.RankBenefits.Top.Since==null,"insufficient assessed competitors gives no rank duration");
    data=ranked(2500);check(data.RankBenefits.Top.Since==1 && data.RankBenefits.Lead.Since==null,"exact lower threshold admitted");
    data=ranked(2499);check(data.RankBenefits.Top.Since==null,"below lower threshold refused");
    data=ranked(6000);check(data.RankBenefits.Lead.Since==1,"exact unique lead threshold admitted");
    data=ranked(7000,4,[7000,1000,1000,1000]);check(data.RankBenefits.Top.Since==1 && data.RankBenefits.Lead.Since==null,"tied lead never becomes unique through UID order");
    data=ranked(7000,4,[8000,7500,7000,1000]);check(data.RankBenefits.Top.Since==1 && data.Companies.Current.Rows[2].Rank==3,"shared third qualifies");
    data=ranked(7000,4,[1000,1000,1000,null]);check(data.RankBenefits.Top.Since==null,"unassessed rival cannot fill qualification field");
    data=ranked(2499,5);data.Day=2;K.close(data.Companies,2,2,true);K.publish(data.Companies,2,7000,true,[2]);B.update(data,2,7000);
    check(data.RankBenefits.Top.Since==null,"qualifying early report cannot start a duration");
    for(local d=3;d<=8;d++)observe(data,d);K.publish(data.Companies,8,7000);B.update(data,8,7000);
    check(data.RankBenefits.Top.Since==8 && !("dcp_top_three" in data.Honours),"normal report begins duration after early report, without backdating");
    data=ranked();data.Day=2;K.close(data.Companies,2,2,true);B.update(data,2,7000);
    check(data.RankBenefits.Top.Since==1 && B.eligibility(data,7000).Field==4,"unpublished offscreen fate cannot leak through qualification");
    K.publish(data.Companies,2,7000,true,[2]);B.update(data,2,7000);check(data.RankBenefits.Top.Since==null,"witnessed early loss of required field resets duration");
    local bad=ranked();bad.RankBenefits.Top.Confirmed=7;rejects(function(){C.validate(bad);},"impossible rank confirmation rejected");
    bad=ranked();bad.Options.RankPay=true;rejects(function(){C.validate(bad);},"unshipped pay option cannot be enabled in a save");
    // Production spawning/refill/order adapters with explicit engine stand-ins.
    local oldMath=clone ::Math,oldNew="new" in getroottable() ? getroottable()["new"] : null;
    local oldWeak="WeakTableRef" in getroottable() ? ::WeakTableRef : null;
    ::Math.rand<-function(a,b){return a;};::WeakTableRef<-function(p){return p;};
    local entities={},nextID=100,visible=false,far=true,settlements=[];
    function tile(id) {return {ID=id,Coords={X=id,Y=0},getDistanceTo=function(t){return far ? 30 : 2;}};}
    function party(id) {
        local p={ID=id,Name="Fixture "+id,Banner="banner_02",Flags=flags(),Troops=[],Orders=[],Tile=tile(500),Faction=2,Original=0,RelationUpdates=0,
            m={IsAlive=true,IsDestructible=true},Loot={Money=0,Ammo=0,Medicine=0,ArmorParts=0},
            getID=function(){return this.ID;},getName=function(){return this.Name;},setName=function(v){this.Name=v;},setDescription=function(v){},
            getFlags=function(){return this.Flags;},getBanner=function(){return this.Banner;},isAlive=function(){return this.m.IsAlive;},isNull=function(){return false;},
            isLocation=function(){return false;},isAlliedWithPlayer=function(){return false;},isHiddenToPlayer=function(){return !visible;},isAbleToSee=function(p){return visible;},
            isInCombat=function(){return false;},getFaction=function(){return this.Faction;},setFaction=function(v){this.Faction=v;},updatePlayerRelation=function(){this.RelationUpdates++;},
            getTile=function(){return this.Tile;},setFootprintType=function(t){},getLoot=function(){return this.Loot;},
            getTroops=function(){return this.Troops;},updateStrength=function(){},getStrength=function(){local n=0;foreach(t in this.Troops)n+=t.Strength;return n;},
            setOriginalStrength=function(v){this.Original=v;},getOriginalStrength=function(){return this.Original;},
            getSprite=function(k){local p=this;return {setBrush=function(v){if(k=="banner")p.Banner=v;}};},
            getController=function(){local p=this;return {hasOrders=function(){return p.Orders.len()>0;},addOrder=function(v){p.Orders.push(v);},popOrder=function(){if(p.Orders.len())p.Orders.remove(0);},addOrderInFront=function(v){p.Orders.insert(0,v);}};},
            setOrders=function(v){},fadeOutAndDie=function(){this.m.IsAlive=false;},hasLabel=function(k){return false;},fadeAndDie=function(){}
        };entities[id.tostring()]<-p;return p;
    }
    function settlement(id) {return {isAlive=function(){return true;},isIsolated=function(){return false;},isAlliedWithPlayer=function(){return true;},isAlliedWith=function(p){return true;},
        getTile=function(){return tile(id);},getFactions=function(){return [2];},getOwner=function(){return {getID=function(){return 2;}};}};}
    settlements=[settlement(500),settlement(501)];local player=party(1),mercs=[];
    ::Const={Serialization={Version=100},World={Spawn={Unit={ID=0,Variant=0,Strength=0,Row=0,Name="",Script=null,Party=null,Faction=0}},FootprintsType={Mercenaries=1}},
        EntityType={Mercenary=1,MercenaryRanged=2,Wardog=3},FactionType={Settlement=1},PlayerBanners=["banner_01","banner_02","banner_03","banner_04","banner_05","banner_06","banner_07","banner_08"]};
    ::World={Flags=flags(),getTime=function(){return {Days=::TestDay};},
        getEntityByID=function(id){return id.tostring() in entities ? entities[id.tostring()] : null;},
        spawnEntity=function(path,coords){local p=party(nextID++);p.Tile=tile(coords.X);return p;},
        State={m={PartiesInCombat=[]},getPlayer=function(){return player;},getTileRegion=function(t){return {Name="The March"};}},
        Assets={getName=function(){return "Player";},getBanner=function(){return "banner_01";},getBusinessReputation=function(){return reputation;},getOrigin=function(){return {getName=function(){return "A New Company";}};},getMoralReputationAsText=function(){return "Reliable";}},
        FactionManager={getFaction=function(id){return {getName=function(){return "House Fixture";}};},isCivilWar=function(){return false;}},
        EntityManager={getMercenaries=function(){return mercs;},getSettlements=function(){return settlements;},onWorldEntityDestroyed=function(p,c){}},
        getPlayerRoster=function(){return {getAll=function(){return [];}};}
    };
    getroottable()["new"]<-function(path){return {Path=path,Target=null,setTime=function(v){},setDestination=function(t){},setRoadsOnly=function(v){},setSettlement=function(s){this.Target=s;}};};
    // A native actor has no publicly addressable `new` member. Item creation
    // belongs to the root constructor, including ranged backups and perks.
    foreach(spec in [["pale_spear",4,0,0],["pale_pole",3,0,0],["pale_bow",4,1,0],
        ["iron_shield",4,0,0],["iron_bill",3,0,0],["iron_crossbow",4,1,0],
        ["cinder_spear",4,0,0],["cinder_pole",3,0,0],["cinder_bow",4,1,0],["cinder_dog",0,0,0],
        ["red_axe",4,0,0],["red_twohand",3,0,0],["red_duelist",3,0,1]]) {
        local equipped=[],bag=[],skills=[];
        local actor={getItems=function(){return {equip=function(item){equipped.push(item.Path);},addToBag=function(item){bag.push(item.Path);}};},
            getSkills=function(){return {add=function(skill){skills.push(skill.Path);}};}};
        D.RivalContent.equip(actor,spec[0]);
        check(equipped.len()==spec[1] && bag.len()==spec[2] && skills.len()==spec[3],"native constructor loadout "+spec[0]);
        if(spec[2])check(bag[0]=="scripts/items/weapons/dagger","native ranged backup constructor "+spec[0]);
        if(spec[3])check(skills[0]=="scripts/skills/perks/perk_duelist","native duelist constructor");
    }
    ::TestDay=13;D.Data=C.fresh(1);D.CompanyRuntime.reset();D.Ready=true;D.Loading=false;
    for(local i=0;i<8;i++)check(provider.registerCompany(D.Epoch,party(20+i),"external_"+i,100)!=null,"external slot admitted beside reserved charters");
    check(provider.registerCompany(D.Epoch,party(40),"crowded",100)==null,"four built-in positions protected from late crowding");
    D.RivalRuntime.tick();check(entities.len()==10 && D.Data.Companies.NextUID==9,"grace period creates no rival parties");
    ::TestDay=14;D.Data.Day=14;visible=true;D.RivalRuntime.tick();check(D.Data.Rivals.Charters.pale_sashes.UID==null,"visible site postponed");
    visible=false;D.RivalRuntime.tick();check(D.Data.Rivals.Charters.pale_sashes.UID==null,"one failed attempt per observed day");
    ::TestDay=15;D.Data.Day=15;far=false;D.RivalRuntime.tick();check(D.Data.Rivals.Charters.pale_sashes.UID==null,"near-player site postponed");
    ::TestDay=16;D.Data.Day=16;far=true;D.RivalRuntime.tick();
    local pale=D.Data.Rivals.Charters.pale_sashes,p=entities[pale.NativeID.tostring()],uid=pale.UID;
    check(pale.State=="live" && pale.Spawned==16 && p.Troops.len()==12 && !p.Flags.has("IsMercenaries") && p.Orders.len()==3,"charter spawn retains native orders without opting into vanilla mercenary achievements");
    local controlled={getEntity=function(){return p;},m={Orders=[]}};
    local hasOrders=wrap("scripts/ai/world/world_controller","hasOrders",::NativeFunctions["scripts/ai/world/world_controller"].hasOrders,controlled);
    check(!hasOrders(),"charter scheduler sees genuinely empty controller outside employer update");
    local employer=wrap("scripts/factions/faction","update",function(ignoreDelay=false,isNewCampaign=false){
        check(hasOrders(),"native employer sees the owned charter as unavailable for reassignment");return "employer";
    },{});
    check(employer()=="employer" && !hasOrders() && D.RivalRuntime.EmployerDepth==0,"employer-only guard restores the native controller result");
    local ordinary=party(999);controlled.getEntity=function(){return ordinary;};
    local otherEmployer=wrap("scripts/factions/faction","update",function(ignoreDelay=false,isNewCampaign=false){return hasOrders();},{});
    check(!otherEmployer(),"ordinary empty parties remain eligible for native employer orders");
    controlled.getEntity=function(){return p;};
    local brokenEmployer=wrap("scripts/factions/faction","update",function(ignoreDelay=false,isNewCampaign=false){throw "fixture employer failure";},{});
    rejects(function(){brokenEmployer();},"employer exception propagates");
    check(D.RivalRuntime.EmployerDepth==0 && !hasOrders(),"employer exception cannot leave charter orders globally masked");
    local identity=D.Data.Companies.NextUID;D.RivalRuntime.tick();check(D.Data.Companies.NextUID==identity,"repeated update never creates duplicate charter");
    check(p.RelationUpdates==2,"native player relation is refreshed during travel as well as hiring");
    p.Troops.remove(0);p.Troops.remove(0);p.Troops.remove(0);local survivors=clone p.Troops;
    ::TestDay=22;D.Data.Day=22;check(!D.RivalRuntime.hire(p,settlements[0]),"first recruitment observes full seven-day grace");
    ::TestDay=23;D.Data.Day=23;check(D.RivalRuntime.hire(p,settlements[0]) && p.Troops.len()==11 && pale.UsedHumans==2,"recruitment adds two missing slots only");
    foreach(t in survivors)check(p.Troops.find(t)!=null,"surviving native troop entry retained");
    check(!D.RivalRuntime.hire(p,settlements[0]) && pale.UsedHumans==2,"same-day recruitment cannot bypass cooldown");
    D.RivalRuntime.tick();check(D.Data.Rivals.Charters.iron_measure.State=="live","second charter arrives after eligible day without duplication");
    ::TestDay=35;D.Data.Day=35;D.RivalRuntime.tick();::TestDay=50;D.Data.Day=50;D.RivalRuntime.tick();
    local banners={};foreach(def in R.Designs){local r=D.Data.Rivals.Charters[def.Key],live=entities[r.NativeID.tostring()];
        check(live.Troops.len()==(def.Key=="pale_sashes" ? 11 : def.Humans+def.Dogs),"authored living cap "+def.Key);
        check(!(r.Banner in banners),"distinct charter banner "+def.Key);banners[r.Banner]<-true;
    }
    check(D.Data.Companies.Keys.len()==12 && R.pending(D.Data)==0,"four charters consume normal shared keys, with no pending reservations");
    local iron=D.Data.Rivals.Charters.iron_measure,ironParty=entities[iron.NativeID.tostring()];
    mercs=[party(200),party(201)];D.CompanyRuntime.scan(true);
    local detached=::CompanyProfile.getBenefits();detached.TopDays=999;
    check(::CompanyProfile.getBenefits().TopDays!=999 && !("Charters" in detached) && !("NativeID" in detached),"benefit reads are detached and omit internal bindings");
    delete entities[iron.NativeID.tostring()];D.CompanyRuntime.scan(true);
    check(iron.State=="unknown" && provider.registerCompany(D.Epoch,party(41),"unknown_gap",100)==null,"unknown charter holds recovery reservation and never respawns");
    D.RivalRuntime.tick();check(iron.UID==ironParty.Flags.get("DCP.CompanyUID"),"unknown charter cannot create second party");
    entities[iron.NativeID.tostring()]<-ironParty;D.CompanyRuntime.scan(true);check(iron.State=="live" && iron.UID==ironParty.Flags.get("DCP.CompanyUID"),"genuine saved party restores same charter");
    // Finite replacement pool: real missing troop slots are fixture setup, never reserve writes.
    while(p.Troops.len()>1)p.Troops.remove(0);
    for(local attempt=0;attempt<8;attempt++){::TestDay+=7;D.Data.Day=::TestDay;D.RivalRuntime.hire(p,settlements[0]);}
    check(pale.UsedHumans==12 && pale.UsedDogs==0 && p.Troops.len()==11,"finite reserve exhausts without full rebuilding");
    local remaining=p.Troops.len();::TestDay+=50;D.Data.Day=::TestDay;D.RivalRuntime.hire(p,settlements[0]);
    check(p.Troops.len()==remaining && pale.UsedHumans==12,"time jump cannot bank recruitment or reset reserve");
    // Execute the actual owned hire-order body, including target/movement guards.
    local oldInherit="inherit" in getroottable() ? getroottable().inherit : null;
    getroottable().inherit<-function(path,def){return def;};dofile(root+"/mod/scripts/ai/world/orders/dcp_rival_hire_order.nut");
    local order=clone ::dcp_rival_hire_order;order.m<-{TargetSettlement=settlements[0]};order.getController<-function(){return p.getController();};
    check(order.onExecute(p,false) && pale.UsedHumans==12,"owned native hire order preserves exhausted survivors");
    order.new<-getroottable()["new"];order.m.TargetSettlement=settlements[1];
    check(order.onExecute(p,false) && p.Orders[0].Path=="scripts/ai/world/orders/move_order" && pale.UsedHumans==12,"hire order moves to its target before recruitment");
    if(oldInherit==null)delete getroottable().inherit;else getroottable().inherit=oldInherit;
    // Production loss wrappers: generic death does not earn charter honour; captured hostile charter death does.
    function killParty(target) {
        target.World<-::World;target.world_entity<-{onCombatLost=::NativeFunctions["scripts/entity/world/world_entity"].onCombatLost.bindenv(target)};
        target.fadeOutAndDie=::NativeFunctions["scripts/entity/world/world_entity"].fadeOutAndDie;
        target.onCombatLost<-wrap("scripts/entity/world/party","onCombatLost",::NativeFunctions["scripts/entity/world/party"].onCombatLost,target);
        ::World.State.m.PartiesInCombat=[target];D.CompanyRuntime.capture();D.CompanyRuntime.outcome("victory",false);
        wrap("scripts/states/world_state","onCombatFinished",function(){target.onCombatLost();},::World.State)();
    }
    killParty(mercs[0]);check(!("dcp_rival_defeated" in D.Data.Honours),"generic mercenary destruction cannot earn charter honour");
    killParty(p);check(pale.State=="destroyed" && pale.Credit && D.Data.Honours.dcp_rival_defeated.Day==::TestDay,"native post-loss charter proof awards immutable first feat");
    D.RivalRuntime.tick();check(pale.UID==uid && pale.State=="destroyed","destroyed charter never respawns");
    // Protected identity survives bounded public archive pruning.
    for(local i=0;i<70;i++){
        local other=K.register(D.Data.Companies,"native","native",300+i,"Old company "+i,"",D.Data.Day,100);
        if(other==null){
            foreach(k,r in D.Data.Companies.Records)if(r.Status=="active" && r.Owner!="dcp_rivals" && r.UID!=1){K.close(D.Data.Companies,r.UID,D.Data.Day);break;}
            other=K.register(D.Data.Companies,"native","native",300+i,"Old company "+i,"",D.Data.Day,100);
        }
        if(other!=null)K.close(D.Data.Companies,other,D.Data.Day,true);
    }
    check(uid.tostring() in D.Data.Companies.Records && D.Data.Companies.Records.len()<=80,"closed built-in binding survives archive pruning");
    C.validate(D.Data);local f=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(D.Data),f);local saved=D.Persistence.read(f);
    check(saved.Rivals.Charters.pale_sashes.UsedHumans==12 && saved.Rivals.Charters.pale_sashes.Credit && saved.Honours.dcp_rival_defeated.Day==D.Data.Day,"actual MSU roundtrip includes reserve, fate and honour date");
    bad=C.copy(D.Data);bad.Rivals.Charters.iron_measure.UID=uid;rejects(function(){C.validate(bad);},"duplicate charter binding rejected");
    bad=C.copy(D.Data);bad.Rivals.Charters.cinder_hounds.UsedDogs=3;rejects(function(){C.validate(bad);},"impossible dog reserve rejected");
    bad=C.copy(D.Data);bad.Rivals.Charters.cinder_hounds.UsedDogs=1;rejects(function(){C.validate(bad);},"reserve cannot be spent before the first recruitment window");
    bad=C.copy(D.Data);bad.Rivals.Charters.red_account.Attempt=51;rejects(function(){C.validate(bad);},"a created charter cannot acquire another spawn attempt");
    bad=C.copy(D.Data);bad.Schema=2;rejects(function(){C.validate(bad);},"historical 0.2 save not migrated");
    local off=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});C.validate(off);foreach(k,r in off.Rivals.Charters)check(r.State=="disabled","saved campaign option disables future spawning");
    // Failure injection is isolated engine setup. No partial owned registration survives.
    local completed=D.Data,spawn=::World.spawnEntity,failedParty=null;
    D.Data=C.fresh(1);D.Data.Day=14;::TestDay=14;
    ::World.spawnEntity=function(path,coords){failedParty=party(nextID++);failedParty.setName=function(v){throw "injected native setup failure";};return failedParty;};
    rejects(function(){D.RivalRuntime.spawn(R.Designs[0]);},"native spawn failure propagates");
    check(!failedParty.isAlive() && D.Data.Rivals.Charters.pale_sashes.UID==null && !failedParty.Flags.has("DCP.CompanyUID"),"positively owned unregistered failed party is cleaned up");
    check(!D.RivalRuntime.spawn(R.Designs[0]),"creation failure cannot retry in the same observed day");
    ::World.spawnEntity=spawn;::TestDay=15;D.Data.Day=15;local previousSettlements=settlements;settlements=[];
    check(!D.RivalRuntime.spawn(R.Designs[0]),"absent eligible settlements postpone creation");settlements=previousSettlements;
    local previousBanners=::Const.PlayerBanners;::Const.PlayerBanners=[];::TestDay=16;D.Data.Day=16;
    check(!D.RivalRuntime.spawn(R.Designs[0]),"no unused native banner postpones creation");::Const.PlayerBanners=previousBanners;
    D.Data=completed;::TestDay=completed.Day;
    // Startup budgets retain all external slots despite the built-in content owner.
    D.Started=false;for(local i=0;i<6;i++)::CompanyProfile.registerProvider("more_"+i);
    rejects(function(){::CompanyProfile.registerProvider("too_many");},"eight external providers retained, ninth refused");
    for(local i=0;i<9;i++)provider.defineHonour("extra_"+i,{Name="Extension "+i,Description="A bounded external honour.",Goal=1,Tier="Common",Icon="ui/icons/kills.png"});
    rejects(function(){provider.defineHonour("overflow",{Name="Overflow",Description="No slot.",Goal=1,Tier="Common",Icon="ui/icons/kills.png"});},"ten external honours retained beside nine built-ins");
    local gallery=D.Runtime.summary();check(gallery.Honours.len()==19,"full honour gallery remains bounded at nineteen");
    local fixtures={Qualified=qualified,Inactive=inactive,Gallery=gallery};
    D.Data=oldData;::World=oldWorld;::TestDay=oldDay;::Const=oldConst;::Math=oldMath;
    if(oldNew==null)delete getroottable()["new"];else getroottable()["new"]=oldNew;
    if(oldWeak==null)delete getroottable().WeakTableRef;else ::WeakTableRef=oldWeak;
    D.Started=oldStarted;D.Definitions=oldDefs;D.Providers=oldProviders;D.CompanyRuntime.reset();return fixtures;
};
