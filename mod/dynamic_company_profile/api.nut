// Startup definitions are not saved code. Earned descriptions remain in the save.
if("CompanyProfile" in getroottable())throw "DCP public namespace CompanyProfile is already occupied";
local D=::DynamicCompanyProfile;
::CompanyProfile <- {
    APIVersion=1,
    hasCapability=function(id) {return ["company_history_v1","company_honours_v1","company_provider_v1","regional_companies_v1","company_rank_benefits_v1","company_passive_benefits_v1","company_observed_encounters_v1","company_character_v1","company_profile_history_v1","company_observed_contacts_v1","company_honour_effects_v1"].find(id)!=null;},
    getCompanyProfile=function(companyUID,reportID) {
        local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null)return null;
        D.Core.integer(companyUID,1);D.Core.integer(reportID,1);
        local s=D.Data.Companies,report=null;
        if(s.Current!=null && s.Current.ID==reportID)report=s.Current;
        else if(s.Previous!=null && s.Previous.ID==reportID)report=s.Previous;
        if(report==null)return null;
        local row=null;foreach(candidate in report.Rows)if(candidate.UID==companyUID)row=candidate;
        return row==null ? null : D.Captains.detached(report,row);
    },
    getObservedContacts=function() {
        local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null)return null;
        return D.CaptainRuntime.readContacts();
    },
    getCharacter=function() {local D=::DynamicCompanyProfile;return D.Ready && !D.Loading && D.Data!=null ? D.Character.present(D.Data) : null;},
    getObservedEncounters=function() {return ::DynamicCompanyProfile.Encounters.read();},
    getBenefits=function() {
        local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null)return null;
        local R=D.Runtime,owner=R.owner();if(owner==null)return null;
        local benefits=D.Benefits,companies=D.CompanyRuntime,assets=::World.Assets;
        local current=function(){return R.owns(owner) && D.Benefits==benefits && D.CompanyRuntime==companies && ::World.Assets==assets;};
        if(!current())return null;
        local result=null;
        try {result=benefits.read(owner.Data);}catch(e){if(!current())return null;throw e;}
        return current() ? result : null;
    },
    getCompanies=function(page=0,filter="active") {
        local D=::DynamicCompanyProfile;D.Core.integer(page,0,100000);
        if(["active","destroyed","unknown","disbanded"].find(filter)==null)throw "DCP invalid company filter";
        return D.Ready && !D.Loading ? D.Companies.query(D.Data.Companies,page,filter) : null;
    },
    getSummary=function() {return ::DynamicCompanyProfile.Runtime.summary();},
    getChronicle=function(page=0,kind="all") {
        local D=::DynamicCompanyProfile;D.Core.integer(page,0,100000);
        if(["all","battles","contracts","people","stories"].find(kind)==null)throw "DCP invalid filter";
        if(!D.Ready || D.Loading)return null;
        local selected=[];for(local i=D.Data.History.len()-1;i>=0;i--) {
            local r=D.Data.History[i];if(kind=="all" || r.Kind==kind)selected.push(r);
        }
        local rows=[],start=page*25;
        for(local i=start;i<selected.len() && i<start+25;i++)rows.push(D.Core.copy(selected[i]));
        return {Page=page,PageSize=25,Total=selected.len(),Rows=rows};
    },
    registerProvider=function(owner) {
        local D=::DynamicCompanyProfile;D.Core.id(owner);
        if(["dcp","native","dcp_ventures","dcp_living"].find(owner)!=null || D.Started || owner in D.Providers || D.Providers.len()>=9)throw "DCP invalid/late provider registration";
        D.Providers[owner]<-true;
        local admit=function(R, own, context) {
            local writable=false;
            try {writable=R.writable();}catch(e){if(!R.owns(own))return null;throw e;}
            if(!R.owns(own) || !writable || typeof context!="integer" || context!=own.Epoch)return null;
            local day;
            try {day=R.day();}catch(e){if(!R.owns(own))return null;throw e;}
            if(!R.owns(own))return null;
            return day;
        };
        return {
            getContext=function() {local D=::DynamicCompanyProfile;return D.Runtime.writable() ? D.Epoch : null;},
            defineHonour=function(id,definition) {return ::DynamicCompanyProfile.Honours.define(owner,id,definition);},
            defineHonourWithEffect=function(id,definition,effect) {
                if(effect==null)throw "DCP expected an honour effect";
                return ::DynamicCompanyProfile.Honours.define(owner,id,definition,effect);
            },
            registerCompany=function(context,party,localKey,initialEstimate) {return ::DynamicCompanyProfile.CompanyRuntime.register(owner,context,party,localKey,initialEstimate);},
            recordStory=function(context,entry) {
                local D=::DynamicCompanyProfile,C=D.Core,R=D.Runtime,own=R.owner();
                C.fields(entry,["Instance","Title","Text","Participants"]);C.id(entry.Instance);C.text(entry.Title,96);C.text(entry.Text);C.participants(entry.Participants);
                entry=C.copy(entry);
                local day=admit(R, own, context);if(day==null)return false;
                // A native getter can admit another story in this same campaign.
                // Read and validate the actual admission ledger after the callback.
                local data=own.Data;
                local keys=owner in data.ProviderKeys ? data.ProviderKeys[owner] : {};
                if(entry.Instance in keys)return false;
                if(keys.len()>=128)return false;
                // Admission is indivisible: rejected or invalid outcomes change
                // neither the recorded day nor a provider's duplicate ledger.
                foreach(person in entry.Participants)if(person.UID>data.NextUID)throw "DCP participant identity was never allocated";
                if(data.NextRow==C.Max)throw "DCP record identity exhausted";
                if(data.Day<day)data.Day=day;
                C.row(data,"stories",entry.Title,entry.Text,entry.Participants,owner);
                keys[entry.Instance]<-true;if(!(owner in data.ProviderKeys))data.ProviderKeys[owner]<-keys;
                return true;
            },
            setProgress=function(context,id,value) {
                local D=::DynamicCompanyProfile,C=D.Core,R=D.Runtime,own=R.owner();C.id(id);C.integer(value);
                local full=D.Honours.keyFor(owner,id);
                if(!(full in D.Definitions) || D.Definitions[full].Owner!=owner)throw "DCP unknown owned honour";
                local day=admit(R, own, context);if(day==null)return false;
                if(D.Honours.keyFor(owner,id)!=full || !(full in D.Definitions) || D.Definitions[full].Owner!=owner)throw "DCP unknown owned honour";
                local data=own.Data,previous=full in data.Progress ? data.Progress[full] : 0;
                if(value<previous)throw "DCP progress cannot decrease";
                if(value==previous)return false;
                if(!(full in data.Progress) && data.Progress.len()>=10)throw "DCP progress capacity";
                // Reconciliation can refuse an earned honour when its retained
                // ledger is full. Stage only these two bounded mutable tables.
                local next=clone data;
                next.Progress=clone data.Progress;next.Honours=clone data.Honours;
                if(next.Day<day)next.Day=day;
                next.Progress[full]<-value;C.reconcile(next);
                if(!R.owns(own))return false;
                data.Day=next.Day;data.Progress=next.Progress;data.Honours=next.Honours;return true;
            },
            getSummary=function() {return ::CompanyProfile.getSummary();}
        };
    }
};
