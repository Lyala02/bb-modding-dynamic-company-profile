// Four bounded charters. No live world objects are stored here.
local D=::DynamicCompanyProfile;
D.Rivals <- {
    Owner="dcp_rivals",
    Designs=[
        {Key="pale_sashes",Name="The Pale Sashes",Day=14,Estimate=2250,Humans=12,Dogs=0,Roles={pale_spear=4,pale_pole=4,pale_bow=4}},
        {Key="iron_measure",Name="The Iron Measure",Day=21,Estimate=3250,Humans=14,Dogs=0,Roles={iron_shield=8,iron_bill=4,iron_crossbow=2}},
        {Key="cinder_hounds",Name="The Cinder Hounds",Day=35,Estimate=3750,Humans=14,Dogs=2,Roles={cinder_spear=8,cinder_pole=4,cinder_bow=2,cinder_dog=2}},
        {Key="red_account",Name="The Red Account",Day=50,Estimate=5250,Humans=18,Dogs=0,Roles={red_axe=8,red_twohand=6,red_duelist=4}}
    ],
    fresh=function(enabled) {
        local s={Schema=1,Charters={}};
        foreach(d in this.Designs)s.Charters[d.Key]<-{State=enabled ? "pending" : "disabled",UID=null,NativeID=null,Banner="",
            Spawned=null,Attempt=null,Recruited=null,UsedHumans=0,UsedDogs=0,FateDay=null,Credit=false};
        return s;
    },
    design=function(key) {foreach(d in this.Designs)if(d.Key==key)return d;throw "DCP unknown rival charter";},
    // Authored characterization, not an observation or a saved career record.
    Profiles={
        pale_sashes={
            Background="The Pale Sashes began as men sharing one drill and too little matching cloth. Recruits still receive the least faded strip last, after they learn where to stand. The old hands claim this is a test of patience. Recruits suspect the old hands simply dislike surrendering good cloth. Both explanations survive in a company that values a steady spear line more than a handsome arrival.",
            Doctrine="Keep spearpoints together. Let the bows work behind them, and use the longer weapons to punish anyone caught at the line.",
            Practice="Their strength is an orderly front. Loose pursuit and scattered fights suit them less well than ground where the men can keep their places."},
        iron_measure={
            Background="An old tale says their first captain made an employer weigh a promised ration beside the portion actually served. The men remember the portions getting larger; the employer remembered an intolerable captain. The Iron Measure kept the name and the habit of checking a bargain before admiring it. Their shield line is arranged with much the same care, and rather less argument once the shooting starts.",
            Doctrine="Make the shield line hold while billhooks and crossbows do the killing. Keep the support close enough to protect.",
            Practice="A deliberate advance suits their equipment. Flanks and broken formation demand more from them than another blow against the shields."},
        cinder_hounds={
            Background="The Cinder Hounds tell new handlers that every dog has two fools to look after: the man holding its leash and the man who tells him when to loose it. Recruits laugh until given the morning leads. Spears, bows and longer weapons do the ordinary fighting; the handlers wait for an opening. The least popular task remains bringing the animals back when everybody else has decided the work is finished.",
            Doctrine="Use spears to hold a fight in place, with bows and longer weapons behind. Send the dogs after an opening rather than expect them to win a line fight.",
            Practice="Their handlers keep the dogs away from an unbroken front and look for men cut off from support. Bringing the animals back into the march is part of the job."},
        red_account={
            Background="The Red Account argue about a lost man before they argue about his replacement. A hire that fills the chest and empties the line has few admirers here, however grandly it is announced. That does not make them gentle. Heavy axes and a crowded front settle their preferred sort of engagement. Their captains are expected to bring enough men to press it and enough money to answer the questions afterwards.",
            Doctrine="Bring heavy axes and two-handed weapons to close quarters, with duelists working the openings. Their roster makes few concessions to a distant exchange of shots.",
            Practice="They want a committed melee, with enough men arriving together to press it. A long approach under bow fire is a poor way to bring those axes to work."}
    },
    profiles=function(data,rows) {
        local out=[],C=::DynamicCompanyProfile.Core;
        foreach(row in rows)if(row.Owner==this.Owner)foreach(key,charter in data.Rivals.Charters)
            if(charter.UID==row.UID) {
                local profile=C.copy(this.Profiles[key]);profile.UID<-row.UID;profile.Charter<-key;out.push(profile);break;
            }
        return out;
    },
    pending=function(data,keys=false) {
        if(!data.Options.Rivals)return 0;local n=0;
        foreach(k,r in data.Rivals.Charters)if(keys ? r.State=="pending" : ["pending","unknown"].find(r.State)!=null)n++;
        return n;
    },
    mayRegister=function(data,owner,key) {
        if(owner==this.Owner) {
            if(!(key in data.Rivals.Charters))return false;
            local r=data.Rivals.Charters[key];return r.State=="pending" || r.State=="live" || r.State=="unknown";
        }
        local K=::DynamicCompanyProfile.Companies;
        return K.observation(data.Companies)<8 && K.externalKeys(data.Companies)<60 && data.Companies.Keys.len()<64;
    },
    sync=function(data) {
        foreach(key,r in data.Rivals.Charters)if(r.UID!=null) {
            local k=r.UID.tostring();if(!(k in data.Companies.Records))throw "DCP lost retained rival binding";
            local record=data.Companies.Records[k];
            if(record.Owner=="dcp_living") {
                if(record.Status=="destroyed" || record.Status=="disbanded")r.State="destroyed";
                else if(record.Status=="unknown")r.State="unknown";
                else if(r.NativeID==null)r.State="rostered";
                else r.State="live";
            } else r.State=record.Status=="active" ? "live" : record.Status;
            r.FateDay=record.FateDay;r.Credit=record.PlayerCredit;
        }
    },
    defeated=function(data) {foreach(k,r in data.Rivals.Charters)if(r.Credit)return 1;return 0;},
    validate=function(data) {
        local C=::DynamicCompanyProfile.Core,s=data.Rivals;
        C.fields(data.Options,["Schema","Rivals","RankPay"]);
        if(data.Options.Schema!=1 || typeof data.Options.Rivals!="bool" || data.Options.RankPay!=false)throw "DCP unsupported campaign options";
        C.fields(s,["Schema","Charters"]);if(s.Schema!=1)throw "DCP unsupported rivals schema";
        C.fields(s.Charters,["pale_sashes","iron_measure","cinder_hounds","red_account"]);
        local uids={};
        foreach(key,r in s.Charters) {
            local d=this.design(key);C.fields(r,["State","UID","NativeID","Banner","Spawned","Attempt","Recruited","UsedHumans","UsedDogs","FateDay","Credit"]);
            if(["pending","live","unknown","destroyed","disabled","rostered"].find(r.State)==null || typeof r.Credit!="bool")throw "DCP invalid charter state";
            C.integer(r.UsedHumans,0,d.Humans);C.integer(r.UsedDogs,0,d.Dogs);::DynamicCompanyProfile.Companies.banner(r.Banner);
            foreach(date in [r.Attempt,r.Spawned,r.Recruited,r.FateDay])if(date!=null)C.integer(date,data.Founded,data.Day);
            if(data.Options.Rivals==(r.State=="disabled"))throw "DCP rival option mismatch";
            if(r.Attempt!=null && r.Attempt<d.Day)throw "DCP premature charter attempt";
            if(r.State=="disabled" && r.Attempt!=null)throw "DCP disabled charter attempt";
            if(r.UID==null) {
                if(["pending","disabled"].find(r.State)==null || r.NativeID!=null || r.Banner!="" || r.Spawned!=null || r.Recruited!=null || r.FateDay!=null || r.Credit || r.UsedHumans!=0 || r.UsedDogs!=0)throw "DCP unbound rival data";
            } else {
                C.integer(r.UID,2,data.Companies.NextUID);
                local k=r.UID.tostring();if(k in uids || !(k in data.Companies.Records))throw "DCP duplicate/orphan charter";uids[k]<-true;
                local record=data.Companies.Records[k];
                if(!(this.Owner+":"+key in data.Companies.Keys) || data.Companies.Keys[this.Owner+":"+key]!=r.UID)throw "DCP charter binding mismatch";
                if(record.Owner=="dcp_living") {
                    if(["rostered","live","unknown","destroyed"].find(r.State)==null || record.Kind!="addon" || record.Banner!=r.Banner || record.PlayerCredit!=r.Credit || record.FateDay!=r.FateDay)throw "DCP living charter binding";
                    if(r.State=="live"){C.integer(r.NativeID,1);if(record.NativeID!=r.NativeID || record.Status!="active")throw "DCP living charter lease";}
                    else if(r.NativeID!=null || (r.State=="rostered" && record.Status!="active") || (r.State=="unknown" && record.Status!="unknown") || (r.State=="destroyed" && record.Status!="destroyed" && record.Status!="disbanded"))throw "DCP living charter phase";
                    C.integer(r.Spawned,data.Founded,data.Day);
                    if(r.State=="live" && r.Attempt==null)throw "DCP living charter attempt";
                    if(r.Attempt!=null)C.integer(r.Attempt,r.Spawned>d.Day ? r.Spawned : d.Day,data.Day);
                    if(r.FateDay!=null && r.FateDay<r.Spawned)throw "DCP living charter chronology";
                } else {
                    C.integer(r.NativeID,1);
                    if(record.Owner!=this.Owner || record.Kind!="addon" || record.NativeID!=r.NativeID || record.Banner!=r.Banner
                        || record.Status!=(r.State=="live" ? "active" : r.State) || record.FateDay!=r.FateDay || record.PlayerCredit!=r.Credit)throw "DCP charter binding mismatch";
                    C.integer(r.Spawned,::Math.max(data.Founded,d.Day),data.Day);C.integer(r.Attempt,r.Spawned,data.Day);C.integer(r.Recruited,r.Spawned,data.Day);
                    if(r.Attempt!=r.Spawned || r.UsedHumans+r.UsedDogs>2*((r.Recruited-r.Spawned)/7).tointeger()
                        || (r.UsedHumans+r.UsedDogs==0 && r.Recruited!=r.Spawned) || (r.FateDay!=null && r.FateDay<r.Spawned))throw "DCP impossible charter chronology";
                    if(record.Registered!=r.Spawned)throw "DCP rival creation date mismatch";
                }
            }
        }
        foreach(k,r in data.Companies.Records)if(r.Owner==this.Owner && !(k in uids))throw "DCP foreign built-in charter";
        return s;
    }
};
