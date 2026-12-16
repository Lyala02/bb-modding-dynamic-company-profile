// Actual production adapters/order bodies with declared native engine services.
return function(root,check,rejects,wrap) {
    local D=::DynamicCompanyProfile,C=D.Core,V=D.Ventures,R=D.VentureRuntime;
    local oldData=D.Data,oldWorld=::World,oldConst=::Const,oldDay=::TestDay,oldEpoch=D.Epoch,oldReady=D.Ready,oldLoading=D.Loading;
    local oldNew="new" in getroottable() ? getroottable()["new"] : null,oldWeak="WeakTableRef" in getroottable() ? ::WeakTableRef : null;
    local oldInherit="inherit" in getroottable() ? getroottable().inherit : null;
    local oldOwners=D.CompanyRuntime.Owners,oldBattle=D.CompanyRuntime.Battle,oldFinishing=D.CompanyRuntime.Finishing;
    local entities={},sites=[],nextID=100,visible=false,distance=30,spawns=0;
    function tile(id){return {ID=id,Coords={X=id,Y=0},getDistanceTo=function(other){return distance;}};}
    function party(id) {
        local p={ID=id,Name="Party "+id,Banner="banner_01",Flags=flags(),Troops=[],Orders=[],Tile=tile(500),Faction=2,Hostile=false,Combat=false,Opponents=[],FadeCalls=0,
            m={IsAlive=true,IsDestructible=true},Loot={Money=0,Ammo=0,Medicine=0,ArmorParts=0},
            getID=function(){return this.ID;},getName=function(){return this.Name;},setName=function(v){this.Name=v;},setDescription=function(v){},
            getFlags=function(){return this.Flags;},getBanner=function(){return this.Banner;},isAlive=function(){return this.m.IsAlive;},isNull=function(){return false;},
            isLocation=function(){return false;},isAlliedWithPlayer=function(){return !this.Hostile;},isHiddenToPlayer=function(){return !visible;},isAbleToSee=function(p){return visible;},
            isInCombat=function(){return this.Combat;},getFaction=function(){return this.Faction;},setFaction=function(v){this.Faction=v;},updatePlayerRelation=function(){},
            getTile=function(){return this.Tile;},setFootprintType=function(t){},getLoot=function(){return this.Loot;},getTroops=function(){return this.Troops;},
            updateStrength=function(){},getStrength=function(){local n=0;foreach(t in this.Troops)n+=t.Strength;return n;},setOriginalStrength=function(v){},
            getSprite=function(k){local p=this;return {setBrush=function(v){if(k=="banner")p.Banner=v;}};},
            getController=function(){local p=this;return {getEntity=function(){return p;},getKnownOpponents=function(){return p.Opponents;},hasOrders=function(){return p.Orders.len()>0;},addOrder=function(v){p.Orders.push(v);},popOrder=function(){if(p.Orders.len())p.Orders.remove(0);},addOrderInFront=function(v){p.Orders.insert(0,v);}};},
            setOrders=function(v){},fadeOutAndDie=function(){this.FadeCalls++;this.m.IsAlive=false;},hasLabel=function(k){return false;},fadeAndDie=function(){}
        };entities[id.tostring()]<-p;return p;
    }
    function settlement(id){local s={ID=id,Alive=true,Allied=true,Isolated=false,isNull=function(){return false;},getID=function(){return this.ID;},
        isAlive=function(){return this.Alive;},isIsolated=function(){return this.Isolated;},isAlliedWithPlayer=function(){return this.Allied;},isAlliedWith=function(p){return this.Allied;},
        getTile=function(){return tile(this.ID);},getFactions=function(){return [2];},getOwner=function(){return {getID=function(){return 2;}};}};entities[id.tostring()]<-s;return s;}
    sites=[settlement(500),settlement(501)];local player=party(1);
    ::Const={Serialization={Version=100},World={Spawn={Unit={ID=0,Variant=0,Strength=0,Row=0,Name="",Script=null,Party=null,Faction=0}},FootprintsType={Mercenaries=1}},
        EntityType={Mercenary=1,MercenaryRanged=2},FactionType={Settlement=1},PlayerBanners=["banner_01","banner_02","banner_03","banner_04","banner_05","banner_06","banner_07","banner_08","banner_09","banner_10","banner_11","banner_12"]};
    ::World={Flags=flags(),getTime=function(){return {Days=::TestDay};},getEntityByID=function(id){if(id==0)throw "Virtual IDs must not be resolved as native actors";return id.tostring() in entities ? entities[id.tostring()] : null;},
        spawnEntity=function(path,coords){spawns++;local p=party(nextID++);p.Tile=tile(coords.X);return p;},
        State={m={AutoAttack=null,AutoEnterLocation=null,EscortedEntity=null,LastEntityHovered=null,PartiesInCombat=[],IsStartingCombat=false,CurrentActionState=null},getPlayer=function(){return player;},getTileRegion=function(t){return {Name="Observed district"};}},
        Assets={getName=function(){return "Player";},getBanner=function(){return "banner_01";},getBusinessReputation=function(){return 2000;}},
        FactionManager={getFaction=function(id){return {getName=function(){return "Friendly employer";}};},isCivilWar=function(){return false;}},
        EntityManager={getSettlements=function(){return sites;},getMercenaries=function(){return [];},onWorldEntityDestroyed=function(p,c){}},getPlayerRoster=function(){return {getAll=function(){return [];}};}
    };
    ::WeakTableRef<-function(p){return p;};getroottable().inherit<-function(path,definition){return definition;};
    dofile(root+"/mod/scripts/ai/world/orders/dcp_venture_order.nut");
    getroottable()["new"]<-function(path){return {Path=path,Target=null,Sequence=0,setTime=function(v){},setDestination=function(t){this.Target=t;},setRoadsOnly=function(v){},configure=function(s,seq){this.Target=s;this.Sequence=seq;}};};
    D.Ready=true;D.Loading=false;D.Epoch++;::TestDay=1;D.Data=C.fresh(1);R.reset();D.CompanyRuntime.reset();
    check(V.initialize(D.Data) && D.Data.Companies.Keys.len()==6,"six procedural companies preallocate identities without native parties");
    D.CompanyRuntime.scan(true);D.CompanyRuntime.reacquire();
    D.Companies.publish(D.Data.Companies,1,2000); // Controlled initial report, not organic population evidence.
    foreach(key,r in D.Data.Ventures.Companies)check(r.State=="offscreen" && D.Data.Companies.Records[r.UID.tostring()].Status=="active","offscreen records are never mistaken for missing native bindings");
    ::TestDay=8;V.tick(D.Data,8);visible=true;
    check(!R.materialize(V.Keys[0]) && spawns==0,"materialization refuses a visible settlement");
    R.reset();visible=false;distance=2;check(!R.materialize(V.Keys[0]) && spawns==0,"materialization refuses a nearby settlement");
    R.reset();distance=30;check(R.materialize(V.Keys[0]) && R.materialize(V.Keys[1]),"two eligible ledger companies materialize at actual unseen friendly sites");
    check(!R.materialize(V.Keys[2]) && spawns==2,"a third procedural party cannot bypass the physical cap");
    local key=V.Keys[0],row=D.Data.Ventures.Companies[key],uid=row.UID,p=entities[row.NativeID.tostring()],name=row.Name,banner=row.Banner;
    // Controlled ledger rollback lets both ambiguity variants use the same two
    // native parties. Closing a record alone never frees a physical slot.
    local boundLedger=C.copy(D.Data);
    foreach(mismatch in ["name","flag"]) {
        if(mismatch=="name")p.Name="A name altered outside the owned ledger";
        else p.Flags.set("DCP.CompanyUID",uid+1000);
        R.reacquire();
        check(D.Data.Ventures.Companies[key].State=="closed" && p.isAlive(),"ambiguous identity closes its ledger without deleting the still-live party");
        check(R.occupied()==2 && !R.materialize(V.Keys[2]) && spawns==2,"a still-live ambiguous party reserves its physical slot against a third materialization");
        p.Name=name;p.Flags.set("DCP.CompanyUID",uid);D.Data=C.copy(boundLedger);R.reacquire();
    }
    row=D.Data.Ventures.Companies[key];
    check(p.Name==name && p.Banner==banner && p.Flags.get("DCP.CompanyUID")==uid && p.Troops.len()==V.count(row.Troops),"native name, banner, UID and roster come from the same ledger company");
    check(p.Loot.Money<=200 && p.Loot.Money!=row.Treasury && !p.Flags.has("IsMercenaries"),"battle loot is capped separately from treasury and does not opt into vanilla mercenary registry behavior");
    local originalCopy=C.copy,copyCalls=0;
    C.copy=function(value,depth=0){copyCalls++;return originalCopy.call(C,value,depth);};
    check(!R.dematerialize(p) && copyCalls==0,"unsettled physical work refuses transition before any campaign or ledger copying");C.copy=originalCopy;
    // Every fixed role/tier class calls the production loadout helper.
    for(local role=0;role<3;role++)for(local tier=0;tier<3;tier++) {
        local equipped=[],bag=[];dofile(root+"/mod/"+R.path(role,tier)+".nut");
        local actor={getItems=function(){return {equip=function(item){equipped.push(item.Path);},addToBag=function(item){bag.push(item.Path);}};}};
        getroottable()["dcp_venture_"+R.RoleNames[role]+"_"+tier].assignRandomEquipment.call(actor);
        check(equipped.len()==R.Loadouts[role][tier].len() && bag.len()==(role==2 ? 1:0),"fixed native role/tier constructs actual expected equipment");
    }
    local control={m={Orders=[]},getEntity=function(){return p;}},hasOrders=wrap("scripts/ai/world/world_controller","hasOrders",::NativeFunctions["scripts/ai/world/world_controller"].hasOrders,control);
    local employer=wrap("scripts/factions/faction","update",function(ignoreDelay=false,isNewCampaign=false){return hasOrders();},{});
    check(!hasOrders() && employer() && !hasOrders(),"native employer cannot idle-despawn an owned venture, while its own scheduler sees the real controller");
    control.getEntity=function(){return player;};check(!employer(),"ordinary native parties pass through the same employer guard unchanged");
    // Execute the production owned order, including real inherited target serde.
    dofile(root+"/artifacts/reference/vanilla/scripts/ai/world/world_controller.nut");
    local nativeController=p.getController();nativeController.m<-{ActiveBehavior=null,LastBehavior=null};
    nativeController.getActiveBehavior<-::world_controller.getActiveBehavior;
    nativeController.execute<-::world_controller.execute;
    local order=clone ::dcp_venture_order;order.m={TargetSettlement=null,Sequence=0,ArrivedDay=0};order.World<-::World;
    order.getController<-function(){return nativeController;};order.new<-getroottable()["new"];
    order.execute<-function(entity,changed){return this.onExecute(entity,changed);};
    order.setSettlement<-function(s){this.m.TargetSettlement=s;};
    order.world_behavior<-{onSerialize=function(out){out.writeI32(77);},onDeserialize=function(input){if(input.readI32()!=77)throw "base order marker changed";}};
    order.mercenary_order<-{onSerialize=::NativeFunctions["scripts/ai/world/orders/mercenary_order"].onSerialize.bindenv(order),onDeserialize=::NativeFunctions["scripts/ai/world/orders/mercenary_order"].onDeserialize.bindenv(order)};
    local target=entities[row.Job.Destination.tostring()];order.configure(target,row.Job.Sequence);p.Orders=[];
    if(target.getTile().ID!=p.getTile().ID){order.onExecute(p,false);check(p.Orders.len()==1 && p.Orders[0].Path=="scripts/ai/world/orders/move_order","patrol work first inserts a real native movement order");p.Orders=[];}
    ::TestDay=row.Job.Due;local treasury=row.Treasury;
    check(!R.service(p,target,row.Job.Sequence,0) && D.Data.Ventures.Companies[key].Treasury==treasury,"elapsed clock without actual arrival/service cannot pay a physical mission");
    local beforeStale=D.CompactCodec.pack(D.Data).Digest;
    check(R.service(p,target,row.Job.Sequence+1,::TestDay-1) && D.CompactCodec.pack(D.Data).Digest==beforeStale,"a stale mission sequence cannot settle a newer physical assignment");
    p.Tile=target.getTile();order.onExecute(p,false);
    check(!D.Data.Ventures.Companies[key].Job.Settled && order.m.ArrivedDay==::TestDay,"arrival starts an observed service interval instead of paying immediately");
    local wire=[],out={writeI32=function(v){wire.push(v);},writeU32=function(v){wire.push(v);}};order.onSerialize(out);
    local at=0,input={readI32=function(){return wire[at++];},readU32=function(){return wire[at++];}};
    order.m.TargetSettlement=null;order.m.ArrivedDay=0;order.onDeserialize(input);
    check(order.m.TargetSettlement==target && order.m.ArrivedDay==::TestDay && order.m.Sequence==row.Job.Sequence,"native order target, mission sequence and actual arrival day survive serialization");
    local uninterruptedData=C.copy(D.Data),uninterruptedOrder=clone order.m,arrivalDay=::TestDay;
    local interruption={execute=function(entity,changed){entity.Tile=tile(999);entity.Tile=target.getTile();return true;}};
    ::TestDay=arrivalDay+1;nativeController.m.ActiveBehavior=interruption;nativeController.execute(p);
    nativeController.m.ActiveBehavior=order;nativeController.execute(p);
    check(!D.Data.Ventures.Companies[key].Job.Settled && order.m.ArrivedDay==::TestDay,"a different native behavior leaving and returning before the order executes restarts service");
    ::TestDay++;nativeController.execute(p);
    check(D.Data.Ventures.Companies[key].Job.Settled && D.Data.Ventures.Companies[key].Job.Outcome=="verified_paid","a full new uninterrupted service interval can settle after the interruption");
    // A save while the intervening behavior is still current must not make
    // its stale arrival look continuous when LastBehavior resets after load.
    D.Data=C.copy(uninterruptedData);order.m=clone uninterruptedOrder;::TestDay=arrivalDay+1;
    nativeController.m.LastBehavior=interruption;wire=[];order.onSerialize(out);at=0;order.onDeserialize(input);
    check(order.m.ArrivedDay==0,"saving during an intervening behavior drops stale arrival credit without changing the order wire shape");
    nativeController.m.LastBehavior=null;nativeController.m.ActiveBehavior=order;nativeController.execute(p);
    check(!D.Data.Ventures.Companies[key].Job.Settled && order.m.ArrivedDay==::TestDay,"first execution after loading an interrupted save starts a new service interval");
    D.Data=uninterruptedData;order.m=clone uninterruptedOrder;::TestDay=arrivalDay+1;
    nativeController.m.LastBehavior=null;nativeController.m.ActiveBehavior=order;nativeController.execute(p);row=D.Data.Ventures.Companies[key];
    check(order.m.ArrivedDay==arrivalDay,"a valid ongoing interval keeps its serialized arrival on the first native execution after load");
    check(row.Job.Settled && row.Job.Outcome=="verified_paid","native arrival plus actual service settles the physical job");
    treasury=row.Treasury;local xp=row.Experience;
    check(R.service(p,target,row.Job.Sequence,::TestDay-1) && D.Data.Ventures.Companies[key].Treasury==treasury && D.Data.Ventures.Companies[key].Experience==xp,"repeated order callbacks cannot pay the same mission twice");
    p.Troops.remove(0);R.syncParty(p);row=D.Data.Ventures.Companies[key];
    check(V.count(row.Troops)==p.Troops.len() && row.Tier==0,"actual native casualties persist without physical recruitment or hidden equipment upgrades");
    local savedFlags=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(D.Data),savedFlags);local saved=D.Persistence.read(savedFlags);
    D.Data=saved;D.Epoch++;D.CompanyRuntime.reset();R.reset();R.reacquire();D.CompanyRuntime.reacquire();row=D.Data.Ventures.Companies[key];
    check(R.owned(p)==key && D.CompanyRuntime.Owners[uid.tostring()]==p.Flags && V.count(row.Troops)==p.Troops.len(),"fresh-context MSU load reacquires the same actual party and survivor roster");
    ::TestDay=16;D.Data.Day=16;
    local defaults=::World.State.m;::World.State.m={};::World.State.m.setdelegate(defaults);
    check(R.transitionSafe(p,target),"delegate-backed native idle defaults admit the positive safe-transition control");
    ::World.State.m=defaults;
    foreach(field in ["AutoAttack","AutoEnterLocation","EscortedEntity","LastEntityHovered"]) {
        ::World.State.m[field]=p;check(!R.dematerialize(p) && p.isAlive(),"direct player pursuit/interaction reference retains the physical company");::World.State.m[field]=null;
    }
    p.Combat=true;check(!R.dematerialize(p),"combat blocks dematerialization");p.Combat=false;
    visible=true;check(!R.dematerialize(p),"a visible company stays physical");visible=false;
    p.Opponents=[player];check(!R.dematerialize(p),"known nearby opposition retains the physical company");p.Opponents=[];
    local action=::World.State.m.CurrentActionState;delete ::World.State.m.CurrentActionState;
    check(!R.dematerialize(p),"unreadable native interaction state conservatively retains the party");::World.State.m.CurrentActionState<-action;
    local fade=p.fadeOutAndDie;p.fadeOutAndDie=function(){};
    check(!R.dematerialize(p) && D.Data.Ventures.Companies[key].State=="physical","a native fade that leaves the party alive cannot commit an offscreen copy");p.fadeOutAndDie=fade;
    // A same-campaign fade callback is allowed to publish genuinely newer
    // ledger state. A stale staged transition must not erase that work.
    local beforeCallback=C.copy(D.Data),callbackTreasury=D.Data.Ventures.Companies[key].Treasury,callbackReport=D.Data.Companies.Sequence;
    p.fadeOutAndDie=function(){
        this.m.IsAlive=false;D.Data.Ventures.Companies[key].Treasury++;
        D.Data.Companies.Records[uid.tostring()].Employer={Name="Observed during native fade callback",Day=16};
        D.Companies.publish(D.Data.Companies,16,2222);
    };
    check(!R.dematerialize(p) && !p.isAlive() && D.Data.Ventures.Companies[key].State=="physical","same-campaign callback mutation prevents the stale offscreen commit");
    check(D.Data.Ventures.Companies[key].Treasury==callbackTreasury+1,"fade callback treasury changes are preserved rather than overwritten by the staged transition");
    check(D.Data.Companies.Sequence==callbackReport+1 && D.Data.Companies.Records[uid.tostring()].Employer.Name=="Observed during native fade callback","fade callback observations and its newer report remain authoritative");
    R.reacquire();
    check(D.Data.Ventures.Companies[key].State=="closed" && D.Data.Companies.Sequence==callbackReport+1,"the dead ambiguous binding closes on reconciliation without replacing callback reports");
    // Controlled earlier-checkpoint restoration isolates the ordinary positive
    // transition below from this injected native callback.
    D.Data=beforeCallback;p.m.IsAlive=true;p.fadeOutAndDie=fade;R.reacquire();
    check(R.dematerialize(p) && !p.isAlive() && D.Data.Ventures.Companies[key].State=="offscreen","safe native removal commits the offscreen ledger only after the real party dies");
    check(D.Data.Companies.Records[uid.tostring()].NativeID==0 && D.Data.Ventures.Companies[key].UID==uid,"transition retains identity and removes only the native binding");
    check(D.Data.Ventures.Companies[key].HomeID==target.getID(),"offscreen transition retains the actual final settlement as its return site");
    check(!R.materialize(key),"transition cooldown prevents immediate rematerialization");
    ::TestDay=26;V.tick(D.Data,26);R.reset();
    check(R.materialize(key),"a later eligible company can return after its offscreen work and cooldown");
    row=D.Data.Ventures.Companies[key];p=entities[row.NativeID.tostring()];
    check(row.UID==uid && p.Name==name && p.Banner==banner && p.Troops.len()==V.count(row.Troops),"a second sighting uses the same name, banner and currently paid-for roster");
    check(p.Tile.ID==target.getTile().ID,"a later materialization returns to the real saved settlement rather than teleporting to another site");
    local binding=p.ID;delete entities[binding.tostring()];
    local beforeReport=D.Data.Companies.Sequence;visible=true;D.CompanyRuntime.scan(true);visible=false;
    check(D.Data.Ventures.Companies[key].State=="closed" && D.Data.Companies.Sequence>beforeReport,"an ambiguous binding and report publication both commit to the current registry");
    local other=D.Data.Ventures.Companies[V.Keys[1]],otherRecord=D.Data.Companies.Records[other.UID.tostring()];
    check(otherRecord.Employer!=null && otherRecord.Employer.Day==26,"a valid procedural party after an ambiguous row retains its observation in the rebased registry");
    R.reacquire();
    check(D.Data.Ventures.Companies[key].State=="closed" && !R.materialize(key),"missing physical binding closes unknown rather than generating a replacement");
    // A second real party loses through the existing native world battle path.
    local second=V.Keys[1],secondRow=D.Data.Ventures.Companies[second],loser=entities[secondRow.NativeID.tostring()];
    local cancelledTarget=entities[secondRow.Job.Destination.tostring()],beforeCancelled=secondRow.Treasury,beforeXP=secondRow.Experience;
    cancelledTarget.Alive=false;
    check(R.service(loser,cancelledTarget,secondRow.Job.Sequence,0) && D.Data.Ventures.Companies[second].Job.Outcome=="cancelled","a vanished destination cancels physical work honestly");
    check(D.Data.Ventures.Companies[second].Treasury<=beforeCancelled && D.Data.Ventures.Companies[second].Experience==beforeXP,"cancelled work receives no payment or company experience");
    cancelledTarget.Alive=true;
    loser.Hostile=true;loser.World<-::World;loser.world_entity<-{onCombatLost=::NativeFunctions["scripts/entity/world/world_entity"].onCombatLost.bindenv(loser)};
    loser.onCombatLost<-wrap("scripts/entity/world/party","onCombatLost",::NativeFunctions["scripts/entity/world/party"].onCombatLost,loser);
    ::World.State.m.PartiesInCombat=[loser];D.CompanyRuntime.capture();D.CompanyRuntime.outcome("victory",false);
    wrap("scripts/states/world_state","onCombatFinished",function(){loser.onCombatLost();},::World.State)();
    check(D.Data.Ventures.Companies[second].State=="destroyed" && D.Data.Companies.Records[secondRow.UID.tostring()].PlayerCredit,"actual native destruction preserves witnessed player-credit semantics and terminal identity");
    check(!R.materialize(second),"a destroyed procedural company is never resurrected");
    C.validate(D.Data);
    D.Data=oldData;::World=oldWorld;::Const=oldConst;::TestDay=oldDay;D.Epoch=oldEpoch;D.Ready=oldReady;D.Loading=oldLoading;
    D.CompanyRuntime.Owners=oldOwners;D.CompanyRuntime.Battle=oldBattle;D.CompanyRuntime.Finishing=oldFinishing;R.reset();
    if(oldNew==null)delete getroottable()["new"];else getroottable()["new"]=oldNew;
    if(oldWeak==null)delete getroottable().WeakTableRef;else ::WeakTableRef=oldWeak;
    if(oldInherit==null)delete getroottable().inherit;else getroottable().inherit=oldInherit;
};
