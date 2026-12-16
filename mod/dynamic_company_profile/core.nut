// Pure campaign ledger. Native adapters and public providers use separate writers.
local D=::DynamicCompanyProfile;
D.Core <- {
    Max=2147483647, HistoryLimit=512, ParticipantLimit=24, ParticipantBudget=1024,
    Counters=["battles","victories","defeats","withdrawals","arena_battles","arena_victories",
        "streak","best_streak","casualty_free","most_casualties","founders","hires","fallen",
        "dismissed","departed","peak_roster","contracts","completed","failed","cancelled","crowns","best_contract"],
    integer=function(value,min=0,max=2147483647) {
        if(typeof value!="integer" || value<min || value>max)throw "DCP invalid integer";
        return value;
    },
    text=function(value,max=600) {
        if(typeof value!="string" || value.len()==0 || value.len()>max)throw "DCP invalid text";
        // UTF-8 validation follows the tested DCD decoder; limits remain bytes.
        for(local i=0;i<value.len();i++) {
            local ch=value[i] & 0xff;
            local point=ch,extra=0,minimum=0;
            if(ch>=0xc2 && ch<=0xdf){point=ch & 0x1f;extra=1;minimum=0x80;}
            else if(ch>=0xe0 && ch<=0xef){point=ch & 0x0f;extra=2;minimum=0x800;}
            else if(ch>=0xf0 && ch<=0xf4){point=ch & 0x07;extra=3;minimum=0x10000;}
            else if(ch>=0x80)throw "DCP invalid UTF-8";
            if(i+extra>=value.len())throw "DCP invalid UTF-8";
            for(local j=0;j<extra;j++) {
                local next=value[++i] & 0xff;if(next<0x80 || next>0xbf)throw "DCP invalid UTF-8";
                point=(point << 6) | (next & 0x3f);
            }
            if(point<minimum || point>0x10ffff || (point>=0xd800 && point<=0xdfff)
                || point<32 || (point>=0x7f && point<=0x9f) || point==0x2028 || point==0x2029
                || point==60 || point==62 || point==91 || point==93)throw "DCP plain text required";
        }
        return value;
    },
    id=function(value) {
        this.text(value,80);
        foreach(c in value)if(!((c>=97 && c<=122)||(c>=48 && c<=57)||c==95))throw "DCP invalid ID";
        return value;
    },
    fields=function(value,names) {
        if(typeof value!="table")throw "DCP expected table";
        foreach(k,v in value)if(names.find(k)==null)throw "DCP unknown field: "+k;
        foreach(k in names)if(!(k in value))throw "DCP missing field: "+k;
    },
    copy=function(value,depth=0) {
        if(depth>16)throw "DCP cyclic or deep data";
        if(typeof value=="array") {local a=[];foreach(v in value)a.push(this.copy(v,depth+1));return a;}
        if(typeof value=="table") {local t={};foreach(k,v in value){if(typeof k!="string")throw "DCP invalid key";t[k]<-this.copy(v,depth+1);}return t;}
        if(["null","integer","bool","string"].find(typeof value)==null)throw "DCP unsupported data";
        return value;
    },
    fresh=function(day,options=null,seed=1) {
        this.integer(day,1);
        local counters={};foreach(k in this.Counters)counters[k]<-0;
        if(options==null)options={Schema=1,Rivals=true,RankPay=false};
        return {Schema=6,Ventures=::DynamicCompanyProfile.Ventures.fresh(options.Rivals,day,seed),Options=this.copy(options),Rivals=::DynamicCompanyProfile.Rivals.fresh(options.Rivals),RankBenefits=::DynamicCompanyProfile.Benefits.fresh(day),Companies=::DynamicCompanyProfile.Companies.fresh(day),Living=::DynamicCompanyProfile.Living.fresh(day,seed),Character=::DynamicCompanyProfile.Character.fresh(),Founded=day,Day=day,NextUID=0,NextRow=0,NextBattle=0,LastBattle=0,
            Counters=counters,Members={},History=[],Honours={},ProviderKeys={},Progress={},Contract=null,
            LastCasualtyFree=null};
    },
    add=function(data,key,amount=1) {
        this.integer(amount);local old=data.Counters[key];
        if(amount>this.Max-old)throw "DCP counter exhausted";
        data.Counters[key]=old+amount;
    },
    participants=function(rows) {
        if(typeof rows!="array" || rows.len()>this.ParticipantLimit)throw "DCP participant limit";
        local out=[],seen={};
        foreach(row in rows) {
            this.fields(row,["UID","Name","DossierUID"]);this.integer(row.UID,1);this.text(row.Name,96);
            if(row.DossierUID!=null)this.integer(row.DossierUID,1);
            if(row.UID.tostring() in seen)throw "DCP duplicate participant";
            seen[row.UID.tostring()]<-true;out.push(this.copy(row));
        }
        return out;
    },
    row=function(data,kind,title,text,participants=null,owner="native") {
        if(["battles","contracts","people","stories"].find(kind)==null)throw "DCP invalid category";
        this.text(title,96);this.text(text);local people=this.participants(participants==null ? [] : participants);
        foreach(person in people)if(person.UID>data.NextUID)throw "DCP participant identity was never allocated";
        if(data.NextRow==this.Max)throw "DCP record identity exhausted";
        local row={ID=++data.NextRow,Day=data.Day,Kind=kind,Title=title,Text=text,Participants=people,Owner=owner};
        data.History.push(row);
        local count=0;foreach(r in data.History)count+=r.Participants.len();
        while(data.History.len()>this.HistoryLimit || count>this.ParticipantBudget) {
            count-=data.History[0].Participants.len();data.History.remove(0);
        }
        return row.ID;
    },
    member=function(data,name,founder=false,uid=null,dossierUID=null) {
        this.text(name,96);
        if(uid!=null) {
            this.integer(uid,1);
            if(!(uid.tostring() in data.Members))throw "DCP unknown retained member";
            data.Members[uid.tostring()].Name=name;return uid;
        }
        if(data.Members.len()>=64 || data.NextUID==this.Max)throw "DCP member capacity";
        uid=++data.NextUID;
        data.Members[uid.tostring()] <- {UID=uid,Name=name,Joined=data.Day,DossierUID=dossierUID};
        this.add(data,founder ? "founders" : "hires");
        data.Counters.peak_roster=::Math.max(data.Counters.peak_roster,data.Members.len());
        if(!founder)this.row(data,"people",name+" joined","A new brother joined the company.",[{UID=uid,Name=name,DossierUID=dossierUID}]);
        return uid;
    },
    depart=function(data,uid,reason="departed") {
        this.integer(uid,1);
        if(["fallen","dismissed","departed"].find(reason)==null)throw "DCP invalid departure";
        local key=uid.tostring();if(!(key in data.Members))return false;
        local m=data.Members[key],p={UID=m.UID,Name=m.Name,DossierUID=m.DossierUID};
        this.row(data,"people",m.Name+(reason=="fallen" ? " fell" : reason=="dismissed" ? " was dismissed" : " departed"),
            reason=="fallen" ? "His death was recorded by the company." : reason=="dismissed" ? "He was dismissed from company service." : "He left company service; the cause was not recorded.",[p]);
        this.add(data,reason);delete data.Members[key];return true;
    },
    battle=function(data,token,result,casualties,people,arena=false,place="Campaign battle") {
        this.integer(token,1);this.integer(casualties,0,64);
        if(["victory","defeat","withdrawal"].find(result)==null)throw "DCP invalid battle outcome";
        this.participants(people);this.text(place,96);
        if(token<=data.LastBattle)return false;
        if(token!=data.NextBattle)throw "DCP invalid battle identity";
        data.LastBattle=token;
        if(arena){this.add(data,"arena_battles");if(result=="victory")this.add(data,"arena_victories");return true;}
        this.add(data,"battles");this.add(data,result=="victory" ? "victories" : result=="withdrawal" ? "withdrawals" : "defeats");
        if(result=="victory")this.add(data,"streak");else data.Counters.streak=0;
        data.Counters.best_streak=::Math.max(data.Counters.best_streak,data.Counters.streak);
        data.Counters.most_casualties=::Math.max(data.Counters.most_casualties,casualties);
        if(result=="victory" && casualties==0){this.add(data,"casualty_free");data.LastCasualtyFree=data.Day;}
        this.row(data,"battles",place,"Result: "+result+". Company casualties: "+casualties+".",people);
        return true;
    },
    accept=function(data,id,title) {
        this.integer(id);this.text(title,96);
        if(data.Contract!=null) {if(data.Contract.NativeID==id)return false;throw "DCP overlapping contract";}
        data.Contract={NativeID=id,Title=title,Paid=0,Hint=""};this.add(data,"contracts");
        this.row(data,"contracts",title,"The company accepted this contract.");return true;
    },
    receipt=function(data,amount) {
        this.integer(amount);if(data.Contract==null || amount==0)return;
        if(amount>this.Max-data.Contract.Paid)throw "DCP contract receipts exhausted";
        this.add(data,"crowns",amount);data.Contract.Paid+=amount;
    },
    finish=function(data,id,result) {
        if(["completed","failed","cancelled"].find(result)==null)throw "DCP invalid contract outcome";
        if(data.Contract==null || data.Contract.NativeID!=id)return false;
        local c=data.Contract;this.add(data,result);
        if(result=="completed")data.Counters.best_contract=::Math.max(data.Counters.best_contract,c.Paid);
        this.row(data,"contracts",c.Title,"Contract "+result+". Crowns received: "+c.Paid+".");
        data.Contract=null;return true;
    },
    value=function(data,definition) {
        if(definition.Owner=="dcp") {
            if(definition.ID in data.Honours)return definition.Goal;
            if(definition.Metric=="top_three")return ::DynamicCompanyProfile.Benefits.progress(data,"Top");
            if(definition.Metric=="unique_lead")return ::DynamicCompanyProfile.Benefits.progress(data,"Lead");
            if(definition.Metric=="rival_defeated")return ::DynamicCompanyProfile.Rivals.defeated(data);
            return definition.Metric=="days" ? data.Day-data.Founded+1 : data.Counters[definition.Metric];
        }
        return definition.ID in data.Progress ? data.Progress[definition.ID] : 0;
    },
    reconcile=function(data) {
        foreach(id,def in ::DynamicCompanyProfile.Definitions) {
            if(!(id in data.Honours) && this.value(data,def)>=def.Goal) {
                if(data.Honours.len()>=::DynamicCompanyProfile.Honours.Limit)throw "DCP honour capacity";
                data.Honours[id]<-{ID=id,Name=def.Name,Description=def.Description,Tier=def.Tier,Icon=def.Icon,Owner=def.Owner,Day=data.Day};
            }
        }
    },
    validate=function(data) {
        this.fields(data,["Schema","Ventures","Options","Rivals","RankBenefits","Companies","Living","Character","Founded","Day","NextUID","NextRow","NextBattle","LastBattle","Counters","Members","History","Honours","ProviderKeys","Progress","Contract","LastCasualtyFree"]);
        if(data.Schema!=6)throw "DCP unsupported save schema";
        this.integer(data.Founded,1);this.integer(data.Day,data.Founded);
        foreach(k in ["NextUID","NextRow","NextBattle","LastBattle"])this.integer(data[k]);
        if(data.LastBattle>data.NextBattle)throw "DCP invalid battle sequence";
        this.fields(data.Counters,this.Counters);foreach(k,v in data.Counters)this.integer(v);
        if(data.Counters.battles!=data.Counters.victories+data.Counters.defeats+data.Counters.withdrawals)throw "DCP inconsistent battles";
        if(data.Counters.best_streak<data.Counters.streak || data.Counters.arena_victories>data.Counters.arena_battles)throw "DCP inconsistent streak/arena";
        local c=data.Counters;
        if(c.casualty_free>c.victories || c.best_streak>c.victories || c.best_contract>c.crowns
            || c.battles+c.arena_battles>data.LastBattle)throw "DCP inconsistent lifetime totals";
        if(typeof data.Members!="table" || data.Members.len()>64)throw "DCP invalid members";
        foreach(k,m in data.Members) {
            this.fields(m,["UID","Name","Joined","DossierUID"]);this.integer(m.UID,1,data.NextUID);
            if(k!=m.UID.tostring())throw "DCP member identity mismatch";
            this.text(m.Name,96);this.integer(m.Joined,data.Founded,data.Day);if(m.DossierUID!=null)this.integer(m.DossierUID,1);
        }
        if(c.peak_roster<data.Members.len() || data.NextUID!=c.founders+c.hires
            || data.NextUID!=data.Members.len()+c.fallen+c.dismissed+c.departed)throw "DCP inconsistent membership totals";
        if(typeof data.History!="array" || data.History.len()>this.HistoryLimit)throw "DCP invalid history";
        local last=0,people=0;
        foreach(r in data.History) {
            this.fields(r,["ID","Day","Kind","Title","Text","Participants","Owner"]);
            this.integer(r.ID,last+1,data.NextRow);last=r.ID;this.integer(r.Day,data.Founded,data.Day);
            if(["battles","contracts","people","stories"].find(r.Kind)==null)throw "DCP invalid saved category";
            this.text(r.Title,96);this.text(r.Text);this.id(r.Owner);this.participants(r.Participants);people+=r.Participants.len();
            foreach(person in r.Participants)if(person.UID>data.NextUID)throw "DCP invalid historical participant identity";
        }
        if(people>this.ParticipantBudget)throw "DCP participant budget";
        if(typeof data.Honours!="table" || data.Honours.len()>::DynamicCompanyProfile.Honours.Limit)throw "DCP invalid honours";
        foreach(k,h in data.Honours) {
            this.fields(h,["ID","Name","Description","Tier","Icon","Owner","Day"]);
            if(k!=h.ID)throw "DCP honour identity mismatch";
            this.id(h.ID);this.id(h.Owner);this.text(h.Name,96);this.text(h.Description,240);
            ::DynamicCompanyProfile.Honours.validateArt(h.Tier,h.Icon);this.integer(h.Day,data.Founded,data.Day);
        }
        if(typeof data.ProviderKeys!="table" || data.ProviderKeys.len()>8 || typeof data.Progress!="table" || data.Progress.len()>10)throw "DCP invalid provider storage";
        foreach(owner,keys in data.ProviderKeys){this.id(owner);if(typeof keys!="table" || keys.len()>128)throw "DCP story capacity";foreach(key,v in keys){this.id(key);if(v!=true)throw "DCP invalid story key";}}
        foreach(k,v in data.Progress){this.id(k);this.integer(v);}
        if(data.Contract!=null) {
            this.fields(data.Contract,["NativeID","Title","Paid","Hint"]);this.integer(data.Contract.NativeID);this.text(data.Contract.Title,96);this.integer(data.Contract.Paid);
            if(["","failed","cancelled"].find(data.Contract.Hint)==null)throw "DCP invalid contract hint";
        }
        if(c.contracts!=c.completed+c.failed+c.cancelled+(data.Contract==null ? 0 : 1))throw "DCP inconsistent contract totals";
        if(data.LastCasualtyFree!=null)this.integer(data.LastCasualtyFree,data.Founded,data.Day);
        ::DynamicCompanyProfile.Companies.validate(data.Companies,data.Founded,data.Day);
        ::DynamicCompanyProfile.Rivals.validate(data);::DynamicCompanyProfile.Ventures.validate(data);::DynamicCompanyProfile.Benefits.validate(data);
        ::DynamicCompanyProfile.Living.validate(data);::DynamicCompanyProfile.Character.validate(data);this.copy(data);return data;
    }
};
