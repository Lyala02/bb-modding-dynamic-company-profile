// Real resident/lease functions against bounded native stand-ins. Never launches the game.
return function(check,rejects,wrap,root) {
	local D=::DynamicCompanyProfile,L=D.Living,R=D.LivingRuntime;
	local oldWorld=::World,oldConst=::Const,oldData=D.Data,oldRuntime=D.Runtime,oldCompanies=D.CompanyRuntime,oldReady=D.Ready,oldLoading=D.Loading,oldEpoch=D.Epoch,oldDay=::TestDay;
	local oldWeak="WeakTableRef" in getroottable() ? ::WeakTableRef : null;
	::Const={Serialization=oldConst.Serialization,FatalityType={None=0},EntityType={Mercenary=1,MercenaryRanged=2,Wardog=3},World={Spawn={Unit={ID=0,Variant=0,Strength=0,Row=0,Name="",Script="",Party=null,Faction=0}}},PlayerBanners=[]};
	for(local i=1;i<=16;i++)::Const.PlayerBanners.push("banner_"+(i<10 ? "0" : "")+i);
	::WeakTableRef<-function(p){return p;};::TestDay=50;
	local newFlags=function(){return {m={},get=function(k){return k in this.m ? this.m[k] : false;},has=function(k){return k in this.m;},set=function(k,v){this.m[k]<-v;},remove=function(k){if(k in this.m)delete this.m[k];}};};
	local tile=function(id,x){return {ID=id,SquareCoords={X=x,Y=0},Coords={X=x,Y=0},WorldPos={X=10000+x*180,Y=5000},getDistanceTo=function(t){return t.ID==this.ID ? 0 : t.ID==1 ? 30 : 1;}};};
	local sites=[];foreach(pair in [[1000,0],[2000,36]]) {
		local t=tile(pair[0],pair[1]);sites.push({Tile=t,isAlive=function(){return true;},isIsolated=function(){return false;},isAlliedWithPlayer=function(){return true;},isAlliedWith=function(p){return true;},getTile=function(){return this.Tile;},getPos=function(){return this.Tile.WorldPos;},getFactions=function(){return [2];},getOwner=function(){return {getID=function(){return 2;}};}});
	}
	local siteA=R.placeKey(sites[0].Tile),siteB=R.placeKey(sites[1].Tile);
	local controller=function(){return {Opponents=[],Orders=[],Popped=0,getKnownOpponents=function(){return this.Opponents;},getOrders=function(){return this.Orders;},popOrder=function(){this.Popped++;},addOrderInFront=function(o){this.Orders.insert(0,o);}};};
	local makeParty=function(id,t) {
		local p={ID=id,Tile=t,Flags=newFlags(),Alive=true,Combat=false,Hidden=true,Name="Native company",Banner="banner_16",Troops=[],Loot={Money=600,ArmorParts=20,Medicine=10,Ammo=40},Inventory=["supplies/bread_item"],Controller=controller(),Faction=2,FailStrength=false,
			getID=function(){return this.ID;},getTile=function(){return this.Tile;},getPos=function(){return {X=this.Tile.WorldPos.X-50,Y=this.Tile.WorldPos.Y-50};},getCombatID=function(){return 1;},getFlags=function(){return this.Flags;},isAlive=function(){return this.Alive;},isLocation=function(){return false;},isAlliedWithPlayer=function(){return false;},isInCombat=function(){return this.Combat;},isHiddenToPlayer=function(){return this.Hidden;},getController=function(){return this.Controller;},getTroops=function(){return this.Troops;},getLoot=function(){return this.Loot;},getInventory=function(){return this.Inventory;},getName=function(){return this.Name;},setName=function(n){this.Name=n;},getBanner=function(){return this.Banner;},getFaction=function(){return this.Faction;},setFaction=function(f){this.Faction=f;},updatePlayerRelation=function(){},setOrders=function(s){},
			getSprite=function(s){return {Party=this,setBrush=function(b){this.Party.Banner=b;}};},updateStrength=function(){if(this.FailStrength){this.FailStrength=false;throw "fixture partial strength failure";}},fadeOutAndDie=function(){this.Alive=false;}};
		p.Flags.set("IsMercenaries",true);for(local i=0;i<8;i++)p.Troops.push({ID=1,Strength=30.0});return p;
	};
	local player={Flags=newFlags(),Tile=tile(1,-40),Visible=false,getID=function(){return 1;},getFlags=function(){return this.Flags;},isAbleToSee=function(p){return this.Visible;},getTile=function(){return this.Tile;}};
	::World={Flags={},Assets={Name="Player Company",getName=function(){return this.Name;},getBanner=function(){return "banner_01";},getBusinessReputation=function(){return 1000;}},
		State={m={IsStartingCombat=false,CurrentActionState=null,PartiesInCombat=[],AutoAttack=null,AutoEnterLocation=null,EscortedEntity=null,LastEntityHovered=null},getPlayer=function(){return player;}},
		EntityManager={Parties=[],getMercenaries=function(){return this.Parties;},getSettlements=function(){return sites;}},Contracts={getActiveContract=function(){return null;}},
		FactionManager={Factions=[],getFactions=function(){return this.Factions;},isCivilWar=function(){return false;}},
		getEntityByID=function(id){foreach(p in this.EntityManager.Parties)if(p.ID==id)return p;return null;}};
	D.Runtime={owner=oldRuntime.owner,owns=oldRuntime.owns,unwrap=function(p){return p;},clean=function(s,max=96){return s.len()>max ? s.slice(0,max) : s;},day=function(){return ::TestDay;},current=function(epoch,flags){local D=::DynamicCompanyProfile;return D.Ready && !D.Loading && D.Epoch==epoch && ::World.Flags==flags;}};
	D.CompanyRuntime={Owners={},Battle=null,Finishing=null,live=function(p){return p!=null && p.isAlive() && ::World.getEntityByID(p.getID())==p;},observe=function(p,r){}};
	D.Ready=true;D.Loading=false;D.Epoch=77;R.reset();D.Data=D.Core.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);L.open(D.Data);D.Data.Day=50;D.Data.Living.Cursor=50;
	local v=null;foreach(k,row in D.Data.Living.Residents){row.LastDay=50;if(row.Charter=="pale_sashes")v=row;else row.Phase=L.Unknown;}
	v.Humans=2;v.HumanMilli=40000;v.Treasury=0;v.LeaseGen=1;v.LastPlace=siteA;
	check(!L.adoptRoster(D.Data,v.UID,8,0,240000,0) && v.Humans==2 && v.HumanMilli==40000 && v.Treasury==0,"a new quota birth cannot repair a depleted old company");
	local p=makeParty(99,sites[0].Tile);::World.EntityManager.Parties.push(p);
	local scope=R.beginBirth(::World.EntityManager,{});R.noteBirth(p);
	check(p.getPos().X!=sites[0].Tile.Coords.X-50 && R.birthSite(scope,p)==sites[0],"native births compare world-pixel positions with the settlement position, never axial tile coordinates");
	check(R.adopt(p,scope) && p.Troops.len()==2 && R.measure(p).HumanMilli==40000 && v.Humans==2 && v.Treasury==0,"a safe quota slot takes the real surviving cohort, not the newborn roster");
	check(v.Loot.Money==100 && p.Loot.Money==100 && p.Flags.get("DCP.LeaseGeneration")==2,"initial carried loot scales down and the native binding carries its generation");
	R.BirthScope=null;
	check(R.leased(p)==v.UID,"exact native party flags and generation resolve the lease");
	p.Flags.set("DCP.LeaseGeneration",1);check(R.leased(p)==null,"an old lease generation cannot drive the new company");p.Flags.set("DCP.LeaseGeneration",2);
	::TestDay=58;D.Data.Day=58;p.Tile=tile(3333,10);check(!R.retire(p) && p.Alive && v.PartyID==99,"unseen distance alone cannot retire a company on the road");p.Tile=sites[0].Tile;
	::World.State.m.AutoAttack=p;check(!R.retire(p) && p.Alive,"player pursuit protects a remote leased party");::World.State.m.AutoAttack=null;
	player.Visible=true;check(!R.retire(p) && p.Alive,"visible companies cannot disappear at a service boundary");player.Visible=false;
	local hunter=makeParty(88,sites[1].Tile);hunter.Controller.Opponents.push({Entity=p,Pos={},TTL=100});::World.FactionManager.Factions.push(null);::World.FactionManager.Factions.push({getUnits=function(){return [hunter];}});
	check(!R.retire(p) && p.Alive,"a remote enemy's native known-opponent record protects the company");hunter.Controller.Opponents.clear();
	local delegated={};delegated.setdelegate({TargetEntity=p});hunter.Controller.Orders.push({m=delegated});
	check(!R.retire(p) && p.Alive,"a protected order target inherited through a native m delegate blocks retirement");hunter.Controller.Orders.clear();
	check(R.referenceSafe(p),"nullable faction slots and unrelated ordinary native orders are safe");::World.FactionManager.Factions.clear();
	p.Loot.Money=17;p.Inventory.clear();check(R.retire(p) && !p.Alive && v.PartyID==0 && v.Humans==2 && v.Loot.Money==17,"safe service retirement preserves survivors and exact carried money");
	::TestDay=66;D.Data.Day=66;v.LastDay=66;v.RebuildUntil=65;
	local p2=makeParty(100,sites[0].Tile);::World.EntityManager.Parties.push(p2);local next=R.beginBirth(::World.EntityManager,{});R.noteBirth(p2);
	check(R.adopt(p2,next) && p2.Troops.len()==2 && p2.Loot.Money==17 && p2.Inventory.len()==0 && v.Treasury==0,"rotation cannot reset men, money or supplies");R.BirthScope=null;
	local standInCompanies=D.CompanyRuntime,liveCompanies=clone oldCompanies;
	liveCompanies.Owners=standInCompanies.Owners;liveCompanies.Battle=null;D.CompanyRuntime=liveCompanies;
	R.beginCombat(p2);local actualProof=R.Proof["100"],captain=v.Captain,generation=v.LeaseGen;
	wrap("scripts/entity/world/party","onCombatLost",function(){},p)();
	check(R.leased(p2)==v.UID && v.Captain==captain && R.Proof["100"]==actualProof,"a dead prior party cannot retire the newer captain, lease or tactical proof");
	wrap("scripts/entity/world/party","onCombatLost",function(){
		this.Alive=false;v.LeaseGen++;this.Flags.set("DCP.LeaseGeneration",v.LeaseGen);
	},p2)();
	check(v.Phase==L.Physical && v.PartyID==p2.ID && R.Proof["100"]==actualProof,"a lease generation replaced during the native loss cannot consume proof or settle the newer lease");
	p2.Alive=true;v.LeaseGen=generation;p2.Flags.set("DCP.LeaseGeneration",generation);
	local replacementProof=clone actualProof;
	wrap("scripts/entity/world/party","onCombatLost",function(){this.Alive=false;R.Proof["100"]=replacementProof;},p2)();
	check(v.Phase==L.Physical && R.Proof["100"]==replacementProof,"a proof replaced during native loss cannot be consumed by an earlier callback");
	p2.Alive=true;D.CompanyRuntime=standInCompanies;
	local originalTroops=clone p2.Troops,resetProof=function(){p2.Troops.clear();foreach(t in originalTroops)p2.Troops.push(t);R.beginCombat(p2);};
	local proofActor=function(id){return {ActorID=id,Alive=true,Dying=false,Troop=p2.Troops[0],getID=function(){return this.ActorID;},isAlive=function(){return this.Alive;},isDying=function(){return this.Dying;},getWorldTroop=function(){return this.Troop;},getType=function(){return ::Const.EntityType.Mercenary;}};};
	resetProof();local a=proofActor(3001),candidate=R.captureActorProof(a,"death");
	check(candidate!=null && !R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"a native no-op cannot commit a captured death candidate");
	resetProof();a=proofActor(3002);candidate=R.captureActorProof(a,"death");a.Alive=false;
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"a terminal actor whose original world troop remains is not a native casualty");
	resetProof();a=proofActor(3003);candidate=R.captureActorProof(a,"death");p2.Troops.remove(0);
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"removing a troop without the actor's terminal transition is not a casualty");
	resetProof();a=proofActor(3004);candidate=R.captureActorProof(a,"death");a.Alive=false;p2.Troops.remove(0);
	check(R.commitActorProof(candidate,"death") && !R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==1,"a successful native terminal transition commits once only after troop removal");
	resetProof();a=proofActor(3005);candidate=R.captureActorProof(a,"retreat");a.Alive=false;a.Dying=true;p2.Troops.remove(0);
	check(R.commitActorProof(candidate,"retreat") && R.Proof["100"].Retreats==1 && R.Proof["100"].Deaths==0,"native retreat can finish dying on removal without being reclassified as death");
	resetProof();a=proofActor(3006);candidate=R.captureActorProof(a,"death");local nested=R.captureActorProof(a,"retreat");a.Alive=false;p2.Troops.remove(0);
	check(nested==null && !R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"ambiguous nested terminal operations cannot mint casualty proof");
	resetProof();a=proofActor(3007);candidate=R.captureActorProof(a,"death");a.Alive=false;p2.Troops.remove(0);R.discardActorProof(candidate);
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0 && R.Proof["100"].Pending.len()==0,"a throwing native operation discards proof even after partial removal");
	resetProof();a=proofActor(3008);candidate=R.captureActorProof(a,"death");a.Alive=false;p2.Troops.remove(0);a.Troop={Party=p2};
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"a swapped actor world-troop pointer cannot spend the original candidate");
	resetProof();a=proofActor(3009);candidate=R.captureActorProof(a,"death");a.getID=function(){if(!this.Alive)R.beginCombat(p2);return this.ActorID;};a.Alive=false;p2.Troops.remove(0);
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"a proof replaced inside a terminal native getter is rechecked before any credit");
	resetProof();a=proofActor(3010);candidate=R.captureActorProof(a,"death");a.Alive=false;p2.Troops.remove(0);p2.Flags.set("DCP.LeaseGeneration",v.LeaseGen-1);
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"terminal proof cannot cross a lease generation");p2.Flags.set("DCP.LeaseGeneration",v.LeaseGen);
	resetProof();a=proofActor(3013);candidate=R.captureActorProof(a,"death");a.Alive=false;p2.Troops.remove(0);v.LeaseGen++;p2.Flags.set("DCP.LeaseGeneration",v.LeaseGen);
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"matching newly advanced native and saved generations still cannot spend an old battle proof");v.LeaseGen--;p2.Flags.set("DCP.LeaseGeneration",v.LeaseGen);
	resetProof();a=proofActor(3011);candidate=R.captureActorProof(a,"death");a.Alive=false;p2.Troops.remove(0);local beforeData=D.Data;D.Data=D.Core.copy(D.Data);
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"terminal proof cannot cross a same-epoch campaign data replacement");D.Data=beforeData;resetProof();
	a=proofActor(3012);candidate=R.captureActorProof(a,"death");beforeData=D.Data;a.getWorldTroop=function(){if(!this.Alive)D.Data=D.Core.copy(D.Data);return this.Troop;};a.Alive=false;p2.Troops.remove(0);
	check(!R.commitActorProof(candidate,"death") && R.Proof["100"].Deaths==0,"campaign data replaced inside a terminal getter is rechecked after that getter");D.Data=beforeData;resetProof();
	R.beginCombat(p2);R.noteActor(p2,"death",false,1001);R.noteActor(p2,"death",false,1001);
	check(R.Proof["100"].Deaths==1,"one native actor cannot be counted twice in a battle");
	R.finishCombat();R.beginCombat(p2);check(R.Proof["100"].Deaths==0,"the next fight cannot reuse an old death or retreat");
	R.noteActor(p2,"retreat",false,2001);R.noteActor(p2,"death",false,2002);p2.Alive=false;
	check(R.resolveLoss(v.UID)=="rebuilding" && v.Humans==1 && v.Phase==L.Rebuilding,"a complete current-fight proof preserves exactly the actual human retreat");
	local waiting=L.canRepresent(D.Data,v,66,siteA);check(!waiting,"a rebuilding survivor cannot immediately take another physical slot");
	local low=R.roster(v,66);check(low!=null && low.Troops.len()==1,"a surviving lower cohort can be materialized without extra men");
	v.HumanMilli=19000;check(R.roster(v,66)==null,"fractional native attrition cannot be rounded into a fresh full actor");v.HumanMilli=20000;
	check(L.nameKey("  THE   Grey Bells  ")==L.nameKey("The Grey Bells"),"generated ASCII identity comparisons normalize case and spacing");
	local road=D.Core.fresh(1,{Schema=1,Rivals=false,RankPay=false},27);L.open(road);check(L.activeCount(road)==15,"disabling authored charters retains the fifteen-company resident target");
	L.tick(road,2,R.places());local located=0;foreach(k,row in road.Living.Residents)if(row.LastPlace>0)located++;
	check(located==15,"production settlement data gives every offscreen company a real initial place");
	local originalPlaces=R.places(),beforeReload=D.Core.copy(road),afterReload=D.Core.copy(road),probeDay=3;
	local chosenBefore=L.choose(road,probeDay,siteA),priorHandleA=sites[0].Tile.ID,priorHandleB=sites[1].Tile.ID;
	sites[0].Tile.ID=837088968;sites[1].Tile.ID=837088800;
	local reloadedPlaces=R.places(),samePlaces=originalPlaces.len()==reloadedPlaces.len();
	for(local i=0;i<originalPlaces.len() && samePlaces;i++)samePlaces=originalPlaces[i].ID==reloadedPlaces[i].ID && originalPlaces[i].X==reloadedPlaces[i].X && originalPlaces[i].Y==reloadedPlaces[i].Y;
	check(samePlaces && chosenBefore!=null && R.placeOf(p)==siteA && L.choose(road,probeDay,siteA)==chosenBefore,"reallocated native tile handles preserve stable company place keys and lease selection");
	L.tick(beforeReload,30,originalPlaces);L.tick(afterReload,30,reloadedPlaces);local sameRoutes=true;
	foreach(k,row in beforeReload.Living.Residents){local other=afterReload.Living.Residents[k];foreach(field in ["LastPlace","AssignFrom","AssignTo","AssignKind","AssignDue","Phase","Treasury","XP"])if(row[field]!=other[field])sameRoutes=false;}
	check(sameRoutes,"reloaded coordinate keys produce the same future assignments and travel rewards");
	check(R.placeKey({SquareCoords={X=0,Y=0}})==1 && R.placeKey({SquareCoords={X=32767,Y=32767}})==1073741824 && R.placeKey({SquareCoords={X=1,Y=0}})!=R.placeKey({SquareCoords={X=0,Y=1}}),"bounded square-coordinate keys reserve zero and distinguish both axes without overflow");
	rejects(function(){R.placeKey({SquareCoords={X=-1,Y=0}});},"negative square-coordinate place keys refuse");
	rejects(function(){R.placeKey({SquareCoords={X=0,Y=32768}});},"out-of-bound square-coordinate place keys refuse");
	sites[0].Tile.ID=priorHandleA;sites[1].Tile.ID=priorHandleB;
	local traveller=null;foreach(k,row in road.Living.Residents)if(row.Phase<L.Destroyed){traveller=row;break;}
	traveller.LastPlace=siteA;traveller.Focus="caravan_guards";traveller.AssignSeq=0;
	local before=traveller.AssignSeq;for(local n=0;n<20 && traveller.AssignTo==traveller.AssignFrom;n++)L.startAssign(road,traveller,3,R.places());
	check(traveller.AssignTo==siteB && traveller.AssignDue>traveller.AssignStart+D.LivingDefs.assignment(traveller.AssignKind).Days-1,"a nonlocal assignment includes travel before its reward boundary");
	check(!L.canRepresent(road,traveller,3,siteA),"a company cannot be leased from a journey before arrival");
	local mixed=D.Core.copy(v);mixed.Charter="";mixed.Focus="disciplined_generalists";mixed.Humans=10;mixed.HumanMilli=330000;mixed.Dogs=0;mixed.DogMilli=0;mixed.Tier=1;
	local planned=R.roster(mixed,200),hasBase=false,hasAdvanced=false;foreach(t in planned.Troops){if(t.Strength==20)hasBase=true;if(t.Strength==35)hasAdvanced=true;}
	check(planned.Troops.len()==10 && planned.HumanMilli<=330000 && hasBase && hasAdvanced,"a trained full cohort materializes real mixed-tier actors inside its saved and native force budgets");
	// A later native hire spends the exact role's actual strength, never a 20-point placeholder.
	v.Phase=L.Working;v.RebuildUntil=null;v.Humans=2;v.HumanMilli=40000;v.Treasury=10000;v.LastDay=66;v.LastPlace=siteA;v.Tier=2;v.XP=220;L.mirror(D.Data,v,true);
	local p3=makeParty(101,sites[0].Tile);::World.EntityManager.Parties.push(p3);local third=R.beginBirth(::World.EntityManager,{});R.noteBirth(p3);
	check(R.adopt(p3,third),"a current surviving identity can take a third safe native slot");R.BirthScope=null;
	local order={m={TargetSettlement=sites[0]},getController=function(){return p3.Controller;}},money=v.Treasury;
	check(R.guardHire(order,p3) && v.Humans==4 && v.HumanMilli==R.measure(p3).HumanMilli && v.HumanMilli==100000 && v.Treasury==money-720,"paid charter replacement keeps exact thirty-strength troops and ledger force aligned");
	local role={Script=D.RivalContent.path("pale_spear"),ID=1,Strength=30,Row=0},beforeHeads=v.Humans,beforeStrength=v.HumanMilli,beforeMoney=v.Treasury;
	p3.FailStrength=true;rejects(function(){R.hireOne(p3,v.UID,role,false);},"a partial native replacement failure stays a failure");
	check(v.Humans==beforeHeads && v.HumanMilli==beforeStrength && v.Treasury==beforeMoney && p3.Troops.len()==beforeHeads,"a provable failed append restores exact cohort, purse and native troop array");
	v.HumanMilli=205000;check(!R.hireOne(p3,v.UID,role,false) && p3.Troops.len()==beforeHeads && v.Treasury==beforeMoney,"the actual thirty-strength recruit cannot fit into eleven remaining force points");v.HumanMilli=beforeStrength;
	// Exercise production CompanyRuntime with the engine's inherited m data.
	local observed=clone oldCompanies;observed.Owners=clone D.CompanyRuntime.Owners;observed.Battle=null;observed.Finishing=null;
	local directM=::World.State.m;directM.PartiesInCombat=[p3];local inheritedM={};inheritedM.setdelegate(directM);::World.State.m=inheritedM;
	observed.capture();check(observed.Battle!=null && observed.Battle.People.len()==1 && observed.Battle.Data==D.Data,"native delegated PartiesInCombat is captured with its exact campaign data owner");::World.State.m=directM;
	observed.Battle.Outcome="victory";local originalData=D.Data;D.Data=D.Core.copy(D.Data);local unchanged=D.Data.Companies.Records[v.UID.tostring()].Score;
	observed.settle();check(D.Data.Companies.Records[v.UID.tostring()].Score==unchanged && !observed.Battle.Settled,"settlement cannot change another same-epoch campaign data object");D.Data=originalData;
	local fakeCompanies=D.CompanyRuntime,keptTroops=clone p3.Troops;D.Data=D.Core.copy(originalData);D.CompanyRuntime=observed;
	D.Companies.publish(D.Data.Companies,66,1000);observed.capture();observed.Battle.Outcome="victory";observed.Finishing=observed.Battle;
	R.beginCombat(p3);for(local i=0;i<p3.Troops.len();i++)R.noteActor(p3,"death",false,8000+i);
	local registry=::World.EntityManager.Parties,registeredAt=registry.find(p3);
	wrap("scripts/entity/world/party","onCombatLost",function(){this.Troops.clear();this.Alive=false;registry.remove(registeredAt);},p3)();
	registry.insert(registeredAt,p3);
	check(observed.Battle.Changes.len()==1 && observed.Battle.Changes[0]==v.UID && D.Data.Companies.Records[v.UID.tostring()].PlayerCredit,"a witnessed living-company annihilation records its exact UID for the early report");
	observed.settle();local published=false;foreach(row in D.Data.Companies.Current.Rows)if(row.UID==v.UID && row.Status=="destroyed")published=true;
	check(published && D.Data.Companies.Current.Early,"the captured living-company death actually reaches the witnessed early public report");
	D.Data=originalData;D.CompanyRuntime=fakeCompanies;p3.Alive=true;p3.Troops.clear();foreach(t in keptTroops)p3.Troops.push(t);directM.PartiesInCombat=[];R.finishCombat();
	local extra=makeParty(102,sites[0].Tile),bad=R.beginBirth(::World.EntityManager,{});R.noteBirth(extra);R.noteBirth(makeParty(103,sites[0].Tile));
	check(!R.adopt(extra,bad) && extra.Troops.len()==8 && !extra.Flags.has("DCP.CompanyUID"),"multiple parties born inside one callback are not guessed to be ordinary quota births");R.BirthScope=null;
	local beforeNative=p3.Troops.len(),combat={ID=1,IsResolved=false,Combatants=clone p3.Troops,Factions=[[p3]]};
	local manager={m={Combats=[combat]}};::World.Combat<-manager;::World.State.m.Combat<-manager;
	local oldTactical="Tactical" in getroottable() ? ::Tactical : null;::Tactical<-{isActive=function(){return false;}};
	check(!("CombatManager" in ::World) && R.currentWorldManager(manager),"world combat uses only the installed World.Combat export and its exact state-owned manager");
	local foreignManager={m={Combats=[combat]}};
	check(R.beginWorldTick(foreignManager,combat)==null,"a foreign manager cannot capture a native world combat");
	::World.State.m.Combat=foreignManager;
	check(R.beginWorldTick(manager,combat)==null,"an export whose state owner has changed cannot capture world combat");::World.State.m.Combat=manager;
	local inheritedCombatM={};inheritedCombatM.setdelegate(::World.State.m);local directCombatM=::World.State.m;::World.State.m=inheritedCombatM;
	check(R.currentWorldManager(manager),"the actual state-owned combat manager can be inherited through native m delegates");::World.State.m=directCombatM;
	// Execute the installed native body, not a second implementation of combat.
	p3.Combat=true;
	local enemy=makeParty(199,sites[0].Tile);enemy.Faction=3;enemy.Troops.clear();
	enemy.Troops.push({ID=1,Strength=1000.0,Party=enemy});
	enemy.isNull<-function(){return false;};p3.isNull<-function(){return false;};
	p3.setCombatID<-function(id){};
	p3.onCombatLost<-function(){this.Alive=false;::DynamicCompanyProfile.LivingRuntime.resolveLoss(v.UID);};
	combat.Factions=[[],[],[p3],[enemy]];combat.Combatants=clone enemy.Troops;
	foreach(t in p3.Troops)combat.Combatants.push(t);combat.Stats<-{Dead=0,Loot=[]};
	::World.FactionManager.isAllied<-function(a,b){return a==b;};
	manager.World<-::World;manager.Math<-{rand=function(a,b){return b;},max=::Math.max};
	manager.Const<-{World={CombatSettings={CombatStrengthMult=1.0}}};
	manager.tick<-::NativeFunctions["scripts/entity/world/combat_manager"].tickCombat.bindenv(manager);
	local positiveScope=R.beginWorldTick(manager,combat),storedTroops=clone p3.Troops,storedStrengths=[];foreach(t in storedTroops){storedStrengths.push(t.Strength);t.Strength=0.0;}p3.Troops.clear();combat.Combatants.clear();
	check(positiveScope!=null && R.worldAnnihilated(v),"the actual export supports exact owned all-zero native world casualty proof");
	::World.Combat=foreignManager;check(!R.worldAnnihilated(v),"a replaced world export invalidates even otherwise complete native casualty proof");::World.Combat=manager;
	::World.State.m.Combat=foreignManager;check(!R.worldAnnihilated(v),"a replaced state manager invalidates an old world casualty proof");::World.State.m.Combat=manager;
	p3.Troops.clear();foreach(i,t in storedTroops){t.Strength=storedStrengths[i];p3.Troops.push(t);}combat.Combatants=clone enemy.Troops;foreach(t in p3.Troops)combat.Combatants.push(t);R.WorldScope=null;
	local loops=0;
	while(v.Phase==L.Physical && loops<8) {
		local scope=R.beginWorldTick(manager,combat);
		check(scope!=null,"exact installed-source world tick retains a positive owned combat context");
		manager.tick(combat);R.WorldScope=null;loops++;
	}
	check(v.Phase==L.Destroyed && combat.Stats.Dead==beforeNative && D.Data.Living.Ended.find("pale_sashes")!=null,"installed native tick removes real strength-zero troops and records exactly one company annihilation");
	local other=null;foreach(k,row in D.Data.Living.Residents)if(row.Charter=="iron_measure")other=row;
	other.Phase=L.Working;other.LastDay=66;other.LastPlace=siteA;L.mirror(D.Data,other,true);
	local p4=makeParty(104,sites[0].Tile);::World.EntityManager.Parties.push(p4);local constructor=R.beginBirth(::World.EntityManager,{});R.noteBirth(p4);constructor.Born[0].Place=0;
	check(R.adopt(p4,constructor),"an unknown constructor tile is harmless when the unique post-birth native settlement offset is proven");R.BirthScope=null;
	p4.Troops.clear();check(!R.sync(p4) && other.Phase==L.Unknown && D.Data.Living.Slots[other.Slot]==other.UID,"a bare empty roster without a native combat context reserves an unknown company instead of inventing a death");
	local missing=other.LastDay;L.tick(D.Data,67,R.places());check(other.LastDay==missing && D.Data.Companies.Records[other.UID.tostring()].MissingDay==missing,"later calendar days never move an unobserved company's missing date");
	local p5=makeParty(105,sites[0].Tile),stale=R.beginBirth(::World.EntityManager,{});R.noteBirth(p5);local currentData=D.Data;D.Data=D.Core.copy(currentData);
	check(!R.adopt(p5,stale) && !p5.Flags.has("DCP.CompanyUID"),"a same-epoch replacement of the campaign data rejects the old native birth scope");D.Data=currentData;R.BirthScope=null;
	local p6=makeParty(106,sites[0].Tile);p6.getPos=function(){return {X=999,Y=999};};local displaced=R.beginBirth(::World.EntityManager,{});R.noteBirth(p6);
	check(R.birthSite(displaced,p6)==null,"an externally displaced quota birth is not teleported back or guessed onto a settlement");R.BirthScope=null;
	// Missing or displaced native bindings reserve the old identity honestly.
	local bindingCase=function() {
		R.reset();::TestDay=66;D.Data=D.Core.fresh(1,{Schema=1,Rivals=false,RankPay=false},17);L.open(D.Data);D.Data.Day=66;D.Data.Living.Cursor=66;
		local row=L.resident(D.Data,D.Data.Living.Slots[0]),party=makeParty(777,sites[0].Tile);party.Troops.clear();
		for(local n=0;n<row.Humans;n++)party.Troops.push({ID=::Const.EntityType.Mercenary,Strength=20.0});
		::World.EntityManager.Parties=[party];L.beginLease(D.Data,row.UID,777,66,siteA);
		party.Flags.set("DCP.CompanyUID",row.UID);party.Flags.set("DCP.LeaseGeneration",row.LeaseGen);D.CompanyRuntime.Owners={};D.CompanyRuntime.Owners[row.UID.tostring()]<-party.Flags;
		D.Core.validate(D.Data);return {Resident=row,Party=party,Generation=row.LeaseGen};
	};
	local missingCase=bindingCase(),accounted={};R.account(accounted);
	check(missingCase.Resident.Phase==L.Physical && missingCase.Resident.PartyID==777 && R.leased(missingCase.Party)==missingCase.Resident.UID,"an exact current live native binding remains physical during reconciliation");
	::World.EntityManager.Parties.clear();::TestDay=67;R.account({});local absent=missingCase.Resident,absentRecord=D.Data.Companies.Records[absent.UID.tostring()];
	check(absent.Phase==L.Unknown && absent.PartyID==0 && absent.LastDay==67 && absentRecord.MissingDay==67 && D.Companies.view(absentRecord).Status=="unknown" && D.Data.Living.Slots[absent.Slot]==absent.UID,"a fully missing native entity becomes a reserved unknown observation without death or a vacant slot");
	L.tick(D.Data,70,R.places());R.account({});check(absent.LastDay==67 && absentRecord.MissingDay==67,"later reconciliation and calendar catch-up preserve the first actual missing date");D.Core.validate(D.Data);
	missingCase=bindingCase();local foreign=makeParty(777,sites[0].Tile);::World.EntityManager.Parties=[foreign];R.account({});
	check(missingCase.Resident.Phase==L.Unknown && !foreign.Flags.has("DCP.CompanyUID") && foreign.Troops.len()==8 && foreign.Alive,"a reused native ID reserves the old company and leaves the foreign party untouched");D.Core.validate(D.Data);
	missingCase=bindingCase();D.CompanyRuntime.Owners[missingCase.Resident.UID.tostring()]=newFlags();R.account({});
	check(missingCase.Resident.Phase==L.Unknown && missingCase.Party.Alive && missingCase.Party.Flags.get("DCP.LeaseGeneration")==missingCase.Generation,"a displaced exact native owner becomes unknown without changing that party");D.Core.validate(D.Data);
	missingCase=bindingCase();missingCase.Party.Flags.set("DCP.LeaseGeneration",missingCase.Generation-1);R.account({});
	check(missingCase.Resident.Phase==L.Unknown && missingCase.Party.Flags.get("DCP.LeaseGeneration")==missingCase.Generation-1 && missingCase.Party.Alive,"a stale native lease generation is unresolved rather than silently kept in service");D.Core.validate(D.Data);
	missingCase=bindingCase();R.beginCombat(missingCase.Party);for(local n=0;n<missingCase.Party.Troops.len();n++)R.noteActor(missingCase.Party,"death",false,9000+n);missingCase.Party.Troops.clear();missingCase.Party.Alive=false;R.account({});
	check(missingCase.Resident.Phase==L.Destroyed && missingCase.Resident.FateDay==66 && D.Data.Living.Slots[missingCase.Resident.Slot]==0,"an exact owned dead party still consumes its genuine complete casualty proof");D.Core.validate(D.Data);
	// The 33rd native ending prunes an old archive immediately, not next day.
	R.reset();::TestDay=66;D.Data=D.Core.fresh(1,{Schema=1,Rivals=false,RankPay=false},17);L.open(D.Data);D.Data.Day=66;D.Data.Living.Cursor=66;
	local oldest=D.Data.Living.Slots[0];
	for(local n=0;n<32;n++) {
		L.finish(D.Data,L.resident(D.Data,D.Data.Living.Slots[0]),66,false,1);
		local replacement=L.create(D.Data,0,66,"disciplined_generalists","","Archive native fixture "+n,"banner_02");
		if(replacement==null)throw "archive native fixture admission";D.Data.Living.SlotFree[0]=null;
	}
	local retained=L.resident(D.Data,D.Data.Living.Slots[0]),ending=L.resident(D.Data,D.Data.Living.Slots[1]);
	local retainedParty=makeParty(889,sites[0].Tile),endingParty=makeParty(888,sites[0].Tile);
	D.CompanyRuntime=clone oldCompanies;D.CompanyRuntime.Owners={};D.CompanyRuntime.Battle=null;D.CompanyRuntime.Finishing=null;
	::World.EntityManager.Parties=[retainedParty,endingParty];
	foreach(pair in [[retained,retainedParty],[ending,endingParty]]) {
		local row=pair[0],party=pair[1];party.Troops.clear();for(local n=0;n<row.Humans;n++)party.Troops.push({ID=::Const.EntityType.Mercenary,Strength=20.0});
		L.beginLease(D.Data,row.UID,party.ID,66,siteA);party.Flags.set("DCP.CompanyUID",row.UID);party.Flags.set("DCP.LeaseGeneration",row.LeaseGen);D.CompanyRuntime.Owners[row.UID.tostring()]<-party.Flags;
	}
	D.CompanyRuntime.Owners[oldest.tostring()]<-newFlags();D.Core.validate(D.Data);
	R.beginCombat(endingParty);for(local n=0;n<endingParty.Troops.len();n++)R.noteActor(endingParty,"death",false,10000+n);endingParty.Troops.clear();endingParty.Alive=false;
	D.CompanyRuntime.lost(endingParty,D.Epoch,::World.Flags,endingParty.Flags,ending.UID);
	local closed=0;foreach(k,row in D.Data.Companies.Records)if(row.Status!="active")closed++;
	check(closed==32 && !(oldest.tostring() in D.Data.Companies.Records) && L.resident(D.Data,oldest)==null,"the 33rd exact native loss keeps the archive cap and immediately removes only its pruned resident join");
	check(D.Data.Living.Slots[0]==retained.UID && R.leased(retainedParty)==retained.UID && D.CompanyRuntime.Owners[retained.UID.tostring()]==retainedParty.Flags && !(oldest.tostring() in D.CompanyRuntime.Owners),"archive cleanup preserves the current replacement slot and exact live native owner");
	check(ending.Phase==L.Destroyed && D.Data.Living.Slots[1]==0 && !D.Data.Companies.Records[ending.UID.tostring()].PlayerCredit,"the newly proven native ending remains terminal without invented player credit");
	D.Core.validate(D.Data);check(!L.tick(D.Data,66,R.places()),"same-day calendar is already settled after a native archive prune");D.Core.validate(D.Data);
	// A native or external ending shares the archive with Living residents.
	// It must repair the evicted join even though Living.finish never runs.
	local mixedArchive=function(owner) {
		R.reset();::TestDay=66;D.Data=D.Core.fresh(1,{Schema=1,Rivals=false,RankPay=false},17);L.open(D.Data);D.Data.Day=66;D.Data.Living.Cursor=66;
		local oldest=D.Data.Living.Slots[0];
		for(local n=0;n<32;n++) {
			L.finish(D.Data,L.resident(D.Data,D.Data.Living.Slots[0]),66,false,1);
			if(L.create(D.Data,0,66,"disciplined_generalists","","Mixed archive fixture "+n,"banner_02")==null)throw "mixed archive fixture admission";
			D.Data.Living.SlotFree[0]=null;
		}
		local resident=L.resident(D.Data,D.Data.Living.Slots[0]),live=makeParty(890,sites[0].Tile),ended=makeParty(891,sites[1].Tile);
		D.CompanyRuntime=clone oldCompanies;D.CompanyRuntime.Owners={};D.CompanyRuntime.Battle=null;D.CompanyRuntime.Finishing=null;
		::World.EntityManager.Parties=[live,ended];live.Troops.clear();for(local n=0;n<resident.Humans;n++)live.Troops.push({ID=::Const.EntityType.Mercenary,Strength=20.0});
		L.beginLease(D.Data,resident.UID,live.ID,66,siteA);live.Flags.set("DCP.CompanyUID",resident.UID);live.Flags.set("DCP.LeaseGeneration",resident.LeaseGen);D.CompanyRuntime.Owners[resident.UID.tostring()]<-live.Flags;
		local uid=D.Companies.register(D.Data.Companies,owner,owner=="native" ? "native" : "addon",ended.ID,"Mixed owner ending","banner_03",66,1000,owner=="native" ? null : "mixed_ending");
		if(uid==null)throw "mixed owner admission";ended.Flags.set("DCP.CompanyUID",uid);D.CompanyRuntime.Owners[uid.tostring()]<-ended.Flags;D.CompanyRuntime.Owners[oldest.tostring()]<-newFlags();
		D.Core.validate(D.Data);ended.Alive=false;D.CompanyRuntime.lost(ended,D.Epoch,::World.Flags,ended.Flags,uid);
		local closed=0;foreach(k,row in D.Data.Companies.Records)if(row.Status!="active")closed++;
		check(closed==32 && !(oldest.tostring() in D.Data.Companies.Records) && L.resident(D.Data,oldest)==null,"a "+owner+" ending immediately removes only its pruned Living archive join");
		check(D.Data.Living.Slots[0]==resident.UID && R.leased(live)==resident.UID && D.CompanyRuntime.Owners[resident.UID.tostring()]==live.Flags && !(oldest.tostring() in D.CompanyRuntime.Owners),"a "+owner+" ending preserves the replacement slot and exact live owner");
		check(D.Data.Companies.Records[uid.tostring()].Status=="destroyed" && !D.Data.Companies.Records[uid.tostring()].PlayerCredit,"a "+owner+" ending gains no invented player credit");
		D.Core.validate(D.Data);check(!L.tick(D.Data,66,R.places()),"a "+owner+" ending permits strict same-day save without another calendar step");D.Core.validate(D.Data);
	};
	mixedArchive("native");mixedArchive("archive_provider");
	// Detached plain registries cannot cause cleanup in the current campaign.
	local detached=D.Core.copy(D.Data),currentResidents=D.Data.Living.Residents.len(),currentUID=D.Data.Living.Slots[0];
	local detachedUID=D.Companies.register(detached.Companies,"native","native",892,"Detached ending","banner_03",66,1000);
	check(detachedUID!=null && D.Companies.close(detached.Companies,detachedUID,66,true),"a detached shared archive can be pruned independently");
	check(D.Data.Living.Residents.len()==currentResidents && D.Data.Living.Slots[0]==currentUID && R.leased(::World.EntityManager.Parties[0])==currentUID,"detached archive pruning never edits the current resident joins or native lease");D.Core.validate(D.Data);
	// Native mercenary slots contain parties, not a count of surviving humans.
	// Execute the registered victory/employment wrappers and the installed reader.
	local dogSurvivors=function() {
	::TestDay=50;D.Data=D.Core.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);L.open(D.Data);D.Data.Day=50;D.Data.Living.Cursor=50;
	D.CompanyRuntime={Owners={},Battle=null,Finishing=null,live=function(p){return p!=null && p.isAlive() && ::World.getEntityByID(p.getID())==p;},observe=function(p,r){}};R.reset();
	local dogCompany=null;foreach(k,row in D.Data.Living.Residents){row.LastDay=50;if(row.Charter=="cinder_hounds")dogCompany=row;else L.markUnknown(D.Data,row.UID,50);}
	dogCompany.Phase=L.Working;dogCompany.LastPlace=siteA;dogCompany.Humans=2;dogCompany.HumanMilli=40000;dogCompany.Dogs=2;dogCompany.DogMilli=10000;dogCompany.Treasury=0;L.mirror(D.Data,dogCompany,true);
	local dogParty=makeParty(901,sites[0].Tile);::World.EntityManager.Parties=[dogParty];
	::World.EntityManager.m<-{Mercenaries=::World.EntityManager.Parties};
	::World.EntityManager.getMercenaries=::NativeFunctions["scripts/entity/world/entity_manager"].getMercenaries.bindenv(::World.EntityManager);
	local dogBirth=R.beginBirth(::World.EntityManager,{});R.noteBirth(dogParty);
	check(R.adopt(dogParty,dogBirth),"dog-survivor fixture starts with one exact native quota lease");R.BirthScope=null;
	R.beginCombat(dogParty);R.noteActor(dogParty,"death",false,9101);R.noteActor(dogParty,"death",false,9102);
	local survivingDog=dogParty.Troops[2];survivingDog.Strength=2.75;dogParty.Troops.clear();dogParty.Troops.push(survivingDog);
	dogParty.Loot.Money=17;dogParty.Inventory.clear();dogParty.Inventory.push("supplies/dried_fruits_item");
	wrap("scripts/entity/world/party","onCombatWon",::NativeFunctions["scripts/entity/world/party"].onCombatWon,dogParty)();
	check(!("901" in R.Proof) && ::World.EntityManager.getMercenaries().find(dogParty)!=null,"native victory clears old proof but a surviving wardog still occupies its native party slot");
	R.account({});
	check(R.leased(dogParty)==dogCompany.UID && dogCompany.Phase==L.Physical && dogCompany.PartyID==901,"an alive dog-only company remains leased after the ordinary account scan");
	check(dogCompany.Humans==0 && dogCompany.HumanMilli==0 && dogCompany.Dogs==1 && dogCompany.DogMilli==2750,"dog-only accounting preserves exact fractional survivor strength without inventing human survivors");
	D.Core.validate(D.Data);local dogSave=::flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(D.Data),dogSave);
	local loadedDogData=D.Persistence.read(dogSave),loadedDog=L.resident(loadedDogData,dogCompany.UID);
	check(loadedDog.Phase==L.Physical && loadedDog.Humans==0 && loadedDog.Dogs==1 && loadedDog.DogMilli==2750,"strict MSU save roundtrip admits the exact nonempty dog-only lease");
	D.Data=loadedDogData;dogCompany=loadedDog;D.CompanyRuntime.Owners.clear();D.CompanyRuntime.reacquire<-oldCompanies.reacquire;D.CompanyRuntime.reacquire();R.account({});
	check(R.leased(dogParty)==dogCompany.UID && D.CompanyRuntime.Owners[dogCompany.UID.tostring()]==dogParty.Flags && dogCompany.DogMilli==2750,"same-build reload reacquires only the exact native dog-only party and its generation");
	local livingDogState=D.Core.copy(D.Data),dogUID=dogCompany.UID;
	foreach(terminal in ["death","retreat","missing-proof"]) {
		D.Data=D.Core.copy(livingDogState);dogCompany=L.resident(D.Data,dogUID);dogParty.Alive=true;dogParty.Troops.clear();dogParty.Troops.push(survivingDog);R.reset();R.beginCombat(dogParty);
		if(terminal!="missing-proof")R.noteActor(dogParty,terminal,true,9201);
		dogParty.Troops.clear();dogParty.Alive=false;R.account({});
		check(dogCompany.Phase==(terminal=="death" ? L.Destroyed : L.Unknown) && (dogCompany.FateDay!=null)==(terminal=="death"),"dog-only terminal "+terminal+" uses only complete positive casualty proof; missing proof or retreat stays Unknown");D.Core.validate(D.Data);
	}
	D.Data=D.Core.copy(livingDogState);dogCompany=L.resident(D.Data,dogUID);dogParty.Alive=true;dogParty.Troops.clear();dogParty.Troops.push(survivingDog);R.reset();
	local emptyLease=D.Core.copy(D.Data),emptyResident=L.resident(emptyLease,dogCompany.UID);emptyResident.Dogs=0;emptyResident.DogMilli=0;
	rejects(function(){D.Core.validate(emptyLease);},"a truly empty physical lease remains invalid");
	::TestDay=58;D.Data.Day=58;local noHumanMoney=dogCompany.Treasury,oldAssign=dogCompany.AssignSeq;
	local dogRetired=R.retire(dogParty);
	check(!dogRetired && dogParty.Alive && R.leased(dogParty)==dogCompany.UID,"safe rotation waits for paid human recruitment rather than moving dogs into abstract human jobs");
	local hireOrder={m={TargetSettlement=sites[0]},getController=function(){return dogParty.Controller;}};
	local hire=wrap("scripts/ai/world/orders/mercenary_order","onExecute",function(p,changed){throw "leased employment must not execute native free troop replacement";},hireOrder);
	check(hire(dogParty,false) && dogParty.Troops.len()==1 && dogParty.Troops[0]==survivingDog && dogCompany.Treasury==noHumanMoney,"an unfunded native employment pass preserves the same surviving dog and adds no free recruits");
	check(R.leased(dogParty)==dogCompany.UID && dogCompany.AssignSeq==oldAssign && dogCompany.Phase==L.Physical,"a broke dog-only party remains owned and receives no fabricated abstract assignment");
	dogCompany.Treasury=1000;local paidBefore=dogCompany.Treasury;
	check(hire(dogParty,false) && dogParty.Troops.len()==3 && dogParty.Troops[0]==survivingDog && dogCompany.Humans==2 && dogCompany.HumanMilli==40000 && dogCompany.DogMilli==2750 && dogCompany.Treasury==paidBefore-400,"funded native employment buys two real human troops and preserves the wounded dog exactly");
	check(R.retire(dogParty) && !dogParty.Alive && dogCompany.Phase==L.Rebuilding && dogCompany.PartyID==0,"normal safe service rotation resumes once paid human survivors exist");
	check(dogCompany.Humans==2 && dogCompany.Dogs==1 && dogCompany.DogMilli==2750 && dogCompany.Loot.Money==17 && dogCompany.Loot.Inventory[0]=="supplies/dried_fruits_item","retirement preserves the rebuilt cohort and exact native carried loot");D.Core.validate(D.Data);
	::TestDay=66;D.Data.Day=66;dogCompany.LastDay=66;dogCompany.RebuildUntil=65;
	// A later quota birth still refuses to round the injured dog up for free.
	local freshDogParty=makeParty(902,sites[0].Tile);::World.EntityManager.Parties.push(freshDogParty);local laterBirth=R.beginBirth(::World.EntityManager,{});R.noteBirth(freshDogParty);
	check(!R.adopt(freshDogParty,laterBirth) && dogCompany.PartyID==0 && dogCompany.DogMilli==2750,"a fresh physical slot cannot heal the fractional dog survivor for free");R.BirthScope=null;
	dogCompany.Treasury=120;L.spend(dogCompany,66);
	check(dogCompany.DogMilli==5000 && dogCompany.Treasury==105 && dogCompany.Humans==2 && dogCompany.Dogs==1,"the existing paid rebuilding budget restores only the affordable dog strength before representation");
	local fundedBirth=R.beginBirth(::World.EntityManager,{});R.noteBirth(freshDogParty);
	check(R.adopt(freshDogParty,fundedBirth) && R.leased(freshDogParty)==dogCompany.UID,"a representable rebuilt cohort can use a later native quota birth");R.BirthScope=null;
	freshDogParty.Troops.clear();R.account({});
	check(dogCompany.Phase==L.Unknown && dogCompany.PartyID==0 && dogCompany.FateDay==null && D.Data.Living.Ended.find("cinder_hounds")==null,"zero troops without positive terminal native proof still reserve Unknown rather than inventing destruction");
	D.Core.validate(D.Data);
	};dogSurvivors();
	dofile(root+"/tests/captains_native090.nut")({D=D,Check=check,Rejects=rejects,Wrap=wrap,MakeParty=makeParty,Sites=sites,Place=siteA,Player=player,CompanyRuntime=oldCompanies,Runtime=oldRuntime});
	if(oldTactical==null)delete ::Tactical;else ::Tactical=oldTactical;
	D.Data=oldData;D.Runtime=oldRuntime;D.CompanyRuntime=oldCompanies;D.Ready=oldReady;D.Loading=oldLoading;D.Epoch=oldEpoch;::World=oldWorld;::Const=oldConst;::TestDay=oldDay;
	if(oldWeak==null)delete ::WeakTableRef;else ::WeakTableRef=oldWeak;R.reset();
};
