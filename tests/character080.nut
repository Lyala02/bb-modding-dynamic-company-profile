// Production Character rules/wrappers and installed native getters/MSU codec.
// Host objects below are declared fixtures, never native gameplay acceptance.
return function(root,check,rejects,wrap) {
	local D=::DynamicCompanyProfile,C=D.Core,H=D.Character,R=D.CharacterRuntime;
	local old={Data=D.Data,Ready=D.Ready,Loading=D.Loading,Epoch=D.Epoch,World=::World,Tactical=::Tactical,Const=::Const,
		Day=::TestDay,Battle=D.Runtime.Battle,Fatal=D.Runtime.FatalContext,Owners=D.Runtime.MemberOwners,CharacterBattle=R.Battle};
	local hadSerde="Serialization" in ::MSU,oldSerde=hadSerde ? ::MSU.Serialization : null;
	::MSU.Serialization <- hadSerde ? clone oldSerde : {};
	::MSU.Serialization.IsLoading <- false;::MSU.Serialization.IsSaving <- false;
	local fresh=function(day=40) {local data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});data.Day=day;data.NextBattle=32;return data;};
	local hostile=function(family,xp=10,summon=false){return {Family=family,XP=xp,Summon=summon};};
	local facts=function(token,day,outcome="defeat",hostiles=null,deaths=1) {
		return {Token=token,Day=day,Arena=false,Outcome=outcome,Deaths=deaths,Regular=true,
			Hostiles=hostiles==null ? [hostile("undead"),hostile("undead"),hostile("undead")] : hostiles,Kills=[]};
	};
	foreach(mode in ["time","victories"]) {
		local data=fresh();H.recordBattle(data,facts(1,40));data.Day=41;H.recordBattle(data,facts(2,41));
		check(data.Character.Fear!=null,"Character two costly routs form fear "+mode);
		if(mode=="time"){data.Day=55;H.onDay(data);}else {
			data.Day=42;H.recordBattle(data,facts(3,42,"victory",null,0));data.Day=43;H.recordBattle(data,facts(4,43,"victory",null,0));
		}
		local c=data.Character,until=data.Day+14,ended=data.Day;
		check(c.Fear==null && c.ImmuneUntil==until && c.LastFear.Reason==mode && c.LastFear.End==ended,"Character fixed recovery date/immunity "+mode);
		C.validate(data);
		local saveFlags=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(data),saveFlags);local loaded=D.Persistence.read(saveFlags);
		check(loaded.Character.ImmuneUntil==until && loaded.Character.LastFear.End==ended,"Character actual MSU roundtrip during future immunity "+mode);
		local count=data.History.len();data.Day=until+20;H.onDay(data);C.validate(data);
		local found=false;foreach(row in H.present(data).Rows)if(row.ID=="fear_recovered")found=row.Status=="recovered" && row.Since==41 && row.Until==ended;
		check(found && data.History.len()==count,"Character recovered episode persists after immunity without repeated history "+mode);
		local bad=C.copy(data);bad.Character.ImmuneUntil++;
		rejects(function(){H.validate(bad);},"Character rejects moved immunity "+mode);
		bad=C.copy(data);bad.Character.LastFear.End=data.Day+1;
		rejects(function(){H.validate(bad);},"Character rejects future recovery date "+mode);
	}
	local mixed=[hostile("undead")];for(local i=0;i<9;i++)mixed.push(hostile(null));
	local data=fresh();H.recordBattle(data,facts(1,40,"defeat",mixed));data.Day=41;H.recordBattle(data,facts(2,41,"defeat",mixed));
	check(data.Character.Fear==null && H.majority(mixed)==null,"Character unsupported enemies remain in majority denominator");
	check(H.majority([hostile("undead"),hostile(null)])==null,"Character half is not a strict majority");
	check(H.majority([hostile("undead"),hostile(null,0),hostile(null,10,true)])=="undead","Character only original eligible hostiles form denominator");
	check(H.majority([hostile("undead"),hostile("undead"),hostile(null)])=="undead","Character genuine majority remains supported");
	local memory=fresh();H.recordBattle(memory,facts(1,40));
	for(local token=2;token<=7;token++){memory.Day=39+token;H.recordBattle(memory,facts(token,memory.Day,"victory",mixed,0));}
	memory.Day=47;H.recordBattle(memory,facts(8,47));
	check(memory.Character.Fear==null && memory.Character.Recent.undead.len()==6,"Character intervening mixed encounters evict an old family rout");
	local fingerprint=function(value){local packed=D.CompactCodec.pack(value),text="";foreach(chunk in packed.Chunks)text+=chunk;return text;};
	local far=fresh(C.Max-28);H.recordBattle(far,facts(1,far.Day));H.recordBattle(far,facts(2,far.Day));
	check(far.Character.Fear.Expiry==C.Max-14,"Character last complete fixed-duration calendar episode is admitted");
	far.Day=C.Max-14;H.onDay(far);C.validate(far);
	check(far.Character.ImmuneUntil==C.Max,"Character final representable immunity date does not overflow");
	local beyond=fresh(C.Max-27);H.recordBattle(beyond,facts(1,beyond.Day));local before=fingerprint(beyond);
	rejects(function(){H.recordBattle(beyond,facts(2,beyond.Day));},"Character refuses unrepresentable fixed fear/immunity dates");
	check(fingerprint(beyond)==before,"Character date refusal spends no battle token and changes no history or trait");
	local boundary=fresh(100);boundary.NextUID=30;
	for(local uid=1;uid<=19;uid++)H.noteDeath(boundary,uid,100,1,false);
	check(boundary.Character.Blood==null,"Character nineteenth early direct death does not grant scar");
	H.noteDeath(boundary,20,100,1,false);check(boundary.Character.Blood==100,"Character twentieth day-100 death grants scar");
	boundary.Day=101;check(!H.noteDeath(boundary,21,101,2,false),"Character day-101 fatality cannot grant or add to early scar");
	local closed=fresh(101),closedRow=null;foreach(row in H.present(closed).Rows)if(row.ID=="blood_price")closedRow=row;
	check(closedRow!=null && closedRow.Detail.find("window has closed")!=null,"Character unearned expired scar window has honest copy");
	local roster=[],assets={m={DailyWageMult=1.17}},state={};
	::World <- {Flags=flags(),State=state,Assets=assets,getPlayerRoster=function(){return {getAll=function(){return roster;}};},getTime=function(){return {Days=::TestDay};}};
	::Tactical <- {State={m={StrategicProperties={IsArenaMode=false}}},isActive=function(){return true;}};
	::Const <- {EntityType={Zombie=1,Wardog=2,Bandit=3},FatalityType={None=0,Unconscious=7}};
	local nameID=10,declared={};
	foreach(group in [D.LivingDefs.Orcs,D.LivingDefs.Undead,D.LivingDefs.Beasts,D.LivingDefs.ExcludedTypes])foreach(name in group) {
		check(!(name in declared),"Character finite families and explicit exclusions do not overlap "+name);declared[name]<-true;
		if(!(name in ::Const.EntityType))::Const.EntityType[name]<-nameID++;
	}
	foreach(pair in [["SkeletonLight","undead"],["SkeletonMedium","undead"],["SkeletonHeavy","undead"],["SkeletonPriest","undead"],
		["SkeletonBoss","undead"],["Ghost","undead"],["Vampire","undead"],["Ghoul","beasts"],["Spider","beasts"],["Necromancer",null],["Wardog",null],["ArmoredWardog",null]])
		check(D.LivingDefs.familyOf(D.LivingDefs.typeName(::Const.EntityType[pair[0]]))==pair[1],"Character explicit native family mapping "+pair[0]);
	// Native enemies expose inherited getXPValue/isResurrected; getXP is player-only.
	local actorParent={getXPValue=::NativeFunctions["scripts/entity/tactical/actor"].getXPValue,isResurrected=::NativeFunctions["scripts/entity/tactical/actor"].isResurrected};
	local actor=function(id,type=1,allied=false,xp=100) {
		local result={ID=id,Type=type,Ally=allied,Alive=true,Dying=false,Player=false,Guest=false,Flags=flags(),m={XP=xp,IsResurrected=false,WorldTroop=null},
			getID=function(){return this.ID;},getType=function(){return this.Type;},getFlags=function(){return this.Flags;},
			isAlive=function(){return this.Alive;},isDying=function(){return this.Dying;},isPlayerControlled=function(){return this.Player;},
			isAlliedWithPlayer=function(){return this.Ally;}};
		result.setdelegate(actorParent);return result;
	};
	local kill=function(victim,killer) {
		return wrap("scripts/entity/tactical/actor","kill",function(killer,skill,fatality,silent){
			if(!this.isAlive())return;
			this.Alive=false;this.Dying=true;
			if(this.m.WorldTroop!=null){local troop=this.m.WorldTroop,rows=troop.Party.getTroops(),index=rows.find(troop);if(index!=null)rows.remove(index);}
		},victim)(killer,null,0,true);
	};
	local bro=actor(99,0);bro.Player=true;bro.isGuest<-function(){return this.Guest;};roster=[bro];
	D.Data=fresh();D.Ready=true;D.Loading=false;D.Epoch++;::TestDay=40;
	local wolf=actor(502,::Const.EntityType.Direwolf,false,200),wrong={getXP=function(){return 200;}};
	check(!("getXP" in wolf) && !("getXPValue" in wolf) && wolf.getXPValue()==200 && R.positiveXP(wolf)==200,"Character actual inherited enemy getXPValue admits native wolf200XP without player getXP alias");
	local wrongReading=0;try {wrongReading=wolf.getXP();}catch(e){}
	check(wrongReading==0 && R.positiveXP(wolf)==200,"Character old player-only getter reproduces zero eligibility while correct native getter reads200");
	check(R.positiveXP(wrong)==0,"Character wrong player-only getXP interface cannot substitute for native enemy getXPValue");
	D.Data=fresh();R.begin(1);R.hostile(wolf);
	check(R.Battle.Hostiles.len()==1 && R.Battle.Hostiles[0].Family=="beasts" && R.Battle.Hostiles[0].XP==200 && !R.Battle.Hostiles[0].Summon,"Character actual original hostile metadata retains native wolf family and XP");
	kill(wolf,bro);R.commit(D.Data,"victory",false);check(D.Data.Character.Beasts.Kills==1,"Character native-interface original wolf death earns one real observer credit");
	foreach(xp in [0,0.5,150.0,100000.0,100000.5,-1.0]) {
		local enemy=actor(500,1,false,xp);
		check((R.positiveXP(enemy)>0)==(xp>0 && xp<=100000),"Character positive finite integer/float native XP eligibility "+xp);
	}
	local champion=actor(501);champion.m<-{XP=125,Skills={add=function(skill){}},IsMiniboss=false,IsGeneratingKillName=true,IsResurrected=false,WorldTroop=null};
	champion.Const<-{DLC={Wildmen=true}};champion.new<-function(path){return path;};
	::NativeFunctions["scripts/entity/tactical/actor"].makeMiniboss.call(champion);
	D.Data=fresh();R.begin(1);R.hostile(champion);kill(champion,bro);R.commit(D.Data,"victory",false);
	check(typeof champion.m.XP=="float" && champion.m.XP==187.5 && D.Data.Character.Undead.Kills==1,"Character actual native makeMiniboss float XP is eligible without changing XP");
	// Execute both actual resurrection bodies through the inherited actor contract.
	local risen=actor(503);risen.m.BaseProperties<-{Armor=[0,0]};risen.m.Name<-"";risen.m.Description<-"";risen.m.Hitpoints<-80;
	risen.Math<-{floor=floor};risen.setFaction<-function(f){};risen.getItems<-function(){return {clear=function(){}};};
	risen.getHitpointsMax<-function(){return 80;};risen.onUpdateInjuryLayer<-function(){};risen.pickupMeleeWeaponAndShield<-function(t){};
	risen.getTile<-function(){return {hasNextTile=function(i){return false;}};};risen.getSkills<-function(){return {update=function(){}};};
	risen.actor<-{onResurrected=::NativeFunctions["scripts/entity/tactical/actor"].onResurrected.bindenv(risen)};
	local info={IsPlayer=false,Custom=null,Faction=3,Items={transferTo=function(items){}},Name="",Description="",Hitpoints=0.5,Armor=[0,0]};
	::NativeFunctions["scripts/entity/tactical/enemies/zombie"].onResurrected.call(risen,info);
	check(!("isResurrected" in risen) && risen.isResurrected() && risen.getXPValue()==12.5 && !risen.Flags.has("IsRaised") && !risen.Flags.has("Summoned"),"Character actual native resurrection sets inherited getter and preserves positive fractional enemy XP without invented flags");
	D.Data=fresh();R.begin(1);R.hostile(risen);local raisedOriginal=R.Battle.Hostiles[0];kill(risen,bro);R.commit(D.Data,"victory",false);
	check(raisedOriginal.Summon && D.Data.Character.Undead.Kills==0,"Character native inherited resurrected actor is excluded from original-force and kill qualification");
	foreach(mode in ["deep-resurrected","inherited-summoned"]){
		local victim=actor(504),middle={};middle.setdelegate(actorParent);victim.setdelegate(middle);
		if(mode=="deep-resurrected")victim.m.IsResurrected=true;else middle.isSummoned<-function(){return true;};
		D.Data=fresh();R.begin(1);R.hostile(victim);kill(victim,bro);R.commit(D.Data,"victory",false);
		check(R.summoned(victim) && D.Data.Character.Undead.Kills==0,"Character callable inherited qualification getter excludes "+mode);
	}
	foreach(mode in ["genuine","duplicate","ally","converted","unseen","raised","post-raised","impostor","guest","zero-xp","summoned","dead"]){
		local earned=fresh();D.Data=earned;R.begin(1);local victim=actor(1,1,mode=="ally",mode=="zero-xp" ? 0 : 100);
		if(mode=="raised")victim.m.IsResurrected=true;
		if(mode=="summoned")victim.Flags.set("Summoned",true);
		if(mode!="unseen")R.hostile(victim);
		if(mode=="converted")victim.Ally=true;
		if(mode=="post-raised")victim.m.IsResurrected=true;
		if(mode=="dead")victim.Alive=false;
		if(mode=="impostor")victim=actor(1);
		bro.Guest=mode=="guest";kill(victim,bro);if(mode=="duplicate")kill(victim,bro);
		R.commit(earned,"withdrawal",false);
		local expected=mode=="genuine" || mode=="duplicate" ? 1 : 0;
		check(earned.Character.Undead.Kills==expected,"Character original hostile credited exactly once "+mode);
	}
	bro.Guest=false;
	D.Data=fresh();R.begin(1);local crowded=[];
	for(local i=0;i<65;i++){local enemy=actor(1000+i);crowded.push(enemy);R.hostile(enemy);kill(enemy,bro);}
	local limited=R.Battle;check(limited.Hostiles.len()==64 && limited.Original.len()==64 && limited.Kills.len()==64 && limited.Overflow,"Character native observer memory stays bounded in oversized battle");
	check(!R.commit(D.Data,"victory",false) && D.Data.Character.Undead.Kills==0,"Character oversized battle refuses partial family credit without throwing through native settlement");
	foreach(change in ["data","epoch","flags"]){
		D.Data=fresh();R.begin(1);local victim=actor(7);R.hostile(victim);local prior=R.Battle;
		victim.getID=function(){
			if(change=="data"){D.Data=fresh();}else if(change=="epoch"){D.Epoch++;}else{::World.Flags=flags();}
			return 7;
		};
		kill(victim,bro);
		check(prior.Kills.len()==0 && !R.commit(D.Data,"victory",false),"Character stale battle owner cannot credit kill "+change);
	}
	// The observed original actor must make a successful native terminal transition.
	foreach(mode in ["completed","no-world-troop","stale-dead","stale-troop","noop","no-removal","alive-removed","throws-before","throws-after","data","epoch","flags","battle","troop-swap","reentrant","duplicate"]) {
		D.Data=fresh();D.Ready=true;D.Loading=false;R.begin(1);
		local victim=actor(700),party={Troops=[],getTroops=function(){return this.Troops;}},troop={Party=party};
		victim.m.WorldTroop=mode=="no-world-troop" ? null : troop;party.Troops.push(troop);R.hostile(victim);
		local prior=R.Battle,calls=0,entry=null;
		if(mode=="stale-dead")victim.Alive=false;
		if(mode=="stale-troop")party.Troops.clear();
		entry=wrap("scripts/entity/tactical/actor","kill",function(killer,skill,fatality,silent){
			calls++;if(!this.isAlive() || mode=="noop")return 91;
			if(mode=="throws-before")throw "fixture native failure";
			if(mode=="reentrant" && calls==1)entry(killer,skill,fatality,silent);
			this.Alive=mode=="alive-removed";this.Dying=true;
			if(mode!="no-removal")party.Troops.clear();
			if(mode=="troop-swap")this.m.WorldTroop={Party=party};
			if(mode=="data")D.Data=C.copy(D.Data);
			if(mode=="epoch")D.Epoch++;
			if(mode=="flags")::World.Flags=flags();
			if(mode=="battle")R.begin(2);
			if(mode=="throws-after")throw "fixture native failure after removal";
			return 91;
		},victim);
		if(mode=="throws-before" || mode=="throws-after")rejects(function(){entry(bro,null,0,true);},"Character original kill exception remains visible "+mode);
		else check(entry(bro,null,0,true)==91,"Character original kill return value preserved "+mode);
		if(mode=="duplicate")entry(bro,null,0,true);
		local expected=["completed","no-world-troop","duplicate"].find(mode)!=null ? 1 : 0;
		check(prior.Kills.len()==expected && prior.Pending.len()==0,"Character proof commits only a completed unambiguous current-owner death "+mode);
	}
	// Execute actual installed kill/retreat bodies on a minimal declared native host.
	// Rendering and campaign settlement remain native-game acceptance work.
	foreach(mode in ["kill","retreat","stale-kill"]) {
		D.Data=fresh();D.Ready=true;D.Loading=false;R.begin(1);
		local victim=actor(710),party={Troops=[],isNull=function(){return false;},getTroops=function(){return this.Troops;},removeTroop=function(t){local i=this.Troops.find(t);if(i!=null)this.Troops.remove(i);}},troop={Party=party};
		party.Troops.push(troop);victim.m={XP=100,IsResurrected=false,WorldTroop=troop,IsAlive=mode!="stale-kill",IsDying=false,IsMiniboss=false,IsTurnDone=false,Items=null,Skills={onDeath=function(f){}}};
		victim.isAlive=function(){return this.m.IsAlive;};victim.isDying=function(){return this.m.IsDying;};
		victim.Const<-{FatalityType={None=0},Tactical={CombatResult={EnemyDestroyed=1,EnemyRetreated=2}}};
		victim.Tactical<-{State={isScenarioMode=function(){return true;},isFleeing=function(){return true;},isAutoRetreat=function(){return false;}},Entities={setLastCombatResult=function(r){}}};
		victim.isReallyKilled<-function(f){return true;};victim.logDebug<-function(s){};victim.getName<-function(){return "Source fixture";};
		victim.isPlacedOnMap<-function(){return false;};victim.findTileToSpawnCorpse<-function(k){return null;};victim.isHiddenToPlayer<-function(){return true;};
		victim.onDeath<-function(k,s,t,f){};victim.die<-function(){this.m.IsDying=true;};victim.onAfterDeath<-function(t){};
		bro.isHiddenToPlayer<-function(){return true;};
		R.hostile(victim);
		local method=mode=="retreat" ? "retreat" : "kill",entry=wrap("scripts/entity/tactical/actor",method,::NativeFunctions["scripts/entity/tactical/actor"][method],victim);
		if(mode=="retreat")entry();else entry(bro,null,0,true);
		check(!victim.isAlive() && party.Troops.len()==(mode=="stale-kill" ? 1 : 0),"Character actual native terminal/troop ordering "+mode);
		check(R.Battle.Kills.len()==(mode=="kill" ? 1 : 0) && R.Battle.Pending.len()==0,"Character actual native kill only credits its completed operation "+mode);
	}
	// Native getDailyCost retains native fractional origin/retinue/property factors.
	bro.World<-::World;bro.Math<-{max=::Math.max,maxf=function(a,b){return a>b ? a:b;}};
	bro.m <- {CurrentProperties={DailyWage=17,DailyWageMult=1.13,DailyFood=2.5}};
	local nativeCost=::NativeFunctions["scripts/entity/tactical/player"].getDailyCost;
	local nativeFood=::NativeFunctions["scripts/entity/tactical/player"].getDailyFood;
	local cost=wrap("scripts/entity/tactical/player","getDailyCost",nativeCost,bro),food=wrap("scripts/entity/tactical/player","getDailyFood",nativeFood,bro);
	foreach(pair in [[null,null,0],[30,null,-3],[null,30,3],[30,30,0]]) {
		D.Data=fresh();D.Data.Character.Paychest=pair[0];D.Data.Character.Blood=pair[1];D.Data.Character.Quartermasters=30;
		local expected=nativeCost.call(bro)*(1.0+pair[2]/100.0);
		for(local i=0;i<4;i++)check(fabs(cost()-expected)<0.0001 && fabs(food()-nativeFood.call(bro)*0.95)<0.0001,"Character fractional wages/food combine once "+pair[2]);
	}
	bro.m.CurrentProperties.DailyWage=0;bro.m.CurrentProperties.DailyFood=0;
	check(cost()==0 && food()==0,"Character zero-cost wages and provisions remain zero");
	D.Data=fresh();D.Data.Character.Undead={Kills=250,Wins=12,Earned=30};
	local target=actor(20),capture=null,receive=wrap("scripts/entity/tactical/actor","onDamageReceived",function(attacker,skill,hit){capture=clone hit;},target);
	foreach(direct in [0.25,0.98,1.0]) {
		local hit={DamageRegular=118.0,DamageArmor=107.0,DamageDirect=direct};receive(bro,null,hit);
		check(fabs(capture.DamageRegular-123.9)<0.0001 && fabs(capture.DamageArmor-112.35)<0.0001 && capture.DamageDirect==direct,
			"Character five-percent expertise leaves armor-bypass fraction unchanged "+direct);
	}
	target.Ally=true;receive(bro,null,{DamageRegular=100.0,DamageArmor=100.0,DamageDirect=0.5});
	check(capture.DamageRegular==100.0,"Character expertise excludes friendly family targets");target.Ally=false;
	D.Data.Character.Fear={Family="undead",Start=40,Expiry=54,Wins=0};R.begin(1);R.Battle.Hostiles=mixed;
	bro.m.CurrentProperties.getBravery <- function(){return 50;};
	local bravery=wrap("scripts/entity/tactical/actor","getBravery",::NativeFunctions["scripts/entity/tactical/actor"].getBravery,bro);
	check(bravery()==50,"Character native Bravery unchanged in nonmatching mixed battle");R.Battle.Hostiles=[hostile("undead"),hostile("undead"),hostile(null)];
	for(local i=0;i<4;i++)check(bravery()==47,"Character actual native Bravery reduced once in matching battle "+i);
	local npc=actor(56),npcProperties={getBravery=function(){return 60;},MoraleEffectMult=1.0,MoraleCheckBravery=[0],MoraleCheckBraveryMult=[1.0],RerollMoraleChance=0};
	npc.m.CurrentProperties<-npcProperties;npc.m.MoraleState<-3;npc.m.MaxMoraleState<-5;
	npc.Const<-{MoraleState={Ignore=-1,Confident=5,Fleeing=1},MoraleCheckType={Default=0},Morale={OpponentsAdjacentMult=1,AlliesAdjacentMult=1}};
	npc.Math<-{rand=function(a,b){return 1;},minf=function(a,b){return a<b ? a:b;}};
	npc.getTile<-function(){return {SquareCoords={X=10,Y=10},hasNextTile=function(i){return false;}};};
	npc.getCurrentProperties<-function(){return this.m.CurrentProperties;};
	npc.getBravery<-wrap("scripts/entity/tactical/actor","getBravery",::NativeFunctions["scripts/entity/tactical/actor"].getBravery,npc);
	check(!("isGuest" in npc) && !D.Passives.actor(D.Passives.context(),npc),"Character native NPC without player-only isGuest is rejected before that method is called");
	check(npc.getBravery()==60,"Character NPC bravery remains native in a matching feared-family battle");
	check(::NativeFunctions["scripts/entity/tactical/actor"].checkMorale.call(npc,0,0,0,"",false) && npc.m.MoraleState==3,"Character actual native NPC checkMorale reaches wrapped bravery without player-only guest call");
	receive(npc,null,{DamageRegular=100.0,DamageArmor=100.0,DamageDirect=0.5});
	check(capture.DamageRegular==100.0 && capture.DamageArmor==100.0,"Character native NPC attacker without player-only isGuest receives no company expertise and leaves native damage path reachable");
	receive(bro,null,{DamageRegular=100.0,DamageArmor=100.0,DamageDirect=0.5});
	check(capture.DamageRegular==100.0,"Character matching expertise sleeps during fear");
	::MSU.Serialization.IsSaving=true;check(bravery()==50,"Character Bravery observer refuses serialization context");::MSU.Serialization.IsSaving=false;
	local originalData=D.Data;D.Data=C.copy(originalData);check(bravery()==50,"Character stale battle cannot penalize same-epoch replacement campaign data");D.Data=originalData;
	// The declared host onDeath body mirrors native's obituary/insert ordering;
	// the actual installed addFallen body performs the insertion and metadata test.
	foreach(mode in ["direct","unconscious","cached","undeployed","after-settlement","arena","guest","same-epoch-swap","exception"]) {
		D.Data=fresh();D.Runtime.MemberOwners={};D.Runtime.FatalContext=null;bro=brother("Character fatal fixture");roster=[bro];D.Runtime.refresh(true);
		local uid=bro.getFlags().get("DCP.UID");D.Data.NextBattle=1;
		::Tactical.State.m.StrategicProperties.IsArenaMode=mode=="arena";
		if(mode=="guest")bro.isGuest=function(){return true;};
		D.Runtime.Battle={Token=1,Epoch=D.Epoch,Flags=::World.Flags,People=mode=="undeployed" ? [] : [{UID=uid,Name=bro.getName(),DossierUID=null}]};R.begin(1);
		if(mode=="after-settlement")R.Battle=null;
		local stats={m={Fallen=[]},getFallen=function(){return this.m.Fallen;}};
		stats.addFallen <- wrap("scripts/statistics/statistics_manager","addFallen",::NativeFunctions["scripts/statistics/statistics_manager"].addFallen,stats);
		bro.getObituaryInfo <- wrap("scripts/entity/tactical/player","getObituaryInfo",function(skill,killer,fatality){return {Name=this.getName()};},bro);
		local onDeath=wrap("scripts/entity/tactical/player","onDeath",function(killer,skill,tile,fatality){
			if(mode=="exception")throw "fixture exception";
			if(mode=="same-epoch-swap")D.Data=C.copy(D.Data);
			stats.addFallen(this.getObituaryInfo(skill,killer,fatality));
		},bro);
		if(mode=="exception")rejects(function(){onDeath({}, {},null,0);},"Character native death exception remains an exception");
		else if(mode=="cached")stats.addFallen(bro.getObituaryInfo({}, {},0));
		else onDeath({}, {},null,mode=="unconscious" ? ::Const.FatalityType.Unconscious : 0);
		check(D.Data.Character.Deaths.len()==(mode=="direct" ? 1 : 0),"Character direct combat scar proof "+mode);
		check((R.Battle==null ? 0 : R.Battle.Deaths)==(mode=="direct" ? 1 : 0),"Character costly rout uses only direct fatal proof "+mode);
		check(D.Runtime.FatalContext==null,"Character death context restored "+mode);
	}
	::World=old.World;::Tactical=old.Tactical;::Const=old.Const;::TestDay=old.Day;D.Data=old.Data;D.Ready=old.Ready;D.Loading=old.Loading;D.Epoch=old.Epoch;
	D.Runtime.Battle=old.Battle;D.Runtime.FatalContext=old.Fatal;D.Runtime.MemberOwners=old.Owners;R.Battle=old.CharacterBattle;
	if(hadSerde)::MSU.Serialization=oldSerde;else delete ::MSU.Serialization;
};
