// Public 0.8 contracts and report-time prose; pure state, not native acceptance.
return function(check,rejects) {
    local D=::DynamicCompanyProfile,C=D.Core,K=D.Companies,L=D.Living,F=D.LivingDefs;
    local oldData=D.Data,oldWorld=::World,oldConst=::Const,oldReady=D.Ready,oldLoading=D.Loading;
    local oldStarted=D.Started,oldProviders=D.Providers;
    D.Started=false;D.Providers={dcp_rivals=true};
    foreach(owner in ["dcp","native","dcp_ventures","dcp_living"])
        rejects(function(){::CompanyProfile.registerProvider(owner);},"internal provider namespace is reserved: "+owner);
    check(D.Providers.len()==1,"reserved namespace refusal spends no provider slot");
    for(local i=0;i<8;i++)check(::CompanyProfile.registerProvider("ui_contract_"+i)!=null,"eight external provider namespaces remain available");
    rejects(function(){::CompanyProfile.registerProvider("ui_contract_overflow");},"ninth external provider is refused");
    D.Providers=oldProviders;D.Started=oldStarted;
    ::Const.PlayerBanners <- ["banner_01","banner_02","banner_03","banner_04","banner_05","banner_06","banner_07","banner_08","banner_09","banner_10","banner_11","banner_12","banner_13","banner_14","banner_15","banner_16"];
    ::World={Assets={getName=function(){return "Player Company";},getBanner=function(){return "banner_01";}}};
    D.Data=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);D.Ready=true;D.Loading=false;
    local data=D.Data;
    check(L.open(data),"public profile fixture opens the production resident pool");
    check(K.publish(data.Companies,1,100),"first public report is produced normally");
    local present=function(filter) {
        local report=::CompanyProfile.getCompanies(0,filter),profiles=D.Rivals.profiles(data,report.Rows);
        foreach(profile in L.profiles(data,report.Rows))profiles.push(profile);
        return {Companies=report,Charters=profiles};
    };
    local active=present("active");
    check(active.Companies.Total==16 && active.Charters.len()==15,"fifteen resident identities appear once beside the player");
    local byUID=function(rows,uid) {foreach(row in rows)if(row.UID==uid)return row;return null;};
    foreach(key,saved in data.Rivals.Charters) {
        local profile=byUID(active.Charters,saved.UID);
        check(profile!=null && profile.Charter==key && profile.Background==D.Rivals.Profiles[key].Background && profile.Doctrine==D.Rivals.Profiles[key].Doctrine,
            "living charter preserves its authored background and doctrine: "+key);
    }
    local uid=data.Rivals.Charters.pale_sashes.UID,v=L.resident(data,uid),other=data.Rivals.Charters.iron_measure.UID;
    data.Day=2;v.NoteKind=1;v.NoteIndex=0;v.NoteWork="watch";v.NoteDay=2;L.mirror(data,v);
    data.Day=8;check(K.publish(data.Companies,8,100),"a normal publication captures a completed assignment");
    local published=present("active"),known=byUID(published.Charters,uid);
    check(known.News==F.Assignments.watch.Success[0] && known.NewsDay==2,"published outcome carries its actual dated work");
    v.AssignKind="undead";
    check(byUID(present("active").Charters,uid).News==known.News,"starting another assignment cannot relabel the last published outcome");
    data.Day=9;v.NoteKind=2;v.NoteIndex=1;v.NoteWork="escort";v.NoteDay=9;
    v.Humans=2;v.HumanMilli=40000;v.LastDay=9;v.Phase=L.Rebuilding;L.mirror(data,v,true);
    data.Companies.Records[uid.tostring()].Employer={Name="Unpublished employer",Day=9};
    check(byUID(present("active").Charters,uid).News==known.News,"opening a profile does not reveal a newer private outcome");
    L.finish(data,L.resident(data,other),9,false,1);
    check(K.publish(data.Companies,9,100,true,[other]),"one actually witnessed fate permits an early report");
    local early=present("active");
    check(byUID(early.Charters,uid).News==known.News && byUID(early.Companies.Rows,uid).News.Day==2,"a witnessed update preserves unrelated unpublished news");
    local earlierRow=byUID(published.Companies.Rows,uid),earlyRow=byUID(early.Companies.Rows,uid);
    check(earlyRow.Score==earlierRow.Score-3 && earlyRow.Standing==earlierRow.Standing && earlyRow.Employer==null,"an early bulletin cannot reveal an unrelated force assessment, standing or employer");
    data.Day=10;L.finish(data,v,10,false,1);
    local unpublished=present("active");
    check(byUID(unpublished.Companies.Rows,uid)!=null && byUID(unpublished.Charters,uid).News==known.News,"an unreported terminal outcome stays absent from the older active report");
    data.Day=15;check(K.publish(data.Companies,15,100),"the next ordinary report publishes the terminal outcome");
    local destroyed=present("destroyed"),terminal=byUID(destroyed.Charters,uid);
    check(terminal!=null && terminal.News==F.terminal(1).Text && terminal.NewsDay==10,"terminal prose distinguishes actual fate day from report day");
    local copied=::CompanyProfile.getCompanies(0,"destroyed");copied.Rows[0].News.Day=1;
    check(::CompanyProfile.getCompanies(0,"destroyed").Rows[0].News.Day!=1,"nested public news is detached");
    local bad=C.copy(data.Companies.Current.Rows[0]);
    bad.News={Kind=1,Index=0,Work="watch",Day=16};
    rejects(function(){K.validateView(bad,1,15,data.Companies.NextUID);},"news newer than publication is rejected");
    local endRow=C.copy(byUID(destroyed.Companies.Rows,uid));endRow.News.Work="escort";
    rejects(function(){K.validateView(endRow,1,15,data.Companies.NextUID);},"terminal news cannot pretend to be a current assignment");
    endRow=C.copy(byUID(destroyed.Companies.Rows,uid));endRow.News.Day=5;
    rejects(function(){K.validateView(endRow,1,15,data.Companies.NextUID);},"terminal news cannot move the actual fate date");
    D.Loading=true;check(::CompanyProfile.getCharacter()==null && ::CompanyProfile.getCompanies()==null,"unready public readers refuse without progression");D.Loading=false;
    local character=::CompanyProfile.getCharacter(),before=D.CompactCodec.pack(data).Digest;
    character.Rows[0].Name="Changed detached name";
    check(D.CompactCodec.pack(data).Digest==before && ::CompanyProfile.getCharacter().Rows[0].Name!="Changed detached name","Character is a detached pure read");
    // Exercise the largest filter page through the public producer, with maximum UTF-8 names.
    local board=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},1);board.Day=40;D.Data=board;
    local longName="";for(local i=0;i<48;i++)longName+="ü";
    for(local i=0;i<32;i++) {
        local closed=K.register(board.Companies,"ui_archive","addon",1000+i,i==0 ? longName : "Closed company "+i,"banner_02",1,1000,"closed_"+i);
        check(closed!=null && K.close(board.Companies,closed,40,false,false,true),"bounded disbandment archive admission");
    }
    check(K.publish(board.Companies,40,100),"disbanded companies enter their own published filter");
    local first=::CompanyProfile.getCompanies(0,"disbanded"),second=::CompanyProfile.getCompanies(1,"disbanded"),all=[];
    foreach(row in first.Rows)all.push(row);foreach(row in second.Rows)all.push(row);
    check(first.Total==32 && first.Rows.len()==25 && second.Rows.len()==7,"32 closed rows use two pages without losing entries");
    check(::CompanyProfile.getCompanies(2,"disbanded").Rows.len()==0,"an out-of-range filter page is empty");
    local longShown=false;foreach(row in all)if(row.Name==longName)longShown=true;
    check(longShown && C.text(longName,96)==longName,"a maximum 96-byte Unicode name survives the public board");
    K.validate(board.Companies,1,40);
    local crowded=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);crowded.Day=40;D.Data=crowded;L.open(crowded);
    check(K.publish(crowded.Companies,40,100),"a normal report precedes the unobserved disappearance fixture");
    crowded.Day=41;
    foreach(key,resident in crowded.Living.Residents)check(L.markUnknown(crowded,resident.UID,41),"unknown resident preserves its occupied seat");
    check(::CompanyProfile.getCompanies(0,"active").Total==16 && ::CompanyProfile.getCompanies(0,"unknown").Total==0,"an unpublished missing report does not replace older public standings");
    crowded.Day=47;local missing=L.resident(crowded,crowded.Living.Slots[0]);L.step(crowded,missing,47,null);
    check(missing.LastDay==41 && crowded.Companies.Records[missing.UID.tostring()].MissingDay==41,"calendar accounting cannot invent a later missing observation");
    for(local i=0;i<32;i++) {
        local lost=K.register(crowded.Companies,"ui_unknown","addon",2000+i,"Unresolved external company "+i,"banner_02",1,1000,"lost_"+i);
        check(lost!=null && K.close(crowded.Companies,lost,47),"external unknown detail uses the closed archive");
    }
    for(local i=0;i<8;i++)check(K.register(crowded.Companies,"ui_observed","addon",3000+i,"Observed company "+i,"banner_03",1,1000,"seen_"+i)!=null,"eight external observation rows remain available");
    check(K.count(crowded.Companies)==24 && crowded.Companies.Records.len()==56 && L.activeCount(crowded)==15,"unresolved residents reserve the full private population without becoming vacancies");
    check(K.publish(crowded.Companies,47,100),"maximum mixed report is published within the original budgets");
    K.validate(crowded.Companies,1,47);
    local unknownFirst=::CompanyProfile.getCompanies(0,"unknown"),unknownSecond=::CompanyProfile.getCompanies(1,"unknown"),unknownRows=[];
    foreach(row in unknownFirst.Rows)unknownRows.push(row);foreach(row in unknownSecond.Rows)unknownRows.push(row);
    check(unknownFirst.Total==47 && unknownFirst.Rows.len()==25 && unknownSecond.Rows.len()==22,"fifteen reserved residents and thirty-two archived unknowns paginate without truncation");
    local reserved=0;foreach(row in unknownRows)if(K.reservedUnknown(row)) {
        check(row.Rank==null && row.FateDay==41 && crowded.Companies.Records[row.UID.tostring()].Status=="active","public unknown status is unranked while the private seat stays reserved");reserved++;
    }
    check(reserved==15 && ::CompanyProfile.getCompanies(0,"active").Total==9,"unknown residents leave the ranked standings without opening extra physical or registry slots");
    local unknownProfiles=L.profiles(crowded,unknownRows);
    local unknownFixture={Companies=unknownFirst,Rows=unknownRows,Charters=unknownProfiles};
    // The observed-authored API must use the current 0.8 lease, not copied 0.7 identity flags.
    {
        local hadTactical="Tactical" in getroottable(),oldTactical=hadTactical ? ::Tactical:null,
            hadSerialization="Serialization" in ::MSU,oldSerialization=hadSerialization ? ::MSU.Serialization:null,
            oldOwners=D.CompanyRuntime.Owners;
        ::MSU.Serialization <- {IsSaving=false,IsLoading=false};
        ::Tactical <- {State=null,isActive=function(){return false;}};
        local player={isAlive=function(){return true;},isAbleToSee=function(p){return true;},getTile=function(){return {getDistanceTo=function(t){return 1;}};}};
        local world={m={CombatProperties=null},isInLoadingScreen=function(){return false;},getCombatStartTime=function(){return 0;},getPlayer=function(){return player;}};
        ::World={State=world,Flags=flags(),Assets={getName=function(){return "Player Company";},getBanner=function(){return "banner_01";}},getTime=function(){return {Days=40};},FactionManager={getFaction=function(id){return null;}}};
        D.Data=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);D.Data.Day=40;D.CompanyRuntime.Owners={};
        L.open(D.Data);local observedUID=D.Data.Rivals.Charters.pale_sashes.UID;
        check(L.beginLease(D.Data,observedUID,44,40,0),"observed resident fixture uses the real current lease producer");
        local resident=L.resident(D.Data,observedUID),nativeFlags=flags();
        nativeFlags.set("IsMercenaries",true);nativeFlags.set("DCP.CompanyUID",observedUID);nativeFlags.set("DCP.Charter","pale_sashes");nativeFlags.set("DCP.LeaseGeneration",resident.LeaseGen);
        local party={Reads=0,AfterName=null,getID=function(){return 44;},getFlags=function(){return nativeFlags;},isAlive=function(){return true;},isInCombat=function(){return false;},
            isHiddenToPlayer=function(){return false;},isAlliedWithPlayer=function(){return true;},getTile=function(){return {};},getName=function(){this.Reads++;if(this.AfterName!=null)this.AfterName();return "The Pale Sashes";},getBanner=function(){return "banner_01";},getFaction=function(){return 0;}};
        ::World.getEntityByID <- function(id){return id==44 ? party:null;};D.CompanyRuntime.Owners[observedUID.tostring()]<-nativeFlags;
        C.validate(D.Data);local digest=D.CompactCodec.pack(D.Data).Digest,generation=resident.LeaseGen;
        local observed=::CompanyProfile.getObservedEncounters();
        check(observed!=null && observed.Rows.len()==1 && observed.Rows[0].UID==observedUID && D.LivingRuntime.leased(party)==observedUID,"current physical charter remains available through the observed API");
        nativeFlags.set("DCP.LeaseGeneration",generation-1);party.Reads=0;
        check(D.LivingRuntime.leased(party)==null && ::CompanyProfile.getObservedEncounters().Rows.len()==0 && party.Reads==0,"a stale generation cannot expose current encounter text");nativeFlags.set("DCP.LeaseGeneration",generation);
        resident.LeaseGen++;
        check(::CompanyProfile.getObservedEncounters().Rows.len()==0,"a replaced resident generation invalidates still-matching charter flags");resident.LeaseGen=generation;
        resident.Phase=L.Working;
        check(::CompanyProfile.getObservedEncounters().Rows.len()==0,"an offscreen resident cannot appear as a current physical encounter");resident.Phase=L.Physical;
        resident.PartyID=45;
        check(::CompanyProfile.getObservedEncounters().Rows.len()==0,"a replaced resident native party invalidates the old observed binding");resident.PartyID=44;
        nativeFlags.set("IsMercenaries",false);
        check(::CompanyProfile.getObservedEncounters().Rows.len()==0,"a party that is no longer native mercenaries is not an authored encounter");nativeFlags.set("IsMercenaries",true);
        party.AfterName=function(){nativeFlags.set("DCP.LeaseGeneration",generation-1);};
        check(::CompanyProfile.getObservedEncounters()==null,"a lease changed by a native getter invalidates the entire encounter snapshot");party.AfterName=null;nativeFlags.set("DCP.LeaseGeneration",generation);
        local living=D.Data.Living;party.AfterName=function(){D.Data.Living=clone living;};
        check(::CompanyProfile.getObservedEncounters()==null,"a replaced living state owner invalidates the entire encounter snapshot");party.AfterName=null;D.Data.Living=living;
        observed=::CompanyProfile.getObservedEncounters();observed.Rows[0].Name="Detached edit";
        check(::CompanyProfile.getObservedEncounters().Rows[0].Name=="The Pale Sashes" && D.CompactCodec.pack(D.Data).Digest==digest,"observed current-lease reads remain detached without advancing saved state");
        D.CompanyRuntime.Owners=oldOwners;
        if(hadTactical)::Tactical=oldTactical;else delete ::Tactical;
        if(hadSerialization)::MSU.Serialization=oldSerialization;else delete ::MSU.Serialization;
    }
    D.Data=oldData;::World=oldWorld;::Const=oldConst;D.Ready=oldReady;D.Loading=oldLoading;
    return {Active=active,Published=published,Early=early,Unpublished=unpublished,Destroyed=destroyed,Disbanded={Companies=first,Rows=all,Charters=[]},Unknown=unknownFixture};
};
