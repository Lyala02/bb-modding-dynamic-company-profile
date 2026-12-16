// Company identity and public outcome admission; no game or NE producer needed.
return function(root,check,rejects,provider) {
    local D=::DynamicCompanyProfile,C=D.Core,R=D.Rivals,K=D.Companies;
    local oldData=D.Data,oldDay=::TestDay,oldEpoch=D.Epoch,oldWorld=::World,oldLoading=D.Loading;
    D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});D.Ready=true;D.Loading=false;D.Epoch++;
    ::TestDay=1;
    ::World={Flags=oldWorld.Flags,getTime=function(){return {Days=::TestDay};},Assets=oldWorld.Assets};
    // Public honour progress refusals are also side-effect free. Compare the
    // complete deterministic encoded payload, not only its short digest.
    local rawState=function(){local packed=D.CompactCodec.pack(D.Data,"tags"),text="";foreach(chunk in packed.Chunks)text+=chunk;return text;};
    local progressContext=provider.getContext();::TestDay=2;
    local progressBefore=rawState();
    check(!provider.setProgress(progressContext,"witness",0) && rawState()==progressBefore,"unchanged zero progress neither creates a slot nor observes a new day");
    rejects(function(){provider.setProgress(progressContext,"unknown",1);},"unknown owned honour is refused");
    check(rawState()==progressBefore,"unknown honour refusal leaves the complete encoded state unchanged");
    rejects(function(){provider.setProgress(progressContext,"witness",-1);},"negative honour progress is refused");
    check(rawState()==progressBefore,"invalid progress value leaves the complete encoded state unchanged");
    check(!provider.setProgress(progressContext-1,"witness",1) && rawState()==progressBefore,"stale honour context refuses without observing time");
    check(!provider.setProgress(progressContext.tofloat(),"witness",1) && rawState()==progressBefore,"noninteger honour context refuses without mutation");
    D.Loading=true;check(!provider.setProgress(progressContext,"witness",1) && rawState()==progressBefore,"loading honour context refuses without mutation");D.Loading=false;
    check(provider.setProgress(progressContext,"witness",3) && D.Data.Progress.example_witness==3 && D.Data.Day==2,"first valid absolute progress records the current observation day");
    check(D.Data.Honours.example_witness.Day==2,"a newly earned honour receives its actual first-earned date");
    ::TestDay=3;progressBefore=rawState();
    rejects(function(){provider.setProgress(progressContext,"witness",2);},"decreasing honour progress is refused");
    check(rawState()==progressBefore,"decreasing progress does not change day, progress or honour ledger bytes");
    check(!provider.setProgress(progressContext,"witness",3) && rawState()==progressBefore,"repeated absolute progress is idempotent across a later observed day");
    check(provider.setProgress(progressContext,"witness",4) && D.Data.Progress.example_witness==4 && D.Data.Day==3 && D.Data.Honours.example_witness.Day==2,"higher absolute progress changes value without rewriting the first-earned date");
    local progressFlags=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(D.Data),progressFlags);
    D.Data=D.Persistence.read(progressFlags);D.Epoch++;::TestDay=4;progressBefore=rawState();
    check(!provider.setProgress(progressContext,"witness",5) && rawState()==progressBefore,"pre-reload progress context remains stale after actual MSU reload");
    check(!provider.setProgress(provider.getContext(),"witness",4) && rawState()==progressBefore,"fresh-context repeated value preserves the complete reloaded state");
    check(provider.setProgress(provider.getContext(),"witness",5) && D.Data.Honours.example_witness.Day==2,"fresh context can advance progress while retaining the original achievement date");
    D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});::TestDay=2;
    for(local i=0;i<10;i++)D.Data.Progress["absent_historical_"+i]<-1;
    C.validate(D.Data);progressBefore=rawState();
    rejects(function(){provider.setProgress(provider.getContext(),"witness",1);},"a new progress record refuses when ten retained slots are occupied");
    check(rawState()==progressBefore,"progress capacity refusal changes neither time nor retained records");
    D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});::TestDay=2;
    for(local i=0;i<19;i++) {
        local id="retained_"+i;
        D.Data.Honours[id]<-{ID=id,Owner="absent",Name="Retained honour "+i,Description="A first achievement from an absent provider.",Tier="Common",Icon="ui/icons/bravery.png",Day=1};
    }
    C.validate(D.Data);progressBefore=rawState();
    rejects(function(){provider.setProgress(provider.getContext(),"witness",3);},"a newly earned honour refuses when the retained ledger is full");
    check(rawState()==progressBefore && !("example_witness" in D.Data.Progress),"honour ledger refusal commits neither partial progress nor a new day");
    D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});::TestDay=1;
    // Actual narrow Squirrel VM signed-byte behavior, rather than Python text.
    local unicode="Jürgen Łukasz 李 😀",signed=false;
    foreach(c in unicode)if(c<0)signed=true;
    check(signed,"the native narrow VM exposes signed UTF-8 bytes");
    check(C.text(unicode)==unicode && D.Runtime.clean(unicode)==unicode,"valid UTF-8 survives public admission and native-name cleaning");
    check(D.Runtime.clean("[Jürgen] <Li>")==" Jürgen   Li ","native markup is stripped without erasing the name");
    check(D.Runtime.clean("A😀B",4)=="A" && D.Runtime.clean("A😀B",5)=="A😀","native byte caps never split a code point");
    check(D.Runtime.clean("Jürgen",3)=="Jü","two-byte native truncation keeps a valid prefix");
    local bytes=function(values){local s="";foreach(v in values)s+=format("%c",v);return s;};
    foreach(values in [[0x80],[0xc0,0xaf],[0xc2],[0xe0,0x80,0x80],[0xed,0xa0,0x80],[0xf4,0x90,0x80,0x80],[0xf5,0x80,0x80,0x80],[0xc2,0x85],[0xe2,0x80,0xa8],[0x7f],[0x1f]]) {
        local bad=bytes(values);rejects(function(){C.text(bad);},"malformed or control text is refused");
    }
    rejects(function(){C.id("über");},"semantic IDs remain lowercase ASCII");
    local title="";for(local i=0;i<48;i++)title+="ü";
    check(title.len()==96 && C.text(title,96)==title,"96-byte UTF-8 title bound is exact");
    rejects(function(){C.text(title+"x",96);},"text bound remains bytes rather than character count");
    local uid=C.member(D.Data,unicode,true),person={UID=uid,Name=unicode,DossierUID=3001};
    local text="The company paid for a village's winter timber after its men had used the stacked boards to cross the flooded yard. The carpenter counted the missing planks in front of the captain; nobody disputed the count. The cost was entered against the company, and the men carried on with their march.";
    local context=provider.getContext(),first={Instance="pilot_shared_cost",Title="The timber account",Text=text,Participants=[person]};
    check(provider.recordStory(context,first),"a settled collective outcome is admitted through API 1");
    local firstDay=D.Data.History[0].Day,firstFlags=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(D.Data),firstFlags);
    ::TestDay=2;local before=D.CompactCodec.pack(D.Data).Digest;
    check(!provider.recordStory(context,first) && D.CompactCodec.pack(D.Data).Digest==before,"duplicate refusal does not change the day or saved data");
    local invalid={Instance="unknown_participant",Title="Invalid",Text="Not an admitted member.",Participants=[{UID=uid+1,Name="Never observed",DossierUID=null}]};
    rejects(function(){provider.recordStory(context,invalid);},"unallocated participant refuses before admission");
    check(D.CompactCodec.pack(D.Data).Digest==before,"invalid participant refusal leaves no partial story or clock update");
    C.member(D.Data,"Renamed in the present",false,uid);
    check(::CompanyProfile.getChronicle(0,"stories").Rows[0].Participants[0].Name==unicode,"observed historical names do not follow a present rename");
    local detached=::CompanyProfile.getChronicle(0,"stories");detached.Rows[0].Participants[0].Name="Changed copy";
    check(D.Data.History[0].Participants[0].Name==unicode,"public participant reads are detached");
    // Prune visible details without reclaiming accepted outcome IDs.
    for(local i=0;i<600;i++)C.row(D.Data,"stories","Later account "+i,"A later ordinary record.");
    check(D.Data.History.len()==512 && D.Data.History[0].ID>1,"older visible detail is pruned within the same fixed budget");
    before=D.CompactCodec.pack(D.Data).Digest;
    check(!provider.recordStory(context,first) && D.CompactCodec.pack(D.Data).Digest==before,"pruned story keeps duplicate protection without reconstructing its text");
    for(local i=1;i<128;i++)check(provider.recordStory(context,{Instance="settled_"+i,Title="Settled company outcome",Text="A distinct outcome with a stable publication ID.",Participants=[]}),"admit a bounded distinct outcome");
    ::TestDay=3;before=D.CompactCodec.pack(D.Data).Digest;
    check(!provider.recordStory(context,{Instance="overflow",Title="No room",Text="A producer must report this refusal honestly.",Participants=[]}),"the 129th provider outcome is refused");
    check(D.CompactCodec.pack(D.Data).Digest==before,"capacity refusal has no saved-state mutation");
    check(!provider.recordStory(context,first),"an old duplicate is still refused after capacity is full");
    D.Loading=true;check(provider.getContext()==null && !provider.recordStory(context,first),"loading offers no valid admission context");D.Loading=false;
    local fullFlags=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(D.Data),fullFlags);
    D.Data=D.Persistence.read(fullFlags);D.Epoch++;
    before=D.CompactCodec.pack(D.Data).Digest;
    check(!provider.recordStory(context,first) && provider.getContext()!=context,"fresh-context reload rejects the previous epoch");
    check(!provider.recordStory(provider.getContext(),first) && D.CompactCodec.pack(D.Data).Digest==before,"reload retains all 128 accepted IDs including pruned text");
    // An actual MSU snapshot rollback removes future IDs and preserves names/dates.
    D.Data=D.Persistence.read(firstFlags);D.Epoch++;
    local row=::CompanyProfile.getChronicle(0,"stories").Rows[0];
    check(row.Day==firstDay && row.Participants[0].Name==unicode && row.Text==text,"rollback restores the exact observed name, date and outcome");
    check(!provider.recordStory(provider.getContext(),first),"rollback snapshot keeps its own accepted story");
    check(provider.recordStory(provider.getContext(),{Instance="settled_1",Title="After rollback",Text="The future outcome is absent from this earlier campaign.",Participants=[]}),"a rolled-back future ID is not borrowed from another timeline");
    // Authored charter prose attaches through exact owner/UID bindings only.
    local data=C.fresh(1),rows=[],names={};data.Day=70;
    foreach(design in R.Designs) {
        local charter=data.Rivals.Charters[design.Key];charter.UID=20+rows.len();
        rows.push({UID=charter.UID,Owner=R.Owner,Name=design.Name});
        names[design.Name]<-true;
    }
    local profiles=R.profiles(data,rows);
    check(profiles.len()==4 && names.len()==4,"all four existing charter identities have authored profiles");
    foreach(profile in profiles) {
        C.text(profile.Background);C.text(profile.Doctrine);C.text(profile.Practice);
        check(profile.Background.len()>=100 && profile.Doctrine.len()>50 && profile.Practice.len()>50,"charter background, doctrine and practice are substantive bounded prose");
    }
    local observed=R.profiles(data,[{UID=rows[0].UID,Owner=R.Owner,Name="A later observed name"}]);
    check(observed.len()==1 && observed[0].Background==profiles[0].Background,"charter identity is not matched by display name");
    check(R.profiles(data,[{UID=999,Owner=R.Owner,Name=rows[0].Name},{UID=rows[0].UID,Owner="foreign",Name=rows[0].Name}]).len()==0,"same name and foreign ownership cannot acquire a built-in profile");
    observed[0].Background="Changed copy";
    check(R.profiles(data,[rows[0]])[0].Background!="Changed copy","authored profile projections are detached");
    check(R.profiles(C.fresh(1),[]).len()==0,"pending charter identities do not create report rows");
    local board=K.fresh(1);
    foreach(row in rows) {
        local id=K.register(board,R.Owner,"addon",row.UID,row.Name,"",1,1000,R.Designs[rows.find(row)].Key);
        row.UID=id;data.Rivals.Charters[R.Designs[rows.find(row)].Key].UID=id;
    }
    K.publish(board,70,2000);
    local query=K.query(board,0,"active"),charters=R.profiles(data,query.Rows);
    check(charters.len()==4 && query.Rows.len()==5,"presentation uses the existing published board without extra parties");
    local people=[person];
    for(local i=1;i<24;i++) {
        local name="Brother "+i+" with a deliberately long observed family name from the western road";
        local member=C.member(D.Data,name,true);people.push({UID=member,Name=name,DossierUID=null});
    }
    local longText="";while(longText.len()<600)longText+="The quartermaster read the account aloud before putting the roll back in its case. ";
    longText=longText.slice(0,600);
    check(provider.recordStory(provider.getContext(),{Instance="long_reading_fixture",Title="The full company account",Text=longText,Participants=people}),"maximum-length collective text with 24 observed participants is admitted");
    local longRow=::CompanyProfile.getChronicle(0,"stories").Rows[0];
    check(longRow.Text.len()==600 && longRow.Participants.len()==24,"production reading fixture reaches both text and per-row participant bounds");
    local fixtures={Charters=charters,Companies=query,LongRow=longRow,ParticipantName=unicode};
    D.Data=oldData;::TestDay=oldDay;D.Epoch=oldEpoch;::World=oldWorld;D.Loading=oldLoading;
    return fixtures;
};
