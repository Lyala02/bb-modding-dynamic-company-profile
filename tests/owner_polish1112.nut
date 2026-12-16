// Production callback boundaries; deliberate synchronous reentrancy, no native-game claim.
return function(check,rejects,roster,provider) {
    local D=::DynamicCompanyProfile,R=D.Runtime,C=D.Core,oldWorld=::World,oldTactical=::Tactical;
    local oldData=D.Data,oldEpoch=D.Epoch,oldReady=D.Ready,oldLoading=D.Loading,oldOwners=R.MemberOwners;
    local oldRefreshed=R.RefreshedDay,oldRoster=roster.All,hadDossier="Dossier" in getroottable(),oldDossier=hadDossier ? ::Dossier:null;
    local equal=null;
    equal=function(a,b) {
        if(typeof a!=typeof b)return false;
        if(typeof a!="table" && typeof a!="array")return a==b;
        if(a.len()!=b.len())return false;
        foreach(k,v in a)if((typeof a=="table" && !(k in b)) || !equal(v,b[k]))return false;
        return true;
    };
    local replacement=null,actor=null,actorFlags=null,otherFlags=null,owners=null;
    local reset=function() {
        ::DynamicCompanyProfile=D;D.Runtime=R;D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});
        D.Epoch=41;D.Ready=true;D.Loading=false;R.MemberOwners={};R.RefreshedDay=null;
        ::World={Flags=flags(),Assets={getBusinessReputation=function(){return 100;}},getTime=function(){return {Days=2};},getPlayerRoster=function(){return roster;}};
        ::Tactical={isActive=function(){return false;}};
        replacement=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},19);
        actorFlags=flags();otherFlags=flags();owners=R.MemberOwners;
        actor={CurrentFlags=actorFlags,getFlags=function(){return this.CurrentFlags;},getName=function(){return "Current brother";},
            isGuest=function(){return false;},isPlayerControlled=function(){return true;},isAlive=function(){return true;}};
        roster.All=[actor];::Dossier<-{get=function(b){return {UID=701};}};
    };
    local replace=function(axis) {
        if(axis=="data")D.Data=replacement;
        else if(axis=="epoch")D.Epoch++;
        else if(axis=="flags")::World.Flags=flags();
        else if(axis=="world"){local world=clone ::World;::World=world;}
        else if(axis=="module"){local module=clone D;module.Data=replacement;::DynamicCompanyProfile=module;}
        else if(axis=="runtime")D.Runtime=clone R;
        else if(axis=="loading")D.Loading=true;
        else if(axis=="unready")D.Ready=false;
        else if(axis=="actor_flags")actor.CurrentFlags=otherFlags;
        else if(axis=="member_owners")R.MemberOwners={};
        else if(axis=="roster")roster.All=[];
        else if(axis=="assets")::World.Assets={getBusinessReputation=function(){return 200;}};
        else {D.Data=replacement;D.Epoch++;::World.Flags=flags();D.Ready=false;D.Loading=true;}
    };
    local axes=["data","epoch","flags","world","module","runtime","loading","unready","full"];
    local unchanged=function(data,before,newBefore,flagsBefore,otherBefore,label) {
        check(equal(data,before) && equal(replacement,newBefore),label+": both campaign payloads unchanged");
        check(equal(actorFlags.m,flagsBefore) && equal(otherFlags.m,otherBefore),label+": both actor flag holders unchanged");
    };
    foreach(axis in ["data","epoch","flags","world","module","runtime","loading","unready","full","actor_flags","member_owners","roster"])
        foreach(throws in [false,true]) {
            reset();local data=D.Data,before=C.copy(data),newBefore=C.copy(replacement),flagBefore=C.copy(actorFlags.m),otherBefore=C.copy(otherFlags.m);
            ::Dossier.get=function(b){replace(axis);if(throws)throw "replacement provider failure";return {UID=702};};
            local result=R.uid(actor),label="UID "+axis+(throws ? " throw" : " return");
            check(result==null,label+": stale read refuses with null");
            unchanged(data,before,newBefore,flagBefore,otherBefore,label);
            check(owners.len()==0,label+": captured membership owners unchanged");
        }
    reset();local uid=R.uid(actor,true);
    check(uid==1 && actorFlags.get("DCP.UID")==1 && D.Data.Members["1"].DossierUID==701 && D.Data.Counters.founders==1,"normal provider retains separate company and Dossier identities");
    ::Dossier.get=function(b){throw "same-owner optional failure";};
    check(R.uid(actor)==uid && D.Data.Members["1"].DossierUID==701 && D.Data.Counters.hires==0,"same-owner provider failure preserves current UID and saved Dossier link");
    ::Dossier.get=function(b){return null;};
    check(R.uid(actor)==uid && D.Data.Members["1"].DossierUID==701,"same-owner unavailable career preserves saved link");
    delete ::Dossier;
    check(R.uid(actor)==uid && D.Data.Members["1"].DossierUID==null,"absent optional provider preserves UID and clears current link");
    reset();uid=R.uid(actor,true);local retained=D.Data,retainedBefore=C.copy(retained),expectedFlags=C.copy(actorFlags.m);
    expectedFlags["DCP.UID"]=23;
    ::Dossier.get=function(b){actorFlags.set("DCP.UID",23);return {UID=702};};
    check(R.uid(actor)==null && equal(retained,retainedBefore) && equal(actorFlags.m,expectedFlags),"same flag holder identity change refuses without overwriting callback-owned identity");
    // Refresh must stop before departure/owner cleanup after an existing actor refuses.
    foreach(throws in [false,true]) {
        reset();::World.getTime=function(){return {Days=1};};R.uid(actor,true);C.member(D.Data,"Not yet reconciled",true);
        local data=D.Data,before=C.copy(data),newBefore=C.copy(replacement),flagBefore=C.copy(actorFlags.m),otherBefore=C.copy(otherFlags.m);
        ::Dossier.get=function(b){replace("full");if(throws)throw "replacement refresh failure";return {UID=702};};
        R.refresh();unchanged(data,before,newBefore,flagBefore,otherBefore,"full refresh UID refusal");
        check(R.RefreshedDay==null && owners.len()==1,"refused refresh does not clean captured members or mark completion");
    }
    foreach(axis in axes)foreach(throws in [false,true]) {
        reset();local data=D.Data,before=C.copy(data),newBefore=C.copy(replacement),flagBefore=C.copy(actorFlags.m),otherBefore=C.copy(otherFlags.m);
        ::World.getTime=function(){replace(axis);if(throws)throw "replacement refresh clock failure";return {Days=2};};
        R.refresh();unchanged(data,before,newBefore,flagBefore,otherBefore,"refresh day "+axis);
        check(R.RefreshedDay==null,"stale refresh clock does not mark completion");
    }
    foreach(writer in ["story","progress"])foreach(seam in ["admission","day"])foreach(axis in axes)foreach(throws in [false,true]) {
        reset();local data=D.Data,before=C.copy(data),newBefore=C.copy(replacement),flagBefore=C.copy(actorFlags.m),otherBefore=C.copy(otherFlags.m);
        local callback=function(){replace(axis);if(throws)throw "replacement native failure";};
        if(seam=="day")::World.getTime=function(){callback();return {Days=2};};
        else ::Tactical.isActive=function(){callback();return false;};
        local result=writer=="story" ? provider.recordStory(41,{Instance="owner_probe",Title="A bounded account",Text="An observed result.",Participants=[]}) : provider.setProgress(41,"witness",3);
        local label=writer+" "+seam+" "+axis+(throws ? " throw" : " return");
        check(result==false,label+": stale continuation refuses with false");
        unchanged(data,before,newBefore,flagBefore,otherBefore,label);
    }
    reset();local stable=D.Data;
    check(provider.setProgress(41,"witness",3) && stable.Progress.example_witness==3 && stable.Honours.example_witness.Day==2,"normal progress earns once on the observed day");
    ::World.getTime=function(){return {Days=4};};
    check(provider.setProgress(41,"witness",4) && stable.Honours.example_witness.Day==2,"later absolute progress preserves first-earned date");
    local before=C.copy(stable);
    check(!provider.setProgress(41,"witness",4) && equal(before,stable),"unchanged progress refuses without mutation");
    rejects(function(){provider.setProgress(41,"witness",2);},"decreasing progress still throws");
    check(equal(before,stable),"decreasing progress preserves state");
    ::World.getTime=function(){throw "same-owner day failure";};
    rejects(function(){provider.setProgress(41,"witness",5);},"same-owner progress day failure still throws");
    rejects(function(){provider.recordStory(41,{Instance="same_owner_error",Title="Account",Text="No receipt.",Participants=[]});},"same-owner story day failure still throws");
    check(equal(before,stable),"same-owner day failures preserve data and duplicate ledgers");
    reset();local entry={Instance="normal",Title="A bounded account",Text="An observed result.",Participants=[]};
    check(provider.recordStory(41,entry),"normal story admission succeeds");before=C.copy(D.Data);
    check(!provider.recordStory(41,entry) && equal(before,D.Data),"duplicate story refuses without mutation");
    D.Data.ProviderKeys.example={};for(local i=0;i<128;i++)D.Data.ProviderKeys.example["full_"+i]<-true;
    before=C.copy(D.Data);check(!provider.recordStory(41,entry) && equal(before,D.Data),"story capacity refuses without mutation");
    foreach(axis in ["data","epoch","flags","world","module","runtime","loading","unready","full","assets"])foreach(throws in [false,true]) {
        reset();local data=D.Data,before=C.copy(data),newBefore=C.copy(replacement),flagBefore=C.copy(actorFlags.m),otherBefore=C.copy(otherFlags.m);
        ::World.Assets.getBusinessReputation=function(){replace(axis);if(throws)throw "replacement score failure";return 100;};
        check(::CompanyProfile.getBenefits()==null,"direct benefits "+axis+": stale read returns null");
        unchanged(data,before,newBefore,flagBefore,otherBefore,"benefits "+axis);
    }
    foreach(axis in ["module","runtime"])foreach(throws in [false,true]) {
        reset();local data=D.Data,before=C.copy(data),newBefore=C.copy(replacement),flagBefore=C.copy(actorFlags.m),otherBefore=C.copy(otherFlags.m);
        ::World.Assets.getBusinessReputation=function(){replace(axis);if(throws)throw "replacement nested score failure";return 100;};
        check(R.summary()==null,"summary refuses replaced "+axis+" after nested benefits");
        unchanged(data,before,newBefore,flagBefore,otherBefore,"summary "+axis);
    }
    reset();before=C.copy(D.Data);local benefits=::CompanyProfile.getBenefits();benefits.TopDays=7;
    check(benefits!=null && ::CompanyProfile.getBenefits().TopDays==0 && equal(before,D.Data),"stable direct benefits are detached and read-only");
    ::World.Assets.getBusinessReputation=function(){throw "same-owner score failure";};
    rejects(function(){::CompanyProfile.getBenefits();},"same-owner direct benefits failure retains exception shape");
    D.Loading=true;check(::CompanyProfile.getBenefits()==null,"entry loading refuses benefits");D.Loading=false;D.Ready=false;
    check(::CompanyProfile.getBenefits()==null,"entry unready refuses benefits");D.Ready=true;D.Data=null;
    check(::CompanyProfile.getBenefits()==null,"entry absent campaign refuses benefits");
    reset();D.Ready=false;delete ::World;
    check(::CompanyProfile.getBenefits()==null,"pre-campaign benefits refuse before accessing absent World");
    check(!provider.recordStory(41,{Instance="not_started",Title="Account",Text="No campaign.",Participants=[]}),"pre-campaign story preserves false with absent World");
    check(!provider.setProgress(41,"witness",1),"pre-campaign progress preserves false with absent World");
    rejects(function(){provider.recordStory(41,{});},"pre-campaign malformed story still throws without World");
    rejects(function(){provider.setProgress(41,"witness",-1);},"pre-campaign malformed progress still throws without World");
    rejects(function(){provider.setProgress(41,"unknown",1);},"pre-campaign unknown honour still throws without World");
    ::DynamicCompanyProfile=D;D.Runtime=R;D.Data=oldData;D.Epoch=oldEpoch;D.Ready=oldReady;D.Loading=oldLoading;
    R.MemberOwners=oldOwners;R.RefreshedDay=oldRefreshed;::World<-oldWorld;::Tactical=oldTactical;roster.All=oldRoster;
    if(hadDossier)::Dossier=oldDossier;else if("Dossier" in getroottable())delete ::Dossier;
};
