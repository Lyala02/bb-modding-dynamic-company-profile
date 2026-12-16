// Six bounded company identities. This module performs no world or actor calls.
local D=::DynamicCompanyProfile;
D.Ventures <- {
    Owner="dcp_ventures", MaximumTreasury=20000, PhysicalLimit=2, CatchupLimit=64,
    Keys=["venture_1","venture_2","venture_3","venture_4","venture_5","venture_6"],
    Prefixes=["Grey","Copper","Ash","Bent","White","Black","Long","Stone","Dun","Three"],
    Suffixes=["Lanterns","Bells","Pikes","Kestrels","Rooks","Bridles","Pennons","Hammers","Hooks","Shields"],
    count=function(troops) {local n=0;foreach(v in troops)n+=v;return n;},
    roster=function(doctrine,maximum) {
        local out=[3,1,1],patterns=[[0,0,1],[1,0,1],[2,0,2],[0,1,0]];
        for(local i=5;i<maximum;i++)out[patterns[doctrine][(i-5)%3]]++;
        return out;
    },
    job=function(seed,index,sequence,day,physical=false,site=0,destination=0) {
        local kind=(seed+index+sequence%65521)%2==0 ? "guard":"patrol";
        return {Sequence=sequence,Kind=kind,Site=site,Destination=physical ? (kind=="guard" ? site:destination):0,
            Started=day,Due=day+(physical ? (kind=="guard" ? 3:4):5+(seed+index+sequence%65521)%3),
            Pay=kind=="guard" ? 400:600,Settled=false,SettledDay=null,Outcome="pending"};
    },
    fresh=function(enabled,day,seed=1) {
        local C=::DynamicCompanyProfile.Core;C.integer(day,1,C.Max-64);C.integer(seed);
        if(typeof enabled!="bool")throw "DCP invalid venture option";
        seed=seed%65521;if(seed==0)seed=1;
        local out={Schema=1,Enabled=enabled,Initialized=false,Seed=seed,Companies={}};
        foreach(i,key in this.Keys) {
            local doctrine=(seed+i)%4,maximum=6+(seed+i*3)%5;
            out.Companies[key]<-{Key=key,UID=null,Name="The "+this.Prefixes[(seed+i*3)%10]+" "+this.Suffixes[(seed/10+i)%10],
                Banner="",Doctrine=doctrine,State=enabled ? "offscreen":"disabled",NativeID=null,
                Treasury=1200+(seed+i*97)%600,Experience=0,Tier=0,MaxTroops=maximum,Troops=this.roster(doctrine,maximum),
                LastDay=day,Job=this.job(seed,i,1,day),NextTransition=day+7,PhysicalSince=null,HomeID=0};
        }
        return out;
    },
    day=function(data,day) {::DynamicCompanyProfile.Core.integer(day,data.Day,::DynamicCompanyProfile.Core.Max-64);return day;},
    row=function(data,key) {
        if(typeof key!="string" || this.Keys.find(key)==null)throw "DCP unknown venture";
        return data.Ventures.Companies[key];
    },
    counts=function(value,maximum) {
        local C=::DynamicCompanyProfile.Core;
        if(typeof value!="array" || value.len()!=3)throw "DCP invalid venture roster";
        foreach(n in value)C.integer(n,0,maximum);
        if(this.count(value)>maximum)throw "DCP venture roster capacity";
        return C.copy(value);
    },
    physicalCount=function(data) {local n=0;foreach(key,v in data.Ventures.Companies)if(v.State=="physical")n++;return n;},
    initialize=function(data) {
        local C=::DynamicCompanyProfile.Core,s=data.Ventures;
        if(!s.Enabled || s.Initialized)return false;
        local companies=C.copy(data.Companies),next=C.copy(s);
        foreach(key in this.Keys) {
            local v=next.Companies[key];if(v.UID!=null)throw "DCP partially initialized ventures";
            local uid=::DynamicCompanyProfile.Companies.registerVirtual(companies,key,v.Name,v.Banner,data.Day,1000+v.MaxTroops*100);
            if(uid==null)return false;
            v.UID=uid;
        }
        next.Initialized=true;data.Companies=companies;data.Ventures=next;return true;
    },
    charge=function(v,day) {
        if(day<v.LastDay)throw "DCP venture clock moved backwards";
        local elapsed=day-v.LastDay,rate=this.count(v.Troops)*(3+v.Tier);
        if(rate>0 && elapsed>v.Treasury/rate)v.Treasury=0;
        else v.Treasury-=elapsed*rate;
        v.LastDay=day;
    },
    spend=function(v) {
        // Physical parties retain their exact saved roster and loadout until
        // the adapter has proved a safe settlement transition.
        if(v.State!="offscreen" || this.count(v.Troops)==0)return;
        local desired=this.roster(v.Doctrine,v.MaxTroops),recruited=0,cost=200+v.Tier*75;
        for(local role=0;role<3;role++)while(v.Troops[role]<desired[role] && recruited<2 && v.Treasury>=cost) {
            v.Troops[role]++;v.Treasury-=cost;recruited++;
        }
        if(v.Tier<2 && v.Experience>=(v.Tier==0 ? 20:60)) {
            local upgrade=v.Tier==0 ? 1500:3000;
            if(v.Treasury>=upgrade){v.Treasury-=upgrade;v.Tier++;}
        }
    },
    registry=function(data,v,day) {
        local C=::DynamicCompanyProfile.Core,companies=C.copy(data.Companies),r=companies.Records[v.UID.tostring()];
        r.NativeID=v.NativeID==null ? 0:v.NativeID;r.Banner=v.Banner;
        if(v.State=="destroyed" || v.State=="closed")::DynamicCompanyProfile.Companies.close(companies,v.UID,day,v.State=="destroyed",false);
        return companies;
    },
    commit=function(data,key,v,day,registry=false) {
        local companies=registry ? this.registry(data,v,day):null;
        data.Ventures.Companies[key]=v;if(companies!=null)data.Companies=companies;data.Day=day;
    },
    terminal=function(v,day,destroyed) {
        v.State=destroyed ? "destroyed":"closed";v.LastDay=day;v.NextTransition=day;
        if(!v.Job.Settled){v.Job.Settled=true;v.Job.SettledDay=day;v.Job.Outcome="cancelled";}
    },
    nextJob=function(v,seed,index,day,physical=false,site=0,destination=0) {
        if(v.Job.Sequence==::DynamicCompanyProfile.Core.Max)throw "DCP venture job sequence exhausted";
        v.Job=this.job(seed,index,v.Job.Sequence+1,day,physical,site,destination);
    },
    tick=function(data,day) {
        this.day(data,day);local s=data.Ventures;if(!s.Enabled || !s.Initialized)return false;
        local staged=::DynamicCompanyProfile.Core.copy(s),companies=null,changed=false;
        foreach(i,key in this.Keys) {
            local v=staged.Companies[key];if(v.State!="offscreen" || day==v.LastDay)continue;
            local events=0;
            // Process service and transition boundaries in chronological order.
            // A distant calendar jump retains an honest unprocessed cursor
            // rather than charging wages for work that has not been resolved.
            while(v.State=="offscreen" && v.LastDay<day && events<this.CatchupLimit) {
                local boundary=v.Job.Settled ? ::Math.max(v.Job.SettledDay+7,v.NextTransition):v.Job.Due;
                this.charge(v,::Math.min(day,boundary));changed=true;
                if(v.LastDay<boundary)break;
                events++;
                if(!v.Job.Settled) {
                local roll=(s.Seed+(v.Job.Sequence%65521)*37+i*103)%100;
                local pay=roll<10 ? 0:roll<25 ? v.Job.Pay/2:v.Job.Pay;
                v.Treasury=::Math.min(this.MaximumTreasury,v.Treasury+pay);
                v.Experience=::Math.min(100000,v.Experience+(pay==0 ? 1:4));
                local losses=roll<5 ? 2:roll<20 ? 1:0;
                for(local n=0;n<losses;n++) {
                    local role=(s.Seed+v.Job.Sequence%65521+n+i)%3;
                    for(local j=0;j<3;j++)if(v.Troops[(role+j)%3]>0){v.Troops[(role+j)%3]--;break;}
                }
                v.Job.Settled=true;v.Job.SettledDay=v.LastDay;v.Job.Outcome=roll<25 ? "abstract_setback":"abstract_paid";
                if(this.count(v.Troops)==0)this.terminal(v,v.LastDay,true);
                else {this.spend(v);v.NextTransition=::Math.max(v.NextTransition,v.LastDay);}
                } else {
                    if(v.Treasury==0 || v.Job.Sequence==::DynamicCompanyProfile.Core.Max)this.terminal(v,v.LastDay,false);
                    else this.nextJob(v,s.Seed,i,v.LastDay);
                }
            }
        }
        if(!changed)return false;
        // Terminal closure is staged too; an admission fault commits no upkeep.
        companies=::DynamicCompanyProfile.Core.copy(data.Companies);
        foreach(key,v in staged.Companies)if(v.State=="destroyed" || v.State=="closed") {
            local old=data.Ventures.Companies[key];
            if(old.State!=v.State)::DynamicCompanyProfile.Companies.close(companies,v.UID,v.LastDay,v.State=="destroyed",false);
        }
        data.Ventures=staged;data.Companies=companies;data.Day=day;return true;
    },
    beginPhysical=function(data,key,nativeID,day,banner,homeID,destinationID) {
        this.day(data,day);local C=::DynamicCompanyProfile.Core,v=this.row(data,key),s=data.Ventures;
        C.integer(nativeID,1);C.integer(homeID,1);C.integer(destinationID,1);::DynamicCompanyProfile.Companies.banner(banner);
        if(!s.Enabled || !s.Initialized || v.State!="offscreen" || !v.Job.Settled || v.LastDay!=day || day<v.NextTransition || this.physicalCount(data)>=this.PhysicalLimit)return false;
        if(v.HomeID!=0 && homeID!=v.HomeID)return false;
        if(banner=="" || (v.Banner!="" && banner!=v.Banner) || v.Job.Sequence==C.Max)return false;
        foreach(k,r in data.Companies.Records)if(r.UID!=v.UID && r.Status=="active" && r.NativeID==nativeID)return false;
        local next=C.copy(v);this.charge(next,day);next.State="physical";next.NativeID=nativeID;next.Banner=banner;
        next.PhysicalSince=day;next.HomeID=homeID;next.NextTransition=day+7;
        this.nextJob(next,s.Seed,this.Keys.find(key),day,true,homeID,destinationID);
        if(next.Job.Kind=="patrol" && homeID==destinationID)return false;
        this.commit(data,key,next,day,true);return true;
    },
    syncPhysical=function(data,key,day,counts) {
        this.day(data,day);local C=::DynamicCompanyProfile.Core,v=this.row(data,key);
        counts=this.counts(counts,v.MaxTroops);if(v.State!="physical")return false;
        foreach(i,n in counts)if(n>v.Troops[i])throw "DCP physical venture gained unverified troops";
        if(day==v.LastDay && counts[0]==v.Troops[0] && counts[1]==v.Troops[1] && counts[2]==v.Troops[2])return false;
        local next=C.copy(v);next.Troops=counts;this.charge(next,day);
        if(this.count(counts)==0)this.terminal(next,day,true);
        this.commit(data,key,next,day,next.State=="destroyed");return true;
    },
    completePhysical=function(data,key,day,counts) {
        this.day(data,day);local C=::DynamicCompanyProfile.Core,v=this.row(data,key);
        counts=this.counts(counts,v.MaxTroops);
        if(v.State!="physical" || v.Job.Settled || day<v.Job.Due || this.count(counts)==0)return false;
        foreach(i,n in counts)if(n>v.Troops[i])throw "DCP physical venture gained unverified troops";
        local next=C.copy(v);next.Troops=counts;this.charge(next,day);
        next.Treasury=::Math.min(this.MaximumTreasury,next.Treasury+next.Job.Pay);next.Experience=::Math.min(100000,next.Experience+4);
        next.Job.Settled=true;next.Job.SettledDay=day;next.Job.Outcome="verified_paid";
        this.commit(data,key,next,day);return true;
    },
    cancelPhysical=function(data,key,day,counts) {
        this.day(data,day);local C=::DynamicCompanyProfile.Core,v=this.row(data,key);counts=this.counts(counts,v.MaxTroops);
        if(v.State!="physical" || v.Job.Settled)return false;
        foreach(i,n in counts)if(n>v.Troops[i])throw "DCP physical venture gained unverified troops";
        local next=C.copy(v);next.Troops=counts;this.charge(next,day);
        next.Job.Settled=true;next.Job.SettledDay=day;next.Job.Outcome="cancelled";
        if(this.count(counts)==0)this.terminal(next,day,true);
        this.commit(data,key,next,day,next.State=="destroyed");return true;
    },
    finishPhysical=function(data,key,day,counts,settlementID=null) {
        this.day(data,day);local C=::DynamicCompanyProfile.Core,v=this.row(data,key);counts=this.counts(counts,v.MaxTroops);
        if(settlementID!=null)C.integer(settlementID,1);
        if(v.State!="physical" || !v.Job.Settled || day<v.PhysicalSince+7 || day<v.NextTransition || this.count(counts)==0)return false;
        foreach(i,n in counts)if(n>v.Troops[i])throw "DCP physical venture gained unverified troops";
        if(v.Job.Sequence==C.Max)return false;
        local next=C.copy(v);next.Troops=counts;this.charge(next,day);next.State="offscreen";next.NativeID=null;
        next.PhysicalSince=null;next.HomeID=settlementID==null ? next.HomeID:settlementID;next.NextTransition=day+10;this.spend(next);
        this.nextJob(next,data.Ventures.Seed,this.Keys.find(key),day);
        this.commit(data,key,next,day,true);return true;
    },
    close=function(data,key,day,destroyed=false) {
        this.day(data,day);if(typeof destroyed!="bool")throw "DCP invalid venture fate";
        local C=::DynamicCompanyProfile.Core,v=this.row(data,key);
        if(["offscreen","physical"].find(v.State)==null || v.UID==null)return false;
        local next=C.copy(v);this.charge(next,day);this.terminal(next,day,destroyed);this.commit(data,key,next,day,true);return true;
    },
    validate=function(data) {
        local C=::DynamicCompanyProfile.Core,s=data.Ventures;
        C.fields(s,["Schema","Enabled","Initialized","Seed","Companies"]);
        if(s.Schema!=1 || typeof s.Enabled!="bool" || typeof s.Initialized!="bool" || s.Enabled!=data.Options.Rivals || (!s.Enabled && s.Initialized))throw "DCP invalid venture root";
        C.integer(s.Seed,1,65520);C.fields(s.Companies,this.Keys);
        local seen={},names={},physical=0;
        foreach(key,v in s.Companies) {
            C.fields(v,["Key","UID","Name","Banner","Doctrine","State","NativeID","Treasury","Experience","Tier","MaxTroops","Troops","LastDay","Job","NextTransition","PhysicalSince","HomeID"]);
            if(v.Key!=key)throw "DCP venture key mismatch";C.text(v.Name,96);if(v.Name in names)throw "DCP duplicate venture name";names[v.Name]<-true;
            ::DynamicCompanyProfile.Companies.banner(v.Banner);C.integer(v.Doctrine,0,3);C.integer(v.Treasury,0,this.MaximumTreasury);C.integer(v.Experience,0,100000);
            C.integer(v.Tier,0,2);C.integer(v.MaxTroops,6,10);this.counts(v.Troops,v.MaxTroops);C.integer(v.LastDay,data.Founded,::Math.min(data.Day,C.Max-64));C.integer(v.NextTransition,data.Founded,C.Max);
            if((v.Tier>=1 && v.Experience<20) || (v.Tier==2 && v.Experience<60))throw "DCP unearned venture equipment tier";
            local desired=this.roster(v.Doctrine,v.MaxTroops);foreach(i,n in v.Troops)if(n>desired[i])throw "DCP venture role capacity";
            C.integer(v.HomeID);if(["offscreen","physical","destroyed","closed","disabled"].find(v.State)==null || (v.State=="disabled")!=!s.Enabled)throw "DCP invalid venture state";
            local j=v.Job;C.fields(j,["Sequence","Kind","Site","Destination","Started","Due","Pay","Settled","SettledDay","Outcome"]);
            C.integer(j.Sequence,1);C.integer(j.Site);C.integer(j.Destination);C.integer(j.Started,data.Founded,v.LastDay);C.integer(j.Due,j.Started+1,C.Max);
            if(["guard","patrol"].find(j.Kind)==null || j.Pay!=(j.Kind=="guard" ? 400:600) || typeof j.Settled!="bool")throw "DCP invalid venture job";
            if(j.Settled) {C.integer(j.SettledDay,j.Started,v.LastDay);if(["abstract_paid","abstract_setback","verified_paid","cancelled"].find(j.Outcome)==null || (j.Outcome!="cancelled" && j.SettledDay<j.Due))throw "DCP invalid venture outcome";}
            else if(j.SettledDay!=null || j.Outcome!="pending")throw "DCP unsettled venture result";
            if(v.NativeID!=null)C.integer(v.NativeID,1);
            if(v.State=="physical") {
                physical++;if(v.NativeID==null || v.PhysicalSince==null || v.HomeID<1 || j.Site!=v.HomeID || j.Destination<1 || (j.Kind=="guard" && j.Destination!=j.Site) || (j.Kind=="patrol" && j.Destination==j.Site))throw "DCP incomplete physical venture";
                C.integer(v.PhysicalSince,data.Founded,v.LastDay);if(v.Banner=="" || j.Started!=v.PhysicalSince)throw "DCP missing physical venture banner or start";
                if(["abstract_paid","abstract_setback"].find(j.Outcome)!=null)throw "DCP physical venture used abstract work";
            } else if(v.State=="offscreen" || v.State=="disabled") {
                if(v.NativeID!=null || v.PhysicalSince!=null || j.Site!=0 || j.Destination!=0 || j.Outcome=="verified_paid")throw "DCP offscreen venture retained physical state";
            }
            if((v.State=="offscreen" || v.State=="physical") && this.count(v.Troops)==0)throw "DCP empty venture still active";
            if(!s.Initialized) {if(v.UID!=null || (v.State!="offscreen" && v.State!="disabled") || v.NativeID!=null)throw "DCP uninitialized venture binding";continue;}
            C.integer(v.UID,2,data.Companies.NextUID);local uid=v.UID.tostring();if(uid in seen)throw "DCP duplicate venture UID";seen[uid]<-true;
            if(!(uid in data.Companies.Records))throw "DCP lost venture registry record";
            local r=data.Companies.Records[uid],status=v.State=="destroyed" ? "destroyed":v.State=="closed" ? "unknown":"active",charter=this.Owner+":"+key;
            if(r.Owner!=this.Owner || r.Kind!="addon" || r.Name!=v.Name || r.Banner!=v.Banner || r.Status!=status || r.NativeID!=(v.NativeID==null ? 0:v.NativeID)
                || !(charter in data.Companies.Keys) || data.Companies.Keys[charter]!=v.UID)throw "DCP venture registry mismatch";
        }
        if(physical>this.PhysicalLimit)throw "DCP physical venture capacity";
        foreach(uid,r in data.Companies.Records)if(r.Owner==this.Owner && !(uid in seen))throw "DCP unowned venture registry entry";
        return s;
    },
    profiles=function(data,rows) {
        local out=[],C=::DynamicCompanyProfile.Core;
        local backgrounds=[
            "A company built around shield work and the patience to hold a post. People hiring them tend to ask for a steady watch rather than a fast pursuit.",
            "A company that gives its longer weapons room behind the front. They seek guard and patrol work where the front and support can keep together.",
            "A company accustomed to watching roads, with bowmen given a useful share of the line. They prefer a route with room to see trouble coming.",
            "A company that wants enough weight at the front to settle a close fight. They look for work where their employer needs men to stand, rather than run."
        ],doctrines=["Keep the shields together and leave the support room to work.","Hold the front while the longer weapons reach over it.","Keep the bowmen covered and make the approaching enemy pay for the ground.","Bring the front into reach together; isolated men cannot carry the same weight."],
        practices=["An orderly post suits them better than a scattered pursuit.","Their formation depends on the men in front keeping their places.","Open approaches suit their preference for a useful ranged arm.","A long approach under fire is a poor way to start the close fight they want."];
        foreach(row in rows)if(row.Owner==this.Owner)foreach(key,v in data.Ventures.Companies)if(v.UID==row.UID) {
            out.push({UID=v.UID,Background=backgrounds[v.Doctrine],Doctrine=doctrines[v.Doctrine],Practice=practices[v.Doctrine]});break;
        }
        return out;
    }
};
