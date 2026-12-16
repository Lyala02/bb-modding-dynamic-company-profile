// Actual pure lifecycle and installed MSU roundtrips; no native world simulation.
return function(root,check,rejects) {
    local D=::DynamicCompanyProfile,C=D.Core,V=D.Ventures,K=D.Companies,oldData=D.Data;
    local fresh=function(seed=12345) {local x=C.fresh(1,null,seed);check(V.initialize(x),"six generated identities initialize once");return x;};
    local raw=function(x) {local p=D.CompactCodec.pack(x,"tags"),s="";foreach(part in p.Chunks)s+=part;return s;};
    local reload=function(x) {local f=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(x),f);return D.Persistence.read(f);};
    local query=function(x,filter="active") {return {Companies=K.query(x.Companies,0,filter),Charters=V.profiles(x,K.query(x.Companies,0,filter).Rows)};};
    local data=fresh(),initial=raw(data);check(!V.initialize(data) && raw(data)==initial,"initialization is idempotent");
    check(K.count(data.Companies,"addon")==6 && data.Companies.Keys.len()==6,"six identities fit unchanged addon and charter limits");
    local names={},uids={};foreach(key,v in data.Ventures.Companies) {
        names[v.Name]<-true;uids[v.UID.tostring()]<-true;
        check(v.NativeID==null && v.State=="offscreen" && V.count(v.Troops)==v.MaxTroops && v.MaxTroops>=6 && v.MaxTroops<=10,"generated company begins with bounded plain roster, no party");
    }
    check(names.len()==6 && uids.len()==6,"six generated names and identities are unique");
    local same=fresh();check(raw(same)==initial,"campaign seed reproduces the complete initial company ledger");
    local other=fresh(54321);check(other.Ventures.Companies.venture_1.Name!=data.Ventures.Companies.venture_1.Name,"different seed changes authored identity selection");
    local disabled=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},12345),before=raw(disabled);
    check(!V.initialize(disabled) && !V.tick(disabled,2) && raw(disabled)==before,"disabled generated companies allocate no registry, work or time");
    C.validate(data);data=reload(data);check(raw(data)==initial,"all six initial identities survive actual MSU serialization");
    local jumped=reload(same),daily=reload(same);V.tick(jumped,100);
    for(local day=2;day<=100;day++)V.tick(daily,day);
    check(raw(jumped.Ventures)==raw(daily.Ventures),"a normal calendar jump matches daily income, upkeep, casualties, recruitment and equipment progression");
    before=raw(jumped);check(!V.tick(jumped,100) && raw(jumped)==before,"a fully caught-up calendar day remains idempotent");
    check(V.tick(data,8),"offscreen service settles from an observed later day");C.validate(data);
    foreach(key,v in data.Ventures.Companies)check(v.Job.Settled && v.Job.SettledDay==v.Job.Due && v.NativeID==null,"abstract service leaves a materialization window without spawning");
    before=raw(data);check(!V.tick(data,8) && raw(data)==before,"repeating one observed day cannot duplicate pay or upkeep");
    rejects(function(){V.tick(data,7);},"backwards company clock refuses");check(raw(data)==before,"clock refusal leaves the entire ledger unchanged");
    K.publish(data.Companies,8,2000);local active=query(data);data=reload(data);local cold=query(data);
    check(active.Companies.Rows.len()==7 && active.Charters.len()==6,"public board reports all six companies independently of physical count");
    foreach(row in active.Charters)check(row.len()==4 && "UID" in row && "Background" in row && "Doctrine" in row && "Practice" in row,"profile sidecar excludes money, location, state and mission internals");
    local spoof=V.profiles(data,[{UID=data.Ventures.Companies.venture_1.UID,Owner="foreign"},{UID=999,Owner=V.Owner}]);
    check(spoof.len()==0,"generated profiles require exact company UID and owner");
    local originalName=data.Ventures.Companies.venture_1.Name,physicalSnapshot=raw(data),baseTroops=C.copy(data.Ventures.Companies.venture_1.Troops);
    check(V.beginPhysical(data,"venture_1",5001,8,"banner_01",100,101),"settled virtual company can materialize with a real native binding");
    check(V.beginPhysical(data,"venture_2",5002,8,"banner_02",100,101),"a second generated company can materialize");
    before=raw(data);check(!V.beginPhysical(data,"venture_3",5003,8,"banner_03",100,101) && raw(data)==before,"third physical admission refuses atomically");
    check(V.physicalCount(data)==2 && data.Companies.Records[data.Ventures.Companies.venture_1.UID.tostring()].NativeID==5001,"materialization binds existing UID rather than allocating a replacement");
    C.validate(data);data=reload(data);check(data.Ventures.Companies.venture_1.Name==originalName && V.physicalCount(data)==2,"physical identities and bindings survive actual MSU reload");
    local v=data.Ventures.Companies.venture_1,tier=v.Tier,money=v.Treasury,experience=v.Experience;
    check(V.tick(data,12),"other offscreen companies can continue while two are physical");
    v=data.Ventures.Companies.venture_1;
    check(!v.Job.Settled && v.Treasury==money && v.Experience==experience && v.LastDay==8,"offscreen ticking never pays, charges or resolves a physical company");
    // Use an independent rollback snapshot to exercise exact due/service guards.
    data=D.CompactCodec.unpack(D.CompactCodec.pack(C.fresh(1)));check(!data.Ventures.Initialized,"fresh test ledgers do not silently allocate six parties");
    data=reload(same);V.tick(data,8);V.beginPhysical(data,"venture_1",5001,8,"banner_01",100,101);
    v=data.Ventures.Companies.venture_1;baseTroops=C.copy(v.Troops);tier=v.Tier;local due=v.Job.Due;
    before=raw(data);check(!V.completePhysical(data,"venture_1",due-1,baseTroops) && raw(data)==before,"physical service cannot pay from its clock before due");
    local survivors=C.copy(baseTroops);survivors[0]--;check(V.syncPhysical(data,"venture_1",due,survivors),"actual physical casualty and upkeep are synchronized");
    v=data.Ventures.Companies.venture_1;money=v.Treasury;experience=v.Experience;
    check(V.completePhysical(data,"venture_1",due,survivors),"adapter-authorized completed service pays once");
    v=data.Ventures.Companies.venture_1;
    check(v.Treasury==money+v.Job.Pay && v.Experience==experience+4 && v.Tier==tier && v.Troops[0]==survivors[0],"physical pay and experience do not recreate casualties or upgrade gear under deployed actors");
    before=raw(data);check(!V.completePhysical(data,"venture_1",due,survivors) && raw(data)==before,"duplicate physical completion is inert");
    rejects(function(){V.syncPhysical(data,"venture_1",due,baseTroops);},"physical roster cannot gain unverified replacement troops");
    check(raw(data)==before,"invalid physical replacement preserves all saved bytes");
    check(!V.finishPhysical(data,"venture_1",14,survivors),"a completed job still requires the seven-day physical stay");
    check(V.finishPhysical(data,"venture_1",15,survivors),"safe adapter transition returns to the same virtual identity");
    v=data.Ventures.Companies.venture_1;
    check(v.UID==same.Ventures.Companies.venture_1.UID && v.Name==originalName && v.NativeID==null && v.PhysicalSince==null && v.Banner=="banner_01","dematerialization preserves identity and first assigned banner");
    check(data.Companies.Records[v.UID.tostring()].NativeID==0 && v.NextTransition==25 && v.HomeID==100,"offscreen registry has no physical binding and retains its real home and transition cooldown");
    C.validate(data);data=reload(data);check(data.Ventures.Companies.venture_1.Banner=="banner_01","transition state survives exact-build MSU reload");
    // Cancellation resolves an actual job without inventing a payment.
    data=reload(same);V.tick(data,8);V.beginPhysical(data,"venture_1",5001,8,"banner_01",100,101);
    v=data.Ventures.Companies.venture_1;money=v.Treasury;experience=v.Experience;baseTroops=C.copy(v.Troops);
    check(V.cancelPhysical(data,"venture_1",8,baseTroops),"invalidated physical destination can cancel its obligation");
    v=data.Ventures.Companies.venture_1;check(v.Treasury==money && v.Experience==experience && v.Job.Outcome=="cancelled","cancelled physical work grants neither pay nor experience");
    before=raw(data);check(!V.cancelPhysical(data,"venture_1",8,baseTroops) && raw(data)==before,"cancelled work cannot settle twice");
    check(V.finishPhysical(data,"venture_1",15,baseTroops),"cancelled company can later return safely");
    // Permanent destruction and ambiguous disappearance retain tombstones.
    data=reload(same);V.tick(data,8);V.beginPhysical(data,"venture_1",5001,8,"banner_01",100,101);
    check(V.syncPhysical(data,"venture_1",8,[0,0,0]) && data.Ventures.Companies.venture_1.State=="destroyed","zero actual survivors permanently destroys the generated company");
    check(V.close(data,"venture_2",8,false),"ambiguous binding closes as unconfirmed instead of spawning a replacement");
    before=raw(data);check(!V.initialize(data) && !V.beginPhysical(data,"venture_1",6001,8,"banner_01",100,101) && !V.beginPhysical(data,"venture_2",6002,8,"banner_02",100,101) && raw(data)==before,"closed and destroyed companies cannot resurrect or allocate replacements");
    K.publish(data.Companies,8,2000);local destroyed=query(data,"destroyed");C.validate(data);data=reload(data);
    check(data.Ventures.Companies.venture_1.State=="destroyed" && data.Ventures.Companies.venture_2.State=="closed","terminal distinctions persist through serialization");
    // Archive pressure cannot evict procedural tombstones needed for identity.
    for(local i=0;i<75;i++) {
        local uid=K.register(data.Companies,"native","native",7000+i,"Archive company "+i,"",8,1000);
        if(uid==null)break;K.close(data.Companies,uid,8,true,false);
    }
    check(data.Ventures.Companies.venture_1.UID.tostring() in data.Companies.Records && data.Ventures.Companies.venture_2.UID.tostring() in data.Companies.Records,"archive pressure retains generated identity bindings");C.validate(data);
    // Startup registration exhaustion is a complete refusal, even after some
    // registrations would have fitted in a non-staged loop.
    // 0.8 active cap is 24. Fifteen residents and three observations leave room for five of the six venture rows, so admission must still roll back as a whole.
    local pressure=C.fresh(1);
    for(local i=0;i<15;i++)K.register(pressure.Companies,"dcp_living","addon",0,"Resident "+i,"banner_0"+((i%9)+1),1,1000,null);
    for(local i=0;i<3;i++)K.register(pressure.Companies,"pressure","addon",9000+i,"Existing company "+i,"",1,1000,"active_"+i);
    before=raw(pressure);check(!V.initialize(pressure) && raw(pressure)==before,"partial six-company registry admission rolls back without consuming UIDs or keys");
    local setback=fresh(63),startMoney=setback.Ventures.Companies.venture_1.Treasury;
    V.tick(setback,8);v=setback.Ventures.Companies.venture_1;
    check(v.Job.Outcome=="abstract_setback" && v.Experience==1 && v.Treasury<startMoney-300,"deterministic abstract employment can fail financially and spend real recruitment money");
    setback=fresh(63);setback.Ventures.Companies.venture_1.Treasury=0;V.tick(setback,8);v=setback.Ventures.Companies.venture_1;
    check(V.count(v.Troops)==v.MaxTroops-2 && v.Treasury==0,"unfunded abstract casualties persist without free replacement");C.validate(setback);
    setback=fresh(63);setback.Ventures.Companies.venture_1.Treasury=0;setback.Ventures.Companies.venture_1.Troops=[1,0,0];V.tick(setback,8);
    check(setback.Ventures.Companies.venture_1.State=="destroyed" && V.count(setback.Ventures.Companies.venture_1.Troops)==0,"abstract destruction is terminal even when a later payday might have offered recruits");C.validate(setback);
    // Financial closure is separate from confirmed destruction; no free refill.
    data=reload(same);V.tick(data,8);v=data.Ventures.Companies.venture_1;v.Treasury=0;
    check(V.tick(data,15) && data.Ventures.Companies.venture_1.State=="closed","insolvent offscreen company closes after its transition grace");
    // Integer guards bound time jumps, payouts and sequence arithmetic.
    data=reload(same);v=data.Ventures.Companies.venture_1;v.Job.Sequence=C.Max-1;
    check(V.tick(data,8),"near-maximum sequence resolves without arithmetic overflow");
    check(V.beginPhysical(data,"venture_1",5001,8,"banner_01",100,101) && data.Ventures.Companies.venture_1.Job.Sequence==C.Max,"last admissible physical sequence stays a positive native integer");C.validate(data);
    data=reload(same);local limit=V.CatchupLimit;V.CatchupLimit=1;V.tick(data,1000);V.CatchupLimit=limit;
    check(data.Ventures.Companies.venture_1.Job.Settled && data.Ventures.Companies.venture_1.LastDay<1000,"bounded catchup can stop with a settled job behind the observed world day");
    before=raw(data);check(!V.beginPhysical(data,"venture_1",5001,1000,"banner_01",100,101) && raw(data)==before,"partly caught-up company cannot materialize or charge unresolved future wages");C.validate(data);
    data=reload(same);check(V.tick(data,C.Max-64),"a huge observed gap charges bounded treasury without overflowing upkeep");C.validate(data);
    local partial=false;foreach(key,row in data.Ventures.Companies) {
        check(row.Job.Sequence<=33,"one catchup call processes at most 64 chronological boundaries per company");
        if(row.State=="offscreen" && row.LastDay<C.Max-64)partial=true;
    }
    check(partial,"far-future catchup retains an honest cursor instead of charging unprocessed future wages");
    before=raw(data);local continued=V.tick(data,C.Max-64);
    check(continued && raw(data)!=before,"another call can continue bounded catchup on the same observed day");C.validate(data);
    foreach(key,row in data.Ventures.Companies)check(row.Treasury>=0 && row.Treasury<=20000 && row.Experience<=100000,"large-gap balances and experience remain bounded");
    before=raw(data);rejects(function(){V.tick(data,C.Max);},"dates without safe arithmetic headroom refuse");check(raw(data)==before,"unsafe-date refusal commits nothing");
    // Equipment progression is purchased and never exceeds the two saved tiers.
    data=reload(same);v=data.Ventures.Companies.venture_1;v.Experience=60;v.Treasury=20000;v.Troops[0]--;
    V.tick(data,8);v=data.Ventures.Companies.venture_1;
    check(v.Tier==1 && v.Treasury<20000 && V.count(v.Troops)<=v.MaxTroops,"offscreen work spends finite money on bounded recruits and first gear tier");
    V.tick(data,15);V.tick(data,22);v=data.Ventures.Companies.venture_1;
    check(v.Tier==2 && v.Treasury<20000,"second purchased equipment tier is the final progression bound");C.validate(data);
    local corrupt=C.copy(data);corrupt.Ventures.Companies.venture_1.NativeID=5001;
    rejects(function(){V.validate(corrupt);},"virtual company cannot retain a native binding");
    corrupt=C.copy(data);corrupt.Ventures.Companies.venture_1.Treasury=20001;rejects(function(){V.validate(corrupt);},"treasury over cap is rejected");
    corrupt=C.copy(data);corrupt.Ventures.Companies.venture_1.Troops=[10,10,10];rejects(function(){V.validate(corrupt);},"roster over cap is rejected");
    D.Data=oldData;return {Active=active,Cold=cold,Destroyed=destroyed};
};
