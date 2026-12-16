// Declared maximum plain-data fixture. This does not claim natural/native earning.
return function(check,rejects) {
    local D=::DynamicCompanyProfile,C=D.Core,K=D.Companies,L=D.Living;
    function fill(prefix,size,index) {
        local value=prefix+format("%06d",index);
        while(value.len()<size)value+="x";
        return value;
    }
    function flagBox() {return {m={},has=function(k){return k in this.m;},get=function(k){return k in this.m ? this.m[k] : false;},set=function(k,v){this.m[k]<-v;},remove=function(k){if(k in this.m)delete this.m[k];}};}
    local data=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);
    data.Day=100;
    // 64 current members plus 64 retained direct-fatality UIDs.
    data.NextUID=128;data.Counters.founders=64;data.Counters.hires=64;data.Counters.fallen=64;data.Counters.peak_roster=64;
    for(local i=65;i<=128;i++)data.Members[i.tostring()]<-{UID=i,Name=fill("member_",96,i),Joined=1,DossierUID=2000+i};
    data.NextBattle=100;data.LastBattle=100;
    data.Counters.battles=100;data.Counters.victories=100;data.Counters.casualty_free=100;data.Counters.best_streak=100;
    data.Counters.contracts=20;data.Counters.completed=20;
    // Exactly 512 rows and exactly 1,024 participant snapshots, jointly saturated.
    for(local i=0;i<512;i++) {
        local people=[];
        local count=i<42 ? 24 : i==42 ? 16 : 0;
        for(local j=0;j<count;j++)people.push({UID=65+j,Name=fill("snapshot_",96,i*24+j),DossierUID=5000+i*24+j});
        C.row(data,"stories",fill("title_",96,i),fill("body_",600,i),people,fill("owner_",80,i%8));
    }
    for(local i=0;i<8;i++) {
        local keys={};for(local j=0;j<128;j++)keys[fill("key_",80,i*128+j)]<-true;
        data.ProviderKeys[fill("provider_",80,i)]<-keys;
    }
    for(local i=0;i<19;i++) {
        local id=fill("honour_",80,i);
        data.Honours[id]<-{ID=id,Name=fill("honour_name_",96,i),Description=fill("description_",240,i),Tier="Mythical",Icon=fill("ui/",156,i)+".png",Owner=fill("provider_",80,i%8),Day=100};
    }
    for(local i=0;i<10;i++)data.Progress[fill("progress_",80,i)]<-C.Max;
    local ch=data.Character;
    for(local i=1;i<=64;i++)ch.Deaths.push(i);
    ch.Quartermasters=30;ch.Paychest=100;ch.Blood=100;ch.LastBattle=100;
    foreach(family in D.Character.Families) {
        local row=D.Character.row(data,family);row.Kills=1000000;row.Wins=1000000;row.Earned=99;
        for(local i=0;i<6;i++)ch.Recent[family].push({Day=95+i,Rout=i%2==0});
    }
    ch.LastFear={Family="beasts",Start=60,End=74,Reason="time"};ch.ImmuneUntil=88;
    ch.Fear={Family="undead",Start=99,Expiry=113,Wins=1};
    check(L.open(data),"storage opens fifteen resident identities");
    // Four authored terminal entries are pinned. Twenty-eight other endings fill the archive.
    local authored=[];foreach(k,v in data.Living.Residents)if(v.Charter!="")authored.push(v.UID);
    foreach(uid in authored)L.finish(data,L.resident(data,uid),100,false,1);
    for(local slot=0;slot<4;slot++) {
        local v=L.create(data,slot,100,"disciplined_generalists","",fill("replacement_",96,slot),"banner_02");
        check(v!=null,"storage replaces ended charter with a new UID");data.Living.SlotFree[slot]=null;
    }
    for(local i=0;i<28;i++) {
        L.finish(data,L.resident(data,data.Living.Slots[4]),100,false,1);
        local v=L.create(data,4,100,"disciplined_generalists","",fill("archive_replacement_",96,i),"banner_03");
        check(v!=null,"storage retains bounded procedural succession");data.Living.SlotFree[4]=null;
    }
    // Full carry state and all finite current fields, including reports' dated News.
    foreach(k,v in data.Living.Residents) {
        v.Treasury=L.TreasuryCap;v.XP=L.XpCap;v.Tier=2;v.LeaseGen=1000000;
        v.LastPlace=1000+v.Slot;v.LastRepresented=100;v.LastDay=100;
        v.Loot={Money=20000,ArmorParts=20000,Medicine=20000,Ammo=20000,Inventory=[]};
        for(local i=0;i<16;i++)v.Loot.Inventory.push(fill("supplies/",96,i+v.UID*16));
        if(v.Phase<L.Destroyed) {
            v.Name=fill("resident_",96,v.UID);
            v.NoteKind=1;v.NoteIndex=v.UID%3;v.NoteWork="escort";v.NoteDay=100;
            v.AssignKind="patrol";v.AssignSeq=100;v.AssignStart=100;v.AssignDue=104;
            v.AssignFrom=1000+v.Slot;v.AssignTo=2000+v.Slot;
        }
        // Saturate the new private/public captain graph at the same time as
        // the older core caps. Seven distinct allocated people give six full
        // succession descriptors; names are the maximum 80 UTF-8 bytes.
        local persons=[];
        for(local i=0;i<7;i++)persons.push(data.Living.NextPerson++);
        local personName=function(uid){local name=format("%06d",uid);for(local i=0;i<37;i++)name+="ü";return name;};
        v.Captain.PersonUID=persons[6];v.Captain.Name=personName(persons[6]);v.Captain.Day=100;v.Captain.Provenance="reported";
        v.History=[];
        for(local i=0;i<6;i++)D.Captains.push(v,D.Captains.entry("appointment",100,"reported",persons[i+1],personName(persons[i+1]),persons[i],personName(persons[i]),null,"succeeded"));
        if(v.Phase<L.Destroyed){v.Cohort=[];for(local i=0;i<v.Humans;i++)v.Cohort.push(20);v.Captain.CohortAt=0;}
        check(v.Captain.Name.len()==80 && v.History.len()==6,"storage reaches maximum UTF-8 captain names and six private descriptors");
        L.mirror(data,v);
        local r=data.Companies.Records[k];r.Employer={Name=fill("employer_",96,v.UID),Day=100};r.Region={Name=fill("region_",96,v.UID),Day=100};
    }
    // Sixty external lifetime keys coexist with the four pinned authored keys.
    for(local i=0;i<60;i++)data.Companies.Keys[fill("external_",80,i)+":"+fill("key_",80,i)]<-++data.Companies.NextUID;
    for(local i=0;i<8;i++) {
        local uid=K.register(data.Companies,"native","native",9000+i,fill("observed_",96,i),"banner_04",100,1000000);
        check(uid!=null,"storage adds eight shared external observations");
        local r=data.Companies.Records[uid.tostring()];r.Employer={Name=fill("observed_employer_",96,i),Day=100};r.Region={Name=fill("observed_region_",96,i),Day=100};
    }
    data.Living.Cursor=100;K.publish(data.Companies,100,C.Max);
    data.Day=107;K.publish(data.Companies,107,C.Max);
    check(data.History.len()==512 && data.Members.len()==64 && data.ProviderKeys.len()==8,"storage joint core caps reached");
    local snapshots=0;foreach(row in data.History)snapshots+=row.Participants.len();
    check(snapshots==1024 && data.Honours.len()==19 && data.Progress.len()==10,"storage participant and honour caps reached");
    check(data.Companies.Records.len()==56 && K.count(data.Companies)==24 && data.Living.Residents.len()==47,"storage joint live/archive caps reached");
    check(data.Companies.Keys.len()==64 && K.externalKeys(data.Companies)==60,"storage independent external tombstone cap reached");
    check(data.Companies.Current.Rows.len()==56 && data.Companies.Previous.Rows.len()==56,"storage both full reports retained");
    local privateCaptains=0,privateDescriptors=0,reportCaptains=0,reportDescriptors=0;
    foreach(k,v in data.Living.Residents){privateCaptains++;privateDescriptors+=v.History.len();check(v.Captain.Name.len()==80,"storage captain name stays at the UTF-8 byte bound");}
    foreach(report in [data.Companies.Previous,data.Companies.Current])foreach(row in report.Rows)if(row.Captain!=null){reportCaptains++;reportDescriptors+=row.History.len();check(row.History.len()==6 && row.Captain.Name.len()==80,"storage published captain projection keeps all six entries and its full name");}
    check(privateCaptains==47 && privateDescriptors==282 && reportCaptains==94 && reportDescriptors==564,"storage jointly fills private/archive and both retained captain reports");
    C.validate(data);
    local packed=D.CompactCodec.pack(data);D.Persistence.checkPacked(packed);
    check(packed.Chunks.len()<=64 && packed.Tokens<=120000,"storage compact envelope bounds");
    foreach(chunk in packed.Chunks)check(chunk.len()<=16384,"storage complete UTF8 chunk bound");
    local dictionaries={Frequencies={},Shapes={}};D.CompactCodec.visit(data,dictionaries);
    check(dictionaries.Frequencies.len()<=32768 && dictionaries.Shapes.len()<=1024,"storage string and shape dictionaries bounded independently");
    local f=flagBox();D.Mod.Serialization.flagSerialize("Company",packed,f);
    check(f.m.len()<65535,"storage native flag capacity independent of compact token capacity");
    // Actual MSU reads consume their owned flag entries. Each load receives a
    // fresh copy of the original saved flags, just as a native save load does.
    local nativeFlagCount=f.m.len(),savedFlags=C.copy(f.m);
    local freshFlags=function(){local copy=flagBox();copy.m=C.copy(savedFlags);return copy;};
    local restored=D.Persistence.read(freshFlags()),again=D.CompactCodec.pack(restored);
    check(again.Digest==packed.Digest && again.Tokens==packed.Tokens && again.Chunks.len()==packed.Chunks.len(),"storage full MSU roundtrip canonical digest");
    foreach(i,chunk in packed.Chunks)check(again.Chunks[i]==chunk,"storage full MSU roundtrip exact canonical bytes");
    local bad=freshFlags(),deleted=null;
    foreach(k,v in bad.m)if(k.find(".data.")!=null){deleted=k;delete bad.m[k];break;}
    check(deleted!=null && !(deleted in bad.m) && bad.m.len()==nativeFlagCount-1,"storage negative control removes one actual saved data flag");
    rejects(function(){D.Persistence.read(bad);},"storage saturated truncated envelope refused");
    local future=C.copy(data);C.row(future,"stories","Future state","A later state must not leak into rollback.");
    check(D.CompactCodec.pack(D.Persistence.read(freshFlags())).Digest==packed.Digest,"storage full saved rollback ignores future ledger");
    // Alternative valid branch: every resident is unresolved, so all fifteen
    // MissingDay fields and both full public unknown reports are populated.
    local unresolved=C.copy(data),missing=0;
    foreach(k,v in unresolved.Living.Residents)if(v.Phase<L.Destroyed) {
        check(L.markUnknown(unresolved,v.UID,107),"storage marks saturated resident unknown");missing++;
    }
    unresolved.Day=114;K.publish(unresolved.Companies,114,C.Max);
    unresolved.Day=121;K.publish(unresolved.Companies,121,C.Max);
    C.validate(unresolved);
    local unknownPacked=D.CompactCodec.pack(unresolved);D.Persistence.checkPacked(unknownPacked);
    check(missing==15 && unresolved.Companies.Records.len()==56 && unresolved.Companies.Current.Rows.len()==56 && unresolved.Companies.Previous.Rows.len()==56,
        "storage unknown-date branch retains joint registry and report caps");
    check(unknownPacked.Chunks.len()<=64 && unknownPacked.Tokens<=120000,"storage saturated unknown branch stays within compact bounds");
    local unknownFlags=flagBox();D.Mod.Serialization.flagSerialize("Company",unknownPacked,unknownFlags);local unknownNativeFlagCount=unknownFlags.m.len();
    check(unknownNativeFlagCount<65535,"storage unknown branch native flag count remains bounded");
    local unknownLoaded=D.Persistence.read(unknownFlags),unknownAgain=D.CompactCodec.pack(unknownLoaded),unknownRows=0;
    foreach(row in unknownLoaded.Companies.Current.Rows)if(row.Status=="unknown")unknownRows++;
    check(unknownRows==15 && unknownAgain.Digest==unknownPacked.Digest,"storage actual MSU roundtrip preserves all unknown dates and canonical data");
    foreach(i,chunk in unknownPacked.Chunks)check(unknownAgain.Chunks[i]==chunk,"storage unknown MSU roundtrip exact canonical bytes");
    print("SATURATED_UNKNOWN residents=15 records=56 reports=56+56 flags="+unknownNativeFlagCount+" chunks="+unknownPacked.Chunks.len()+" tokens="+unknownPacked.Tokens+"\n");
    print("SATURATED_STORAGE rows=512 participants=1024 members=64 residents=47 records=56 reports=56+56 captains=47+94 descriptors=282+564 utf8NameBytes=80 keys=64 providers=8x128 flags="+nativeFlagCount+" chunks="+packed.Chunks.len()+" tokens="+packed.Tokens+" strings="+dictionaries.Frequencies.len()+" shapes="+dictionaries.Shapes.len()+"\n");
};
