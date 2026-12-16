// Runs production company rules and extracted native callbacks with engine services supplied.
return function(root,check,rejects,wrap,provider,foreignProvider) {
    local D=::DynamicCompanyProfile,C=D.Core,K=D.Companies,R=D.CompanyRuntime;
    local oldData=D.Data,oldWorld=::World,oldDay=::TestDay;
    local s=K.fresh(1),uid=K.register(s,"native","native",10,"The Wolves","banner_02",1,K.estimate(150.0));
    check(uid==2 && K.estimate(150.0)==700 && K.estimate(0)==null && K.estimate(-1)==null,"initial native assessment and separate company UID");
    K.publish(s,1,700);check(s.Current.Rows[0].Rank==1 && s.Current.Rows[1].Rank==1,"ties share standing with stable player-first ordering");
    local report=C.copy(s.Current);check(!K.publish(s,7,9999) && s.Current.ID==report.ID,"reads and not-due reports do not advance scores");
    K.publish(s,8,800);check(s.Records["2"].Score==679 && s.Current.Rows[1].Movement==-1 && s.NextReport==15,"daily fading and standing movement");
    K.publish(s,100,1);check(s.Current.Day==100 && s.Sequence==3 && s.Previous.Day==8 && s.NextReport==107,"time jump publishes one observed report");
    K.close(s,2,101,true,true);check(s.Defeated==1 && !K.close(s,2,101,true,true),"destroyed terminal once and lifetime credit");
    K.publish(s,101,1,true,[2]);check(s.NextReport==107 && s.Current.Early && s.Current.Rows[1].Status=="destroyed","early report preserves weekly anchor");
    check(!K.restore(s,s.Records["2"],101),"confirmed destruction cannot resurrect");
    K.validate(s,1,101);
    local b=C.copy(s);b.Current.Rows[0].Rank=4;rejects(function(){K.validate(b,1,101);},"corrupt shared standing rejected");
    b=C.copy(s);b.Current.Rows[0].Coordinates<-{};rejects(function(){K.validate(b,1,101);},"unexpected hidden intel in saved report rejected");
    b=C.copy(s);b.Previous=null;rejects(function(){K.validate(b,1,101);},"missing previous report rejected");
    s=K.fresh(1);uid=K.register(s,"native","native",10,"The Wolves","",1,500);
    K.publish(s,1,0);K.close(s,uid,2);K.publish(s,8,0);
    check(s.Current.Rows[1].Status=="unknown" && K.restore(s,s.Records["2"],9) && s.Records["2"].Score==476 && s.Records["2"].Gap,"unknown gap and genuine rediscovery retain identity and fading");
    K.publish(s,1000,0);check(s.Records["2"].Score==0,"fading floors at zero");
    s=K.fresh(1);K.register(s,"native","native",10,"Unreported","",1,500);K.register(s,"native","native",11,"Witnessed","",1,500);K.publish(s,1,100);
    K.close(s,2,2,true);K.close(s,3,3,true);K.publish(s,3,100,true,[3]);
    check(K.query(s,0,"destroyed").Total==1 && K.query(s,0,"active").Total==2 && s.Current.Rows[0].Score==494,"early publication cannot reveal unrelated offscreen destruction");
    K.validate(s,1,3);K.publish(s,8,100);check(K.query(s,0,"destroyed").Total==2,"normal publication releases previously unreported fate");
    // 0.8: eight shared observation rows, not three reserved native slots inside a board of sixteen.
    s=K.fresh(1);
    for(local i=0;i<8;i++)check(K.register(s,"addon","addon",20+i,"Addon","",1,100,"key_"+i)!=null,"observation slot admitted");
    check(K.register(s,"addon","addon",40,"Extra","",1,100,"extra")==null,"shared observation buffer is full");
    s=K.fresh(1);
    for(local i=0;i<8;i++)K.register(s,"native","native",50+i,"Native","",1,null);
    check(K.observation(s)==8 && K.register(s,"native","native",60,"Extra","",1,100)==null,"native observations share the eight-row buffer");
    for(local i=0;i<15;i++)check(K.register(s,"dcp_living","addon",0,"Resident "+i,"banner_0"+((i%9)+1),1,100,null)!=null,"resident slot");
    check(K.count(s)==24 && K.register(s,"dcp_living","addon",0,"One too many","banner_02",1,100,null)==null,"player, residents and observations fill the board");
    K.publish(s,1,100);K.validate(s,1,1);
    local full=C.copy(K.query(s,0,"active"));
    s=K.fresh(1);
    for(local i=0;i<70;i++){local id=K.register(s,"native","native",100+i,"Old company "+i,"",1,100);K.close(s,id,1,true,i%2==0);}
    check(s.Records.len()==33 && s.Defeated==35 && s.NextUID==71,"bounded archive preserves allocator and lifetime credit");
    K.publish(s,1,0);check(K.query(s,1,"destroyed").Rows.len()==7,"archive paging");K.validate(s,1,1);
    local archive=K.query(s,0,"destroyed"),archiveRows=[];
    for(local page=0;page<3;page++)foreach(r in K.query(s,page,"destroyed").Rows)archiveRows.push(r);
    for(local i=0;i<60;i++){local id=K.register(s,"addon","addon",500+i,"Charter","",1,100,"charter_"+i);check(id!=null,"external lifetime key "+i);K.close(s,id,1,true);}
    check(K.register(s,"addon","addon",900,"Extra","",1,100,"extra")==null && K.register(s,"addon","addon",901,"Reused","",1,100,"charter_0")==null,"external tombstones stop at sixty and are never reused");
    K.publish(s,8,0);K.publish(s,15,0);K.validate(s,1,15);
    local stress=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});stress.Day=15;stress.Companies=s;
    local f=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(stress),f);
    local loaded=D.Persistence.read(f);check(loaded.Companies.Defeated==35 && loaded.Companies.Keys.len()==60,"company limits actual MSU roundtrip");
    b=C.copy(stress);b.Companies.Records["1"].NativeID=-1;rejects(function(){C.validate(b);},"corrupt company binding rejected atomically");
    b=C.copy(stress);b.Schema=1;rejects(function(){C.validate(b);},"historical schema rejected without migration");
    // Fill all active/archive/report slots alongside maximal history and provider key storage.
    // 0.8 measured board: 60 external tombstones, 32 retained closed rows, 8 live observations.
    local maximum=K.fresh(1);
    for(local i=0;i<60;i++){local id=K.register(maximum,"addon","addon",1500+i,"Old charter "+i,"",1,100,"old_"+i);K.close(maximum,id,1,true);}
    for(local i=0;i<8;i++)K.register(maximum,"native","native",3000+i,"Native "+i,"",1,100);
    local longName="";for(local i=0;i<90;i++)longName+="M";
    foreach(k,r in maximum.Records){r.Name=longName+format("%06d",r.UID);r.Employer={Name=longName+format("%06d",r.UID),Day=1};r.Region={Name=longName+format("%06d",r.UID+80),Day=1};}
    K.publish(maximum,1,100);K.publish(maximum,8,200);
    local joint=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});joint.Day=8;joint.Companies=maximum;
    local maxText="";for(local i=0;i<596;i++)maxText+="T";
    for(local i=0;i<512;i++)C.row(joint,"stories","Long record "+i,maxText+format("%04d",i));
    for(local i=0;i<8;i++){local keys={};for(local j=0;j<128;j++)keys["key_"+j]<-true;joint.ProviderKeys["provider_"+i]<-keys;}
    C.validate(joint);local jf=flags(),jp=D.CompactCodec.pack(joint);D.Persistence.checkPacked(jp);D.Mod.Serialization.flagSerialize("Company",jp,jf);
    local jointFlags=jf.m.len();check(D.Persistence.read(jf).Companies.Current.Rows.len()==41 && jointFlags<65535,"maximal company reports and history coexist in MSU bounds");
    print("COMPANY_STORAGE flags="+jointFlags+" chunks="+jp.Chunks.len()+" tokens="+jp.Tokens+"\n");
    // Engine party shell; callbacks below are extracted vanilla functions, not simulated success writes.
    local entities={},mercs=[],employer="House First",renown=400;
    function party(id,name="The Wolves") {
        local p={ID=id,Name=name,Flags=flags(),Strength=150.0,OriginalStrength=150.0,Banner="banner_02",Visible=false,Hostile=true,Faction=4,
            m={IsAlive=true,IsDestructible=true},Troops=[1],Body="figure_mercenary_01",Loot={Money=0,ArmorParts=0,Medicine=0,Ammo=0},
            getID=function(){return this.ID;},getName=function(){return this.Name;},setName=function(v){this.Name=v;},
            getFlags=function(){return this.Flags;},isAlive=function(){return this.m.IsAlive;},isNull=function(){return false;},
            isLocation=function(){return false;},isAlliedWithPlayer=function(){return !this.Hostile;},
            isHiddenToPlayer=function(){return !this.Visible;},isVisibleToEntity=function(p,r){return this.Visible;},
            getOriginalStrength=function(){return this.OriginalStrength;},getStrength=function(){return this.Strength;},getBanner=function(){return this.Banner;},
            getFaction=function(){return this.Faction;},setFaction=function(v){this.Faction=v;},
            getTile=function(){return {ID=1,Coords={X=1,Y=1}};},getVisionRadius=function(){return 10;},
            getTroops=function(){return this.Troops;},clearTroops=function(){this.Troops=[];},setOrders=function(v){},
            hasLabel=function(k){return false;},fadeAndDie=function(){},getLoot=function(){return this.Loot;},
            getSprite=function(k){local p=this;return {getBrush=function(){return {Name=p.Body};},setBrush=function(v){if(k=="banner")p.Banner=v;else p.Body=v;}};},
            getPos=function(){return {X=20,Y=20};},setPos=function(v){},setDescription=function(v){},setFootprintType=function(v){},addToInventory=function(v){},
            updatePlayerRelation=function(){},getController=function(){return {hasOrders=function(){return true;}};}};
        entities[id.tostring()]<-p;return p;
    }
    local player=party(1,"Player");player.Hostile=false;
    player.isAbleToSee<-::NativeFunctions["scripts/entity/world/world_entity"].isAbleToSee;
    local manager={m={Mercenaries=mercs,LastMercUpdateTime=0,Settlements=[]}};
    manager.getMercenaries<-::NativeFunctions["scripts/entity/world/entity_manager"].getMercenaries;
    ::World={Flags=flags(),EntityManager=manager,State={m={PartiesInCombat=[]},getPlayer=function(){return player;},getTileRegion=function(t){return {Name="The March"};}},
        getTime=function(){return {Days=::TestDay};},getEntityByID=function(id){return id.tostring() in entities ? entities[id.tostring()] : null;},
        Assets={getName=function(){return "Player";},getBanner=function(){return "banner_01";},getBusinessReputation=function(){return renown;}},
        FactionManager={getFaction=function(id){return {getName=function(){return employer;}};},isCivilWar=function(){return false;}}};
    D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});D.Ready=true;D.Loading=false;::TestDay=1;R.reset();
    local p=party(10);mercs.push(p);R.scan(true);s=D.Data.Companies;uid=p.Flags.get("DCP.CompanyUID");
    check(s.Current==null,"initial report waits for native company population");
    local companion=party(12,"Companion");companion.OriginalStrength=0;mercs.push(companion);R.scan(true);
    check(s.Records["3"].Score==700,"native mercenary with zero OriginalStrength initializes from actual observed troops");
    companion.Strength=300;R.scan(true);check(s.Records["3"].Score==700,"fallback initialization is retained through native troop changes");
    local observation={getOriginalStrength=function(){return 0;},getStrength=function(){return 0;}};
    check(R.initialEstimate(observation)==null,"native company without any valid strength remains unassessed");
    observation.getStrength=function(){return 133;};check(R.initialEstimate(observation)==625,"first valid observed strength uses documented rounding");
    observation.getOriginalStrength=function(){return 150;};check(R.initialEstimate(observation)==700,"valid native original strength takes precedence");
    check(uid==2 && s.Current.ID==1 && s.Records["2"].Employer==null,"actual native registry initializes public board without hidden employer");
    local initial=::CompanyProfile.getCompanies();p.Strength=300;employer="House Hidden";R.scan(true);
    check(s.Records["2"].Score==700 && ::CompanyProfile.getCompanies().Rows[0].Employer==null,"refill and hidden employment never reset fame or publish intel");
    p.Visible=true;R.scan();check(s.Records["2"].Employer.Name=="House Hidden" && s.Records["2"].Employer.Day==1,"native visibility records independently dated knowledge");
    p.Visible=false;employer="New hidden house";::TestDay=8;R.scan();
    local view=::CompanyProfile.getCompanies();check(view.Rows[0].Employer.Name=="House Hidden" && view.Rows[0].Employer.Day==1 && view.Day==8,"weekly report retains last observed employer");
    view.Rows[0].Employer.Name="Forged";check(s.Records["2"].Employer.Name=="House Hidden" && !("NativeID" in view.Rows[0]),"detached public rows exclude native bindings");
    // Real hiring callback clears/refills troops and sets employer; estimate must be untouched.
    local settlement={isNull=function(){return false;},isAlive=function(){return true;},getTile=function(){return {ID=1,Coords={X=1,Y=1},getDistanceTo=function(t){return 100;}};},getFactions=function(){return [4];},getOwner=function(){return {getID=function(){return 5;}};},isIsolated=function(){return false;}};
    local consts={World={Spawn={Mercenaries=[]},Common={assignTroops=function(p,spawn,budget,extra){p.Strength=300;p.Troops=[1,2,3];}},FootprintsType={Mercenaries=1}},Strings={MercenaryCompanyNames=["New Swords"]},PlayerBanners=["banner_03"]};
    local math={min=::Math.min,rand=function(a,b){return a.tointeger();}},order={m={TargetSettlement=settlement},World=::World,Const=consts,Math=math,getController=function(){return {popOrder=function(){}};}};
    local before=s.Records["2"].Score;
    ::NativeFunctions["scripts/ai/world/orders/mercenary_order"].onExecute.call(order,p,true);R.scan();
    check(p.Faction==5 && p.Troops.len()==3 && p.Flags.get("DCP.CompanyUID")==uid && s.Records["2"].Score==before,"actual native hire/refill retains identity and assessment");
    // Execute real native spawning, uniqueness and registry cleanup with engine constructors supplied.
    manager.World<-::World;manager.Const<-consts;manager.Math<-math;manager.Time<-{getVirtualTimeF=function(){return 10.0;}};
    manager.WeakTableRef<-function(p){return p;};manager.createVec<-function(x,y){return {X=x,Y=y};};manager.getSettlements<-function(){return [settlement];};
    ::World.spawnEntity<-function(path,coords){return party(11,"New Swords");};
    local manage=wrap("scripts/entity/world/entity_manager","manageAIMercenaries",::NativeFunctions["scripts/entity/world/entity_manager"].manageAIMercenaries,manager);
    companion.m.IsAlive=false;manage();local spawned=entities["11"],replacementUID=spawned.Flags.get("DCP.CompanyUID");
    check(mercs.len()==2 && replacementUID==4 && spawned.Flags.get("IsMercenaries"),"actual native spawning receives fresh campaign identity");
    // Genuine missing binding vs a different party reusing the engine ID/name/banner.
    mercs.remove(0);R.scan(true);check(s.Records["2"].Status=="unknown","missing registry entry is unknown not destroyed");
    mercs.push(p);R.scan(true);check(s.Records["2"].Status=="active" && s.Records["2"].Gap,"genuine flagged party rediscovered");
    local impostor=party(10);mercs[1]=impostor;R.scan(true);
    check(impostor.Flags.get("DCP.CompanyUID")!=uid && s.Records["2"].Status=="unknown","reused native ID and display name cannot inherit UID");
    // Actual vanilla party loss delegates to native world_entity, which verifies destructibility.
    manager.onWorldEntityDestroyed<-function(p,player){return;};
    function loss(p) {
        p.World<-::World;p.world_entity<-{onCombatLost=::NativeFunctions["scripts/entity/world/world_entity"].onCombatLost.bindenv(p)};
        p.fadeOutAndDie<-::NativeFunctions["scripts/entity/world/world_entity"].fadeOutAndDie;
        return wrap("scripts/entity/world/party","onCombatLost",::NativeFunctions["scripts/entity/world/party"].onCombatLost,p);
    }
    local lose=loss(spawned);::World.State.m.PartiesInCombat=[spawned];R.capture();R.outcome("victory",false);
    spawned.m.IsDestructible=false;lose();check(s.Records["4"].Status=="active","native indestructible loss is not company death");
    spawned.m.IsDestructible=true;
    spawned.Troops=[];spawned.onCombatLost<-lose;
    local fortress=party(99,"Fortress");fortress.isLocation=function(){return true;};
    ::World.State.m.PartiesInCombat=[spawned,fortress];
    ::World.FactionManager.onCombatFinished<-function(){};
    ::World.Statistics<-{Flags=flags(),getFlags=function(){return this.Flags;}};
    ::World.getPlayerRoster<-function(){return {getSize=function(){return 0;}};};
    ::World.Assets.isIronman<-function(){return false;};
    local ws=::World.State;ws.World<-::World;ws.logDebug<-function(s){};
    ws.Time<-{setVirtualTime=function(t){},getRealTime=function(){return 10;}};ws.Math<-{seedRandom=function(t){}};
    ws.m.CombatStartTime<-0;ws.m.CombatSeed<-0;ws.m.EscortedEntity<-null;
    ws.show<-function(){};ws.showGameFinishScreen<-function(v){};
    local finish=wrap("scripts/states/world_state","onCombatFinished",::NativeFunctions["scripts/states/world_state"].onCombatFinished,ws);finish();
    check(s.Records["4"].Status=="destroyed" && s.Defeated==1 && ws.m.PartiesInCombat.len()==0,"actual native world settlement closes party and consumes captured participants");
    lose();R.settle();
    check(s.Current.Early && s.Current.Day==8 && s.NextReport==15 && s.Defeated==1 && D.Data.Counters.battles==0,"witnessed death early report does not double-count battle");
    local other=impostor;loss(other)();R.settle();check(s.Defeated==1 && s.Records[other.Flags.get("DCP.CompanyUID").tostring()].Status=="destroyed","nearby offscreen destruction gives no player credit");
    local retired=::CompanyProfile.getCompanies(0,"destroyed");check(retired.Total==1,"offscreen fate stays internal until scheduled report");
    ::TestDay=15;R.scan();check(::CompanyProfile.getCompanies(0,"destroyed").Total==2,"offscreen fate publishes on normal cadence");
    local survivor=party(30,"Survivors");mercs.push(survivor);R.scan();local survivorUID=survivor.Flags.get("DCP.CompanyUID"),sr=s.Records[survivorUID.tostring()];
    ::World.State.m.PartiesInCombat=[survivor,survivor];R.capture();R.outcome("defeat",false);local priorScore=sr.Score;R.settle();R.settle();
    check(sr.Score==priorScore+25 && sr.Status=="active","confirmed hostile surviving victory adjusts estimate once");
    R.capture();R.outcome("victory",false);R.settle();check(sr.Score==priorScore,"surviving hostile defeat loses 25 without destruction");
    R.capture();R.outcome("withdrawal",false);R.settle();check(sr.Score==priorScore,"withdrawal gives no invented score result");
    survivor.Hostile=false;R.capture();R.outcome("victory",true);R.settle();check(sr.Score==priorScore,"arena excludes company score adjustment");
    R.capture();R.outcome("victory",false);R.settle();check(sr.Score==priorScore+25,"captured allied participant gains on player victory");
    local foreignFlags=flags(),staleEpoch=D.Epoch-1;R.lost(survivor,staleEpoch,::World.Flags,survivor.Flags,survivorUID);
    R.lost(survivor,D.Epoch,foreignFlags,survivor.Flags,survivorUID);check(sr.Status=="active" && s.Defeated==1,"stale campaign loss cannot change company fate");
    // Addon facade: runtime party only, stable owner/key, no native interception or stale context.
    local addon=party(20,"Addon Freeblades"),id=provider.registerCompany(D.Epoch,addon,"freeblades",250);
    check(id!=null && provider.registerCompany(D.Epoch,addon,"freeblades",999)==id && s.Records[id.tostring()].Score==250,"provider first assessment only and idempotent live binding");
    check(provider.registerCompany(D.Epoch-1,addon,"stale",100)==null && provider.registerCompany(D.Epoch,player,"player",100)==null,"stale context and player registration refused");
    check(provider.registerCompany(D.Epoch,addon,"other_key",100)==null,"one party cannot own multiple charters");
    check(foreignProvider.registerCompany(D.Epoch,addon,"freeblades",100)==null,"one party cannot be stolen by a second provider facade");
    local copied=party(21);copied.Flags.set("DCP.CompanyUID",id);check(provider.registerCompany(D.Epoch,copied,"freeblades",100)==null,"copied UID flag cannot impersonate live binding");
    local beforeRebind=D.CompactCodec.pack(D.Data).Digest;
    R.reset();R.reacquire();
    check(R.Owners[id.tostring()]==addon.Flags && R.Owners[survivorUID.tostring()]==survivor.Flags,"paused native load reacquires addon and native owner flags before the next scan");
    check(R.Owners.len()==2 && !("21" in R.Owners),"reload ownership excludes copied bindings and terminal or unknown parties");
    check(D.CompactCodec.pack(D.Data).Digest==beforeRebind,"reload owner reacquisition leaves saved reports, assessments and dates unchanged");
    local realFlags=addon.Flags;addon.Flags=flags();R.reset();R.reacquire();
    check(!(id.tostring() in R.Owners),"reload refuses a reused native ID without its saved UID flag");
    addon.Flags=realFlags;R.reacquire();
    loss(addon)();local newAddon=party(22);check(provider.registerCompany(D.Epoch,newAddon,"freeblades",100)==null,"destroyed charter cannot respawn");
    check(s.Records[id.tostring()].Status=="destroyed","native loss immediately after reload is recorded without a manager scan");
    C.validate(D.Data);
    local saved=C.copy(D.Data),ff=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(saved),ff);local savedFlagBytes=C.copy(ff.m);D.Data=D.Persistence.read(ff);R.reset();
    manager.m.NextSituationID<-42;local nativeStream=[];
    local streamOut={writeI32=function(v){nativeStream.push(v);},writeU8=function(v){nativeStream.push(v);},writeU32=function(v){nativeStream.push(v);}};
    ::NativeFunctions["scripts/entity/world/entity_manager"].onSerialize.call(manager,streamOut);
    local streamAt=0,streamIn={readI32=function(){return nativeStream[streamAt++];},readU8=function(){return nativeStream[streamAt++];},readU32=function(){return nativeStream[streamAt++];}};
    manager.m.Mercenaries=[];manager.buildRoadAmbushSpots<-function(){};
    ::NativeFunctions["scripts/entity/world/entity_manager"].onDeserialize.call(manager,streamIn);R.scan(true);
    check(manager.m.Mercenaries.len()==1 && manager.m.Mercenaries[0]==survivor && survivor.Flags.get("DCP.CompanyUID")==survivorUID,"actual native registry save restores genuine party references and company binding");
    check(D.Data.Companies.NextUID==saved.Companies.NextUID && D.Data.Companies.Defeated==1,"company MSU reload restores identities and terminal credit");
    ::TestDay=22;R.scan();local futureReport=D.Data.Companies.Sequence;ff.m=C.copy(savedFlagBytes);D.Data=D.Persistence.read(ff);::TestDay=15;R.reset();R.scan(true);
    check(D.Data.Companies.Sequence<futureReport && D.Data.Companies.Sequence==saved.Companies.Sequence && D.Data.Companies.NextUID==saved.Companies.NextUID,"company report rollback follows campaign snapshot without future data");
    // A battle can settle before the native manager's delayed first population.
    // It must retain the witnessed fate without bootstrapping a partial board.
    local priorData=D.Data,priorRegistry=manager.m.Mercenaries,priorDay=::TestDay,priorParticipants=::World.State.m.PartiesInCombat;
    D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});R.reset();::TestDay=1;manager.m.Mercenaries=[];
    local early=party(98,"Early opponent"),earlyUID=provider.registerCompany(D.Epoch,early,"early_opponent",100);
    ::World.State.m.PartiesInCombat=[early];R.capture();R.outcome("victory",false);
    R.Finishing=R.Battle;loss(early)();R.Finishing=null;R.settle();
    check(D.Data.Companies.Current==null && ::CompanyProfile.getCompanies().ReportID==0 && D.Data.Companies.Defeated==1,"early witnessed battle waits for initial native population without losing credit");
    manager.m.Mercenaries=[party(95,"First native"),party(96,"Second native")];R.scan(true);
    check(D.Data.Companies.Current!=null && !D.Data.Companies.Current.Early && ::CompanyProfile.getCompanies(0,"destroyed").Total==1,"first complete native report includes the deferred witnessed fate once");
    D.Data=priorData;manager.m.Mercenaries=priorRegistry;::TestDay=priorDay;::World.State.m.PartiesInCombat=priorParticipants;
    // Retained native IDs are insufficient if party flags are absent after a replacement.
    D.Data=saved;R.reset();
    local empty=K.query(K.fresh(1),0,"active");
    local unknownState=K.fresh(1);local unknownID=K.register(unknownState,"native","native",40,"A missing company","",1,null);K.close(unknownState,unknownID,1);K.publish(unknownState,1,0);
    local fixtures={Active=initial,Full=full,Destroyed=archive,DestroyedRows=archiveRows,Unknown=K.query(unknownState,0,"unknown"),Empty=empty,Observed=K.query(saved.Companies,0,"active")};
    D.Data=oldData;::World=oldWorld;::TestDay=oldDay;R.reset();return fixtures;
};
