// 0.8 resident pool, succession and company character. Engine stand-ins only.
return function(check,rejects) {
	local D=::DynamicCompanyProfile,C=D.Core,L=D.Living,F=D.LivingDefs,H=D.Character;
	local oldData=D.Data,oldWorld=::World,oldConst=::Const,oldDay=::TestDay,oldReady=D.Ready,oldEpoch=D.Epoch;
	check(F.combos()>=80 && F.FocusOrder.len()==8 && F.Terminals.len()==12,"curated names, focuses and terminal set");
	local seen={};
	foreach(id in F.AssignOrder) {
		local a=F.assignment(id);
		check(a.Success.len()==3 && a.Setback.len()==3,"three outcomes each way for "+id);
		foreach(line in a.Success){check(!(line in seen),line);seen[line]<-true;F.sober(line);}
		foreach(line in a.Setback){check(!(line in seen),line);seen[line]<-true;F.sober(line);}
	}
	foreach(t in F.Terminals){check(!(t.Text in seen),t.Text);seen[t.Text]<-true;}
	::Const.PlayerBanners<-["banner_01","banner_02","banner_03","banner_04","banner_05","banner_06","banner_07","banner_08","banner_09","banner_10","banner_11","banner_12","banner_13","banner_14","banner_15","banner_16"];
	::World={Flags=::World.Flags,getTime=function(){return {Days=::TestDay};},Assets={getName=function(){return "Player Company";},getBanner=function(){return "banner_01";}},
		State={getPlayer=function(){return null;}},EntityManager={getMercenaries=function(){return [];}},FactionManager={isCivilWar=function(){return false;}},
		spawnEntity=function(path,coords){throw "DCP spawn is forbidden";}};
	::TestDay<-1;D.Ready=true;D.Epoch=3;D.Data=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);
	check(L.open(D.Data) && D.Data.Living.Opened && L.activeCount(D.Data)>=11,"opening roster is charters plus generated companies");
	check(L.scaleCount(120000,6,3)==60000 && L.scaleCount(100,6,5)==83 && L.scaleCount(5,6,1)==1 && L.scaleCount(120000,6,0)==0,"losses take their share of strength and never restore it");
	local broke=C.copy(D.Data),payer=null;foreach(k,v in broke.Living.Residents)if(v.Dogs==0){payer=v;break;}
	payer.Treasury=0;payer.Humans=6;payer.HumanMilli=120000;L.charge(broke,payer,payer.LastDay);
	check(payer.Humans==5 && payer.HumanMilli==100000,"an unpaid day removes that man's strength");
	local crowded=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},19);
	for(local i=0;i<13;i++)check(D.Companies.register(crowded.Companies,"dcp_living","addon",0,"Seat "+i,"banner_02",1,100)!=null,"pressure seat");
	check(!L.open(crowded) && !crowded.Living.Opened,"a failed opening does not publish a partial roster");
	local left=0;foreach(k,v in crowded.Living.Residents)left++;
	check(left==0 && D.Companies.residents(crowded.Companies)==13,"the failed opening removes every company it created");
	foreach(k,c in crowded.Rivals.Charters)check(c.State=="pending" && c.UID==null,"charters stay pending when opening rolls back");
	C.validate(crowded);
	local charters=0,generated=0,names={};
	foreach(k,v in D.Data.Living.Residents) {
		if(v.Charter=="")generated++;else charters++;
		check(!(v.Name in names) && v.Name!="Player Company" && v.Banner!="banner_01","distinct resident identity");
		names[v.Name]<-true;check(v.Humans==6 && v.HumanMilli==120000 && v.Tier==0,"new companies start weak");
	}
	check(charters==4 && generated>=7,"four authored charters share the resident pool");
	local before=C.copy(D.Data);check(!L.tick(D.Data,1) && C.copy(D.Data).Living.Cursor==before.Living.Cursor,"a repeated day does not reroll");
	local clock=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},23);L.open(clock);
	local unpaid=null;foreach(k,row in clock.Living.Residents)if(row.Charter==""){unpaid=row;break;}
	unpaid.Humans=1;unpaid.HumanMilli=20000;unpaid.Dogs=0;unpaid.DogMilli=0;unpaid.Treasury=0;
	check(L.tick(clock,2) && unpaid.Phase==L.Disbanded && unpaid.FateDay==2 && clock.Day==2,"the next chronological day is admitted before insolvency writes its actual outcome date");
	C.validate(clock);
	local future=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},29);L.open(future);future.Day=200;
	L.tick(future,2);check(future.Day==200 && future.Living.Cursor==2,"chronological work never rewinds a later native day observation");
	local growth=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},31);L.open(growth);local trained=null;foreach(k,row in growth.Living.Residents)if(row.Dogs==0){trained=row;break;}
	trained.Humans=10;trained.HumanMilli=200000;trained.Treasury=20000;trained.XP=80;L.spend(trained,200);
	check(trained.Tier==1 && trained.Humans==10 && trained.HumanMilli==330000 && trained.Treasury==17500,"a paid experienced full company can train mixed tiers inside the native force envelope");
	local cashCase=function(mode,due) {
		local data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},17);L.open(data);data.Day=due;local worker=null;foreach(k,row in data.Living.Residents)if(row.Dogs==0){worker=row;break;}
		worker.Focus="disciplined_generalists";worker.Humans=10;worker.HumanMilli=200000;worker.Dogs=0;worker.DogMilli=0;worker.Treasury=0;worker.XP=0;worker.Tier=0;worker.LastDay=due;
		worker.AssignKind="watch";worker.AssignStart=2;worker.AssignDue=due;worker.AssignFrom=101;worker.AssignTo=101;worker.AssignSeq=0;
		for(local seq=1;seq<1000;seq++) {
			local draw=L.mix(data.Living.Seed,worker.UID,seq*17+3)%100;
			if((mode==1 && draw>=80) || (mode==2 && draw>=12 && draw<36) || (mode==3 && draw<12)){worker.AssignSeq=seq;break;}
		}
		L.resolve(data,worker,due);return {Data=data,Worker=worker};
	};
	local paid=cashCase(1,5),travelPaid=cashCase(1,9),partPaid=cashCase(2,5),unpaidWork=cashCase(3,5);
	check(paid.Worker.Treasury==518 && travelPaid.Worker.Treasury==1036 && paid.Worker.XP==8 && travelPaid.Worker.XP==8,"declared itinerary duration pays at185percent without multiplying assignment XP or resolving it twice");
	local paidBefore=travelPaid.Worker.Treasury;L.resolve(travelPaid.Data,travelPaid.Worker,9);check(travelPaid.Worker.Treasury==paidBefore && travelPaid.Worker.XP==8,"a settled long journey cannot award a second payment or experience grant");
	check(partPaid.Worker.AssignOutcome==2 && partPaid.Worker.Treasury==259 && partPaid.Worker.XP==4 && unpaidWork.Worker.Treasury==0 && unpaidWork.Worker.XP==4,"light setbacks retain only halfpay and severe setbacks no pay with four experience each");
	local early=C.copy(D.Data);L.tick(early,14);
	local births=early.Living.BirthSeq;check(births==D.Data.Living.BirthSeq,"no replacement birth during the opening fortnight");
	local slow=C.copy(D.Data),fast=C.copy(D.Data);
	while(slow.Living.Cursor<40)L.tick(slow,slow.Living.Cursor+7>40 ? 40 : slow.Living.Cursor+7);
	L.tick(fast,40);
	local wire=function(data){local p=D.CompactCodec.pack(data),s="";foreach(c in p.Chunks)s+=c;return s;};
	check(wire(slow)==wire(fast),"partitioned catch-up matches one catch-up to the same day");
	local read=C.copy(fast);L.resident(read,2);H.present(read);check(wire(read)==wire(fast),"profile and character reads do not progress the ledger");
	local victim=null;foreach(k,v in fast.Living.Residents)if(v.Charter=="" && v.Phase<L.Destroyed){victim=v;break;}
	victim.Treasury=0;victim.Humans=1;victim.HumanMilli=20000;victim.Broke=6;victim.Dogs=0;victim.DogMilli=0;
	local slot=victim.Slot,ended=victim.Charter;
	while(fast.Living.Cursor<50)L.tick(fast,fast.Living.Cursor+1);
	check(fast.Living.Slots[slot]==0 || fast.Living.Residents[victim.UID.tostring()].Phase>=L.Destroyed,"an empty chest can end a company");
	local born=fast.Living.BirthSeq>births;
	check(fast.Living.LastBirth==null || fast.Living.LastBirth>=15,"replacement respects grace and the global fortnight");
	if(born){local baby=null;foreach(k,v in fast.Living.Residents)if(v.UID!=victim.UID && v.Charter=="" && v.Founded>1)baby=v;check(baby!=null,"a replacement is a new generated company");}
	local charter=null;foreach(k,v in D.Data.Living.Residents)if(v.Charter=="pale_sashes")charter=C.copy(v);
	local host=C.copy(D.Data);host.Day=20;host.Living.Cursor=20;
	local pale=null;foreach(k,v in host.Living.Residents)if(v.Charter=="pale_sashes")pale=v;
	pale.LastDay=20;check(L.beginLease(host,pale.UID,44,20,10) && pale.Phase==L.Physical && pale.PartyID==44,"an eligible charter can take one lease");
	local humans=pale.Humans,physicalMoney=pale.Treasury,physicalXP=pale.XP;L.tick(host,27);check(pale.Humans==humans && pale.Phase==L.Physical && pale.XP==physicalXP && pale.Treasury==::Math.max(0,physicalMoney-humans*5*7),"a leased company pays its native service costs without abstract mission income or XP");
	check(!L.syncDown(host,pale.UID,27,pale.Humans+1,pale.Dogs,pale.HumanMilli,pale.DogMilli),"native strength cannot be restored upward");
	check(L.syncDown(host,pale.UID,27,pale.Humans-1,pale.Dogs,pale.HumanMilli>20000?pale.HumanMilli-20000:pale.HumanMilli,pale.DogMilli),"a real loss lowers the cohort");
	local emptied=C.copy(host),gone=null;foreach(k,v in emptied.Living.Residents)if(v.Charter=="pale_sashes")gone=v;
	check(!L.syncDown(emptied,gone.UID,27,0,0,0,0) && gone.Phase==L.Physical && emptied.Living.Ended.find("pale_sashes")==null,"an empty measured roster alone does not prove annihilation");
	local poor=pale.Treasury;pale.Treasury=10;check(!L.grant(host,pale.UID,27,1,0),"recruitment waits until it can be paid");
	pale.Treasury=5000;local beforeMen=pale.Humans;
	check(L.grant(host,pale.UID,27,1,0) && pale.Humans==beforeMen+1 && pale.Treasury<5000,"paid recruits start weaker and cost the wallet");
	check(!L.endLease(host,pale.UID,26,10),"seven days of service are required");
	host.Day=30;check(L.endLease(host,pale.UID,30,10) && pale.PartyID==0 && pale.Humans==beforeMen+1,"retirement keeps the surviving cohort");
	local dated=host.Companies.Records[pale.UID.tostring()],kept=dated.Accounted;dated.Accounted=40;
	L.mirror(host,pale,true);check(dated.Accounted==40,"a profile refresh cannot move the company date backwards");dated.Accounted=kept;
	check(!L.syncDown(host,999999,30,1,0,1000,0),"an unknown company cannot be written");
	check(L.markUnknown(host,pale.UID,30) && pale.Phase==L.Unknown && pale.PartyID==0,"missing loss proof stays unknown and is not a vacancy");
	check(host.Living.SlotFree[pale.Slot]==null,"unknown residents do not start the replacement clock");
	// Loss-authority fixtures begin from a fresh settled roster, not a company
	// that the preceding unrelated catch-up may currently have on the road.
	host=C.copy(D.Data);host.Day=60;host.Living.Cursor=60;
	local other=null;foreach(k,v in host.Living.Residents)if(v.Charter=="red_account")other=v;
	other.LastDay=60;check(L.beginLease(host,other.UID,90,60,10),"red account can take a later lease");
	local heads=other.Humans,milli=other.HumanMilli;
	check(heads>2 && L.applyProof(host,other.UID,60,"retreated",2)=="rebuilding" && other.Humans==2 && other.HumanMilli==L.scaleCount(milli,heads,2) && other.Phase==L.Rebuilding,"a proved retreat keeps the survivors and their share of strength");
	check(L.applyProof(host,other.UID,60,"annihilated",0)=="refused" && other.Phase==L.Rebuilding && other.Humans==2,"a later proof cannot destroy a company that already retreated");
	local doomed=null;foreach(k,v in host.Living.Residents)if(v.Charter=="iron_measure")doomed=v;
	doomed.LastDay=60;host.Day=70;L.beginLease(host,doomed.UID,91,70,10);
	check(L.applyProof(host,doomed.UID,70,"annihilated",0)=="destroyed" && host.Living.Ended.find("iron_measure")!=null,"positive annihilation ends that charter forever");
	local offered=L.choose(host,80,10);
	check(offered==null || L.resident(host,offered).Charter!="iron_measure","a dead charter is not offered another lease");
	local cinder=null;foreach(k,v in host.Living.Residents)if(v.Charter=="cinder_hounds")cinder=v;
	cinder.LastPlace=0;cinder.LastDay=70;host.Day=80;check(L.beginLease(host,cinder.UID,92,80,0),"cinder hounds can take a lease");
	check(L.applyProof(host,cinder.UID,80,"unknown",0)=="unknown" && cinder.Phase==L.Unknown && cinder.PartyID==0 && host.Rivals.Charters.cinder_hounds.State=="rostered","an unproved loss frees the party and keeps the seat");
	check(host.Living.SlotFree[cinder.Slot]==null && L.applyProof(host,cinder.UID,80,"annihilated",0)=="refused","unknown is not a second chance to destroy the company");
	C.validate(host);
	// Character thresholds use the player ledger, not NPC work.
	local hero=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},3);hero.Day=30;hero.NextUID=30;hero.Counters.casualty_free=11;hero.Counters.victories=11;hero.Counters.completed=19;
	H.sync(hero);check(hero.Character.Quartermasters==null && hero.Character.Paychest==null,"below both utility thresholds");
	hero.Counters.casualty_free=12;hero.Counters.victories=12;hero.Counters.completed=20;H.sync(hero);
	check(hero.Character.Quartermasters==30 && hero.Character.Paychest==30,"thresholds award once on the qualifying day");
	local again=hero.Character.Quartermasters;H.sync(hero);check(hero.Character.Quartermasters==again,"dates do not move");
	hero.Day=100;for(local i=1;i<=20;i++)check(H.noteDeath(hero,i,100,4,false),"verified death "+i);
	check(hero.Character.Blood==100 && !H.noteDeath(hero,1,100,4,false),"the scar counts each brother once");
	hero.Day=101;check(!H.noteDeath(hero,21,101,5,false),"company day 101 is outside the scar window");
	check(!H.noteDeath(hero,22,100,5,true),"arena deaths are excluded");
	check(H.wagePercent(hero)==0 && H.foodPercent(hero)==-5,"paychest and the scar cancel; food is a separate reduction");
	local facts=function(token,outcome,family,count,kills,deaths,regular) {
		local hostiles=[],killed=[];
		for(local i=0;i<count;i++)hostiles.push({Family=family,XP=10,Summon=false});
		for(local i=0;i<kills;i++)killed.push({Family=family,Actor=1000+token*10+i,XP=10,Summon=false,Regular=regular,Repeat=false});
		return {Token=token,Day=hero.Day,Arena=false,Outcome=outcome,Deaths=deaths,Regular=regular,Hostiles=hostiles,Kills=killed};
	};
	hero.Day=40;check(H.recordBattle(hero,facts(1,"victory","orcs",3,60,0,true)) && hero.Character.Orcs.Kills==60 && hero.Character.Orcs.Wins==1 && hero.Character.Orcs.Earned==null,"one battle records its credited kills without granting expertise");
	check(!H.recordBattle(hero,facts(1,"victory","orcs",3,1,0,true)),"the same battle token cannot be settled twice");
	hero.Character.Orcs.Kills=250;hero.Character.Orcs.Wins=12;H.sync(hero);check(hero.Character.Orcs.Earned==40,"both expertise thresholds are required");
	local summoned=facts(2,"victory","orcs",1,1,0,true);summoned.Kills[0].Summon=true;summoned.Kills[0].Actor=77;H.recordBattle(hero,summoned);check(hero.Character.Orcs.Kills==250,"summons and non-regular credit are excluded");
	hero.Day=41;H.recordBattle(hero,facts(3,"withdrawal","beasts",4,2,0,true));check(hero.Character.Beasts.Kills==2 && hero.Character.Beasts.Wins==0,"withdrawal kills count and withdrawal victories do not");
	hero.Character.Undead.Kills=250;hero.Character.Undead.Wins=12;H.sync(hero);
	hero.Day=42;H.recordBattle(hero,facts(4,"defeat","undead",4,0,1,true));hero.Day=43;H.recordBattle(hero,facts(5,"defeat","undead",4,0,1,true));
	check(hero.Character.Fear!=null && hero.Character.Fear.Family=="undead" && hero.Character.Fear.Expiry==hero.Character.Fear.Start+14,"two costly routs create one fear with a fixed expiry");
	local expiry=hero.Character.Fear.Expiry;hero.Day=expiry-1;H.recordBattle(hero,facts(6,"defeat","undead",4,0,1,true));check(hero.Character.Fear.Expiry==expiry,"fear does not refresh or stack");
	check(H.damagePercent(hero,"undead")==0 && H.resolvePenalty(hero,"undead")==3,"matching expertise sleeps and only the feared family costs Resolve");
	hero.Day=44;for(local i=0;i<2;i++){hero.Day=45+i;H.recordBattle(hero,facts(7+i,"victory","undead",3,0,0,true));}
	check(hero.Character.Fear==null && hero.Character.ImmuneUntil!=null,"two qualifying victories end the fear");
	local immune=hero.Character.ImmuneUntil;hero.Day=immune-1;H.recordBattle(hero,facts(9,"defeat","undead",4,0,1,true));H.recordBattle(hero,facts(10,"defeat","undead",4,0,1,true));
	check(hero.Character.Fear==null,"routs during immunity do not recreate fear");
	hero.Day=immune;H.onDay(hero);check(H.damagePercent(hero,"undead")==5 && H.resolvePenalty(hero,"undead")==0,"expertise returns after recovery");
	local shown=H.present(hero);local packed=wire(hero);H.present(hero);check(wire(hero)==packed && shown.WagePercent==0 && shown.FoodPercent==-5,"character presentation is detached and matches the factors");
	local shy=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},9);shy.Day=40;
	local battle=function(token,day,outcome) {
		local hostiles=[],killed=[];
		for(local i=0;i<4;i++)hostiles.push({Family="undead",XP=10,Summon=false});
		return {Token=token,Day=day,Arena=false,Outcome=outcome,Deaths=outcome=="victory"?0:1,Regular=true,Hostiles=hostiles,Kills=killed};
	};
	check(H.recordBattle(shy,battle(1,40,"defeat")),"the first rout is recorded");shy.Day=41;
	check(H.recordBattle(shy,battle(2,41,"defeat")) && shy.Character.Fear!=null,"two routs still create one fear");
	local expiry=shy.Character.Fear.Expiry;shy.Day=expiry-1;
	check(H.recordBattle(shy,battle(3,expiry-1,"victory")) && shy.Character.Fear.Wins==1,"a victory before expiry counts while the fear is open");
	shy.Day=expiry;check(H.recordBattle(shy,battle(4,expiry-1,"victory")) && shy.Character.Fear==null && shy.Character.ImmuneUntil==(expiry-1)+14,"a late ledger day does not expire the fear before that battle");
	local token=shy.Character.LastBattle,bad=battle(token+1,shy.Day,"victory");bad.Hostiles[0].XP="no";
	rejects(function(){H.recordBattle(shy,bad);},"a malformed battle is refused before its token is spent");
	check(shy.Character.LastBattle==token && H.recordBattle(shy,battle(token+1,shy.Day,"victory")),"the same token can be recorded once the payload is valid");
	D.CharacterRuntime.begin(1);
	D.CharacterRuntime.hostile({isPlayerControlled=function(){return false;},isAlliedWithPlayer=function(){return true;},getXP=function(){return 10;},getType=function(){return 1;}});
	check(D.CharacterRuntime.Battle.Hostiles.len()==0,"allies are not enemy families");
	D.CharacterRuntime.hostile({isPlayerControlled=function(){return false;},isAlliedWithPlayer=function(){return false;},getXP=function(){return 10;},getType=function(){return 1;}});
	check(D.CharacterRuntime.Battle.Hostiles.len()==1,"a hostile actor is still recorded");
	D.CharacterRuntime.reset();
	local rows=0;foreach(row in shown.Rows)rows++;check(rows>=9,"the old benefits, new traits and expertise are all visible");
	// Models use a declared eight-settlement map, including paid travel time.
	// Inputs are seeds 1-200 through day160, then seeds1-32 through day640;
	// opening purses800-1199, six men, finite focus weights and no physical leases.
	// This measures the ledger model, not natural native pacing or battle balance.
	local places=[];for(local i=0;i<8;i++)places.push({ID=101+i,X=(i%4)*8,Y=(i/4)*12});
	local partitionA=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},55),partitionB=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},55);L.open(partitionA);L.open(partitionB);
	while(partitionA.Living.Cursor<180)L.tick(partitionA,180,places);
	while(partitionB.Living.Cursor<180)L.tick(partitionB,::Math.min(180,partitionB.Living.Cursor+7),places);
	check(wire(partitionA)==wire(partitionB),"real itineraries and replacements are invariant under different equal-time catch-up partitions");
	local runModel=function(count,horizon) {
		local out={Ended=0,Destroyed=0,Disbanded=0,Living=0,Replacements=0,InitialSurvivors=0,Humans=0,MaxHeads=0,Treasury=0,MaxTreasury=0,XP=0,MaxXP=0,Tier0=0,Tier1=0,Tier2=0,EverTier1=0,EverTier2=0,EverMaxXP=0,EverMaxTreasury=0};
		for(local seed=1;seed<=count;seed++) {
			local model=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},seed);L.open(model);local opened=model.Living.BirthSeq,lastInitial=model.Companies.NextUID,seenFates={},earned1={},earned2={};
			while(model.Living.Cursor<horizon) {
				local before=model.Living.Cursor;L.tick(model,horizon,places);
				check(model.Living.Cursor>before && model.Living.Cursor-before<=96,"bounded catch-up makes progress");
				foreach(k,v in model.Living.Residents) {
					if(v.XP>out.EverMaxXP)out.EverMaxXP=v.XP;if(v.Treasury>out.EverMaxTreasury)out.EverMaxTreasury=v.Treasury;
					if(v.Tier>=1 && !(k in earned1)){earned1[k]<-true;out.EverTier1++;}
					if(v.Tier>=2 && !(k in earned2)){earned2[k]<-true;out.EverTier2++;}
					if(v.FateDay!=null && v.FateDay>before && !(k in seenFates)) {seenFates[k]<-true;out.Ended++;if(v.Phase==L.Destroyed)out.Destroyed++;else out.Disbanded++;}
				}
			}
			out.Replacements+=model.Living.BirthSeq-opened;
			foreach(k,v in model.Living.Residents) {
				if(v.Humans>out.MaxHeads)out.MaxHeads=v.Humans;
				check(v.HumanMilli+v.DogMilli<=L.envelope(v.LastDay)*1000 && v.Humans<=24,"actual cohort force stays inside its chronological envelope");
				if(v.Phase>=L.Destroyed)continue;
				out.Living++;out.Humans+=v.Humans;out.Treasury+=v.Treasury;out.XP+=v.XP;
				if(v.Treasury>out.MaxTreasury)out.MaxTreasury=v.Treasury;if(v.XP>out.MaxXP)out.MaxXP=v.XP;
				if(v.UID<=lastInitial)out.InitialSurvivors++;
				if(v.Tier==0)out.Tier0++;else if(v.Tier==1)out.Tier1++;else out.Tier2++;
			}
			C.validate(model);
		}
		print("MODEL campaigns="+count+" days="+horizon+" map=8 ended="+out.Ended+" destroyed="+out.Destroyed+" disbanded="+out.Disbanded+" living="+out.Living+" initialSurvivors="+out.InitialSurvivors+" replacements="+out.Replacements+" humans="+out.Humans+" maxHeads="+out.MaxHeads+" treasury="+out.Treasury+" maxTreasury="+out.MaxTreasury+" xp="+out.XP+" maxXP="+out.MaxXP+" tier0="+out.Tier0+" tier1="+out.Tier1+" tier2="+out.Tier2+" everTier1="+out.EverTier1+" everTier2="+out.EverTier2+" sampledMaxXP="+out.EverMaxXP+" sampledMaxTreasury="+out.EverMaxTreasury+"\n");
		return out;
	};
	local short=runModel(200,160),long=runModel(32,640);
	check(short.Ended>0 && short.Living>0 && long.Ended>0 && long.Living>0,"both declared horizons contain endings and surviving companies");
	check(short.Tier2*2<short.Ended+short.Living && long.Tier2*2<long.Ended+long.Living,"tier-two companies stay a minority under these inputs");
	check(short.MaxHeads<=18 && long.MaxHeads<=18,"headcount stays at or below the largest authored catalogue");
	D.Data=oldData;::World=oldWorld;::Const=oldConst;::TestDay=oldDay;D.Ready=oldReady;D.Epoch=oldEpoch;
};
