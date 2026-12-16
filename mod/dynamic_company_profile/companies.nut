// Plain campaign registry. Live bindings and observation are in companies_runtime.nut.
local D=::DynamicCompanyProfile;
D.Companies <- {
    fresh=function(day) {
        local s={Schema=1,NextUID=1,Records={},Keys={},Defeated=0,Sequence=0,NextReport=0,Current=null,Previous=null};
        s.Records["1"]<-this.record(1,"dcp","player",0,"Company","",day,null);return s;
    },
    record=function(uid,owner,kind,nativeID,name,banner,day,score) {
        return {UID=uid,Owner=owner,Kind=kind,NativeID=nativeID,Name=name,Banner=banner,Registered=day,
            Status="active",FateDay=null,PlayerCredit=false,Score=score,Accounted=day,Employer=null,Region=null,Gap=false,Focus=null,Standing=null,News=null,MissingDay=null,Captain=null,History=null};
    },
    banner=function(value) {
        if(typeof value!="string" || value.len()>96)throw "DCP invalid company banner";
        if(value=="")return value;
        if(value.len()<8 || value.slice(0,7)!="banner_")throw "DCP invalid company banner";
        foreach(c in value)if(!((c>=97 && c<=122)||(c>=48 && c<=57)||c==95))throw "DCP invalid company banner";
        return value;
    },
    estimate=function(strength) {
        if(["integer","float"].find(typeof strength)==null || strength!=strength || strength<=0 || strength>100000)return null;
        return ((100.0+4.0*strength)/25.0+0.5).tointeger()*25;
    },
    count=function(s,kind=null) {
        local n=0;foreach(k,r in s.Records)if(r.Status=="active" && (kind==null || r.Kind==kind))n++;return n;
    },
    // Eight shared rows for native observations and external providers. Residents and the old venture ledger are separate.
    observation=function(s) {
        local n=0;foreach(k,r in s.Records)if(r.Status=="active" && r.Kind!="player" && r.Owner!="dcp_living" && r.Owner!="dcp_ventures" && r.Owner!="dcp_rivals")n++;return n;
    },
    residents=function(s) {local n=0;foreach(k,r in s.Records)if(r.Status=="active" && r.Owner=="dcp_living")n++;return n;},
    externalKeys=function(s) {
        local n=0;foreach(k,uid in s.Keys)if(k.find("dcp_rivals:")!=0 && k.find("dcp_ventures:")!=0 && k.find("dcp_living:")!=0)n++;return n;
    },
    protected=function(s,r) {
        if(r.Owner=="dcp_rivals" || r.Owner=="dcp_ventures")return true;
        foreach(k,uid in s.Keys)if(uid==r.UID && k.find("dcp_rivals:")==0)return true;
        return false;
    },
    register=function(s,owner,kind,nativeID,name,banner,day,score,key=null) {
        local C=::DynamicCompanyProfile.Core;C.id(owner);C.text(name,96);this.banner(banner);C.integer(day,1);
        if(owner=="dcp_living" || owner=="dcp_ventures")C.integer(nativeID,0);else C.integer(nativeID,1);
        if(["native","addon"].find(kind)==null)throw "DCP invalid company kind";
        if(score!=null)C.integer(score,0,1000000);
        local charter=null;if(key!=null){local prefix=owner=="dcp_living" ? "dcp_rivals" : owner;charter=prefix+":"+C.id(key);}
        if(kind=="addon" && charter==null && owner!="dcp_living")throw "DCP company charter required";
        if(charter!=null && charter in s.Keys)return null;
        if(this.count(s)>=24 || this.residents(s)+(owner=="dcp_living" ? 1 : 0)>15 || s.NextUID==C.Max)return null;
        if(owner!="dcp_living" && owner!="dcp_ventures" && owner!="dcp_rivals" && this.observation(s)>=8)return null;
        if(charter!=null && (s.Keys.len()>=64 || (owner!="dcp_living" && owner!="dcp_rivals" && this.externalKeys(s)>=60)))return null;
        local uid=++s.NextUID;
        s.Records[uid.tostring()]<-this.record(uid,owner,kind,nativeID,name,banner,day,score);
        if(charter!=null)s.Keys[charter]<-uid;
        return uid;
    },
    // Internal procedural identity allocation; no provider slot or native party required.
    registerVirtual=function(s,key,name,banner,day,score) {
        local C=::DynamicCompanyProfile.Core;C.id(key);C.text(name,96);this.banner(banner);C.integer(day,1);C.integer(score,0,1000000);
        local charter="dcp_ventures:"+key;
        if(charter in s.Keys || this.count(s)>=24 || s.Keys.len()>=64 || s.NextUID==C.Max)return null;
        local uid=++s.NextUID;s.Records[uid.tostring()]<-this.record(uid,"dcp_ventures","addon",0,name,banner,day,score);s.Keys[charter]<-uid;
        return uid;
    },
    account=function(r,day) {
        if(day<r.Accounted)throw "DCP company date moved backwards";
        if(r.Status=="active" && r.Kind!="player" && r.Score!=null) {
            local elapsed=day-r.Accounted;
            r.Score=elapsed>r.Score/3 ? 0 : ::Math.max(0,r.Score-elapsed*3);
        }
        r.Accounted=day;
    },
    // A resident still catching up must not have fame or its date pushed past the simulation.
    accountObserved=function(s,r,day) {
        local D=::DynamicCompanyProfile;
        if(r.Owner=="dcp_living" && D.Data!=null && D.Data.Companies==s && D.Data.Living.Opened && D.Data.Living.Cursor<day) {
            if(D.Data.Living.Cursor<r.Accounted)return;
            day=D.Data.Living.Cursor;
        }
        this.account(r,day);
    },
    prune=function(s,keep=null) {
        local closed=[],pruned=false;foreach(k,r in s.Records)if(r.Status!="active")closed.push(r);
        closed.sort(function(a,b){return a.FateDay!=b.FateDay ? a.FateDay-b.FateDay : a.UID-b.UID;});
        while(closed.len()>32){local at=0;while(at<closed.len() && (closed[at].UID==keep || this.protected(s,closed[at])))at++;
            if(at>=closed.len())throw "DCP protected archive capacity";local r=closed.remove(at);delete s.Records[r.UID.tostring()];pruned=true;}
        // Every owner shares this archive. A native or provider ending can
        // evict an old resident too; repair only the exact current campaign.
        local D=::DynamicCompanyProfile;
        if(pruned && "Living" in D && D.Data!=null && D.Data.Companies==s)D.Living.dropMissing(D.Data);
    },
    close=function(s,uid,day,destroyed=false,credit=false,disbanded=false) {
        local key=uid.tostring();if(uid==1 || !(key in s.Records))return false;
        if(disbanded && destroyed)throw "DCP contradictory company end";
        local r=s.Records[key];if(r.Status=="destroyed" || r.Status=="disbanded" || (!destroyed && !disbanded && r.Status=="unknown"))return false;
        this.account(r,day);r.Status=disbanded ? "disbanded" : destroyed ? "destroyed" : "unknown";r.FateDay=day;r.PlayerCredit=destroyed && credit && !disbanded;
        if(r.PlayerCredit){if(s.Defeated==::DynamicCompanyProfile.Core.Max)throw "DCP company counter exhausted";s.Defeated++;}
        this.prune(s,uid);return true;
    },
    restore=function(s,r,day) {
        if(r.Status!="unknown")return r.Status=="active";
        if(this.count(s)>=24 || (r.Owner=="dcp_living" && this.residents(s)>=15) || (r.Owner!="dcp_living" && r.Owner!="dcp_ventures" && r.Owner!="dcp_rivals" && this.observation(s)>=8))return false;
        // Fame was not observed during an unknown gap; account elapsed fading on rediscovery.
        r.Status="active";this.account(r,day);r.FateDay=null;r.Gap=true;return true;
    },
    view=function(r) {
        local C=::DynamicCompanyProfile.Core;
        local unresolved=r.Owner=="dcp_living" && r.Status=="active" && r.MissingDay!=null;
        return {UID=r.UID,Owner=r.Owner,Kind=r.Kind,Name=r.Name,Banner=r.Banner,Registered=r.Registered,
            Status=unresolved ? "unknown" : r.Status,FateDay=unresolved ? r.MissingDay : r.FateDay,PlayerCredit=r.PlayerCredit,Score=r.Score,
            Source=r.Kind=="player" ? "Native Renown" : r.Kind=="native" ? "Estimated Renown" : "Provider Estimate",
            Employer=C.copy(r.Employer),Region=C.copy(r.Region),Gap=r.Gap,Rank=null,Movement=null,Focus=r.Focus,Standing=r.Standing,News=C.copy(r.News),Captain=C.copy(r.Captain),History=C.copy(r.History)};
    },
    reservedUnknown=function(row) {return row.Owner=="dcp_living" && row.Status=="unknown";},
    reportView=function(r,day) {
        // Reports estimate today's standing without advancing unresolved
        // offscreen work beyond its catch-up cursor.
        if(r.Status=="active" && r.Owner=="dcp_ventures" && r.NativeID==0) {
            r=::DynamicCompanyProfile.Core.copy(r);this.account(r,day);
        }
        return this.view(r);
    },
    reportedFade=function(score, elapsed) {
        return elapsed>score/3 ? 0 : ::Math.max(0,score-elapsed*3);
    },
    publish=function(s,day,playerScore,early=false,changes=null) {
        local C=::DynamicCompanyProfile.Core;C.integer(day,1);C.integer(playerScore);
        if(s.Sequence==C.Max)throw "DCP report identity exhausted";
        if(!early && s.Current!=null && day<s.NextReport)return false;
        if(s.Current==null || day>=s.NextReport)early=false;
        local rows=[];s.Records["1"].Score=playerScore;
        foreach(k,r in s.Records)if(r.Status=="active" && (r.Owner!="dcp_ventures" || r.NativeID!=0))this.accountObserved(s,r,day);
        if(!early)foreach(k,r in s.Records)rows.push(this.reportView(r,day));
        else {
            if(typeof changes!="array" || changes.len()==0 || changes.len()>23)throw "DCP early report requires witnessed changes";
            local seen={};
            foreach(old in s.Current.Rows) {
                local k=old.UID.tostring();seen[k]<-true;
                if(old.Owner=="dcp_living" && changes.find(old.UID)==null) {
                    // Other residents' work, force and fate remain the last published account.
                    local row=C.copy(old);row.Rank=null;row.Movement=null;
                    if(row.Status=="active" && row.Score!=null) {
                        local elapsed=day-s.Current.Day;row.Score=this.reportedFade(row.Score, elapsed);
                    }
                    rows.push(row);
                }
                else if(k in s.Records && (old.UID==1 || changes.find(old.UID)!=null || (old.Status=="active" && s.Records[k].Status=="active"))) {
                    local row=this.reportView(s.Records[k],day);
                    rows.push(row);
                }
                else {
                    // Preserve unreported fates until the normal report, including their public knowledge.
                    local row=C.copy(old);row.Rank=null;row.Movement=null;
                    if(row.Status=="active" && row.Score!=null){local elapsed=day-s.Current.Day;row.Score=this.reportedFade(row.Score, elapsed);}
                    rows.push(row);
                }
            }
            foreach(uid in changes) {
                C.integer(uid,2,s.NextUID);local k=uid.tostring();
                local confirmed=k in s.Records && s.Records[k].Status=="destroyed";
                if(!confirmed && k in s.Records) {
                    local record=s.Records[k];
                    if(record.Owner=="dcp_living" && record.Status=="active" && record.Captain!=null && typeof record.History=="array")
                        foreach(entry in record.History)if(entry.Kind=="loss" && entry.Day==day && entry.Provenance=="observed" && (entry.Result=="dead" || entry.Result=="escaped"))confirmed=true;
                }
                if(!confirmed)throw "DCP early change requires a confirmed company fate or observed captain loss";
                if(!(k in seen))rows.push(this.reportView(s.Records[k],day));
            }
            local closed=[];foreach(r in rows)if(r.Status!="active" && !this.reservedUnknown(r))closed.push(r);
            closed.sort(function(a,b){return a.FateDay!=b.FateDay ? a.FateDay-b.FateDay : a.UID-b.UID;});
            while(closed.len()>32){local at=0;while(changes.find(closed[at].UID)!=null)at++;local removed=closed.remove(at);rows.remove(rows.find(removed));}
        }
        rows.sort(function(a,b){
            if(a.Status!=b.Status)return a.Status<b.Status ? -1 : 1;
            if(a.Status!="active")return a.FateDay!=b.FateDay ? b.FateDay-a.FateDay : b.UID-a.UID;
            if(a.Score!=b.Score){if(a.Score==null)return 1;if(b.Score==null)return -1;return a.Score>b.Score ? -1 : 1;}
            return a.UID-b.UID;
        });
        local position=0,rank=0,last=null;
        foreach(r in rows)if(r.Status=="active" && r.Score!=null) {
            position++;if(last==null || last!=r.Score)rank=position;r.Rank=rank;last=r.Score;
            if(s.Current!=null)foreach(old in s.Current.Rows)if(old.UID==r.UID && old.Status=="active" && old.Rank!=null)r.Movement=old.Rank-r.Rank;
        }
        s.Previous=s.Current;s.Current={ID=++s.Sequence,Day=day,Early=early,Rows=rows};
        if(!early || s.NextReport==0)s.NextReport=day> C.Max-7 ? C.Max : day+7;
        return true;
    },
    Basis="Your score is renown at publication. Resident companies have reported assessments of their retained force and experience. Other regional companies use estimates from observed troop strength or a provider's starting assessment; those estimates fade over time and change after confirmed battles against you. Employment accounts do not confirm native battles or completion of your contracts. Employer, region and outcomes are dated knowledge, not current whereabouts.",
    query=function(s,page,filter) {
        local C=::DynamicCompanyProfile.Core;C.integer(page,0,100000);
        if(["active","destroyed","unknown","disbanded"].find(filter)==null)throw "DCP invalid company filter";
        local rows=[],all=[];
        if(s.Current!=null)foreach(r in s.Current.Rows)if(r.Status==filter)all.push(r);
        for(local i=page*25;i<all.len() && i<page*25+25;i++)rows.push(C.copy(all[i]));
        return {Page=page,PageSize=25,Filter=filter,Total=all.len(),Rows=rows,ReportID=s.Current==null ? 0 : s.Current.ID,
            Day=s.Current==null ? null : s.Current.Day,Early=s.Current==null ? false : s.Current.Early,NextReport=s.NextReport==0 ? null : s.NextReport,
            Basis=this.Basis};
    },
    validate=function(s,founded,day) {
        local C=::DynamicCompanyProfile.Core;
        C.fields(s,["Schema","NextUID","Records","Keys","Defeated","Sequence","NextReport","Current","Previous"]);
        if(s.Schema!=1)throw "DCP unsupported companies schema";
        C.integer(s.NextUID,1);C.integer(s.Defeated,0,s.NextUID-1);C.integer(s.Sequence);C.integer(s.NextReport);
        if(typeof s.Records!="table" || s.Records.len()>56 || !("1" in s.Records) || this.count(s)>24 || this.observation(s)>8 || this.residents(s)>15)throw "DCP company capacity";
        local closed=0,natives={},credited=0;
        foreach(k,r in s.Records) {
            C.fields(r,["UID","Owner","Kind","NativeID","Name","Banner","Registered","Status","FateDay","PlayerCredit","Score","Accounted","Employer","Region","Gap","Focus","Standing","News","MissingDay","Captain","History"]);
            C.integer(r.UID,1,s.NextUID);if(k!=r.UID.tostring())throw "DCP company identity mismatch";
            C.id(r.Owner);C.integer(r.NativeID,r.UID==1 || r.Owner=="dcp_ventures" || r.Owner=="dcp_living" ? 0 : 1);C.integer(r.Accounted,r.Registered,day);
            if(r.MissingDay!=null) {
                C.integer(r.MissingDay,r.Registered,day);
                if(r.Owner!="dcp_living" || r.Status!="active" || r.FateDay!=null || r.NativeID!=0 || r.PlayerCredit)throw "DCP invalid unresolved resident reservation";
            }
            if(["player","native","addon"].find(r.Kind)==null || (r.UID==1)!=(r.Kind=="player") || (r.Kind=="native" && r.Owner!="native") || (r.Kind=="player" && r.Owner!="dcp"))throw "DCP company ownership";
            this.validateView(this.view(r),founded,day,s.NextUID);
            if(r.Status!="active")closed++;
            if(r.Status=="active" && r.NativeID!=0){local key=r.NativeID.tostring();if(key in natives)throw "DCP duplicate active native binding";natives[key]<-true;}
            if(r.PlayerCredit)credited++;
        }
        if(closed>32 || credited>s.Defeated || s.Records["1"].Status!="active")throw "DCP company archive inconsistency";
        if(typeof s.Keys!="table" || s.Keys.len()>64 || this.externalKeys(s)>60)throw "DCP company charter capacity";
        local charters={};
        foreach(k,uid in s.Keys) {
            if(typeof k!="string")throw "DCP invalid charter";local parts=split(k,":");if(parts.len()!=2)throw "DCP invalid charter";
            C.id(parts[0]);C.id(parts[1]);C.integer(uid,2,s.NextUID);
            if(uid.tostring() in charters)throw "DCP duplicate charter";charters[uid.tostring()]<-parts[0];
            if(uid.tostring() in s.Records) {
                local bound=s.Records[uid.tostring()],ownerOk=bound.Owner==parts[0] || (parts[0]=="dcp_rivals" && bound.Owner=="dcp_living");
                if(bound.Kind!="addon" || !ownerOk)throw "DCP charter owner mismatch";
            }
        }
        foreach(k,r in s.Records)if(r.Kind=="addon" && r.Owner!="dcp_living" && !(k in charters))throw "DCP orphan addon company";
        if((s.Sequence==0)!=(s.Current==null) || (s.Sequence<2)!=(s.Previous==null))throw "DCP missing report";
        if(s.Sequence==0 && s.NextReport!=0)throw "DCP orphan cadence";
        foreach(report in [s.Previous,s.Current])if(report!=null) {
            C.fields(report,["ID","Day","Early","Rows"]);C.integer(report.ID,1,s.Sequence);C.integer(report.Day,founded,day);
            if(typeof report.Early!="bool" || typeof report.Rows!="array" || report.Rows.len()>56)throw "DCP invalid report";
            local seen={},active=0,reserved=0,player=false,scored=[];
            foreach(r in report.Rows) {
                this.validateView(r,founded,report.Day,s.NextUID);local k=r.UID.tostring();
                if(k in seen)throw "DCP duplicate report row";seen[k]<-true;
                if(r.Status=="active"){active++;}else if(this.reservedUnknown(r)){reserved++;}
                if(r.UID==1)player=r.Status=="active";
                if((r.Rank!=null)!=(r.Status=="active" && r.Score!=null))throw "DCP missing standing";
                if(r.Rank!=null)scored.push(r);
            }
            if(!player || active+reserved>24 || reserved>15 || report.Rows.len()-active-reserved>32)throw "DCP report capacity";
            scored.sort(function(a,b){return a.Score==b.Score ? a.UID-b.UID : b.Score-a.Score;});
            local pos=0,rank=0,last=null;foreach(r in scored){pos++;if(last==null || last!=r.Score)rank=pos;if(r.Rank!=rank)throw "DCP inconsistent report rank";last=r.Score;}
        }
        if(s.Current!=null && (s.Current.ID!=s.Sequence || s.NextReport<s.Current.Day || s.NextReport-s.Current.Day>7))throw "DCP inconsistent report cadence";
        if(s.Previous!=null && (s.Previous.ID!=s.Sequence-1 || s.Previous.Day>s.Current.Day))throw "DCP inconsistent previous report";
        if(s.Current!=null)foreach(r in s.Current.Rows) {
            local expected=null;
            if(r.Rank!=null && s.Previous!=null)foreach(old in s.Previous.Rows)if(old.UID==r.UID && old.Status=="active" && old.Rank!=null)expected=old.Rank-r.Rank;
            if(r.Movement!=expected)throw "DCP inconsistent standing movement";
        }
        return s;
    },
    validateView=function(r,founded,day,nextUID) {
        local C=::DynamicCompanyProfile.Core;
        C.fields(r,["UID","Owner","Kind","Name","Banner","Registered","Status","FateDay","PlayerCredit","Score","Source","Employer","Region","Gap","Rank","Movement","Focus","Standing","News","Captain","History"]);
        C.integer(r.UID,1,nextUID);C.id(r.Owner);C.text(r.Name,96);this.banner(r.Banner);C.integer(r.Registered,founded,day);
        if(["active","destroyed","unknown","disbanded"].find(r.Status)==null || typeof r.PlayerCredit!="bool" || typeof r.Gap!="bool")throw "DCP invalid company state";
        if((r.Status=="active")!=(r.FateDay==null) || (r.PlayerCredit && r.Status!="destroyed"))throw "DCP invalid company fate";
        if(r.FateDay!=null)C.integer(r.FateDay,r.Registered,day);
        if(r.Score!=null)C.integer(r.Score,0,r.Kind=="player" ? C.Max : 1000000);
        if(r.Rank!=null){C.integer(r.Rank,1,24);if(r.Status!="active" || r.Score==null)throw "DCP invalid standing";}
        if(r.Movement!=null)C.integer(r.Movement,-23,23);
        if(r.Focus!=null)::DynamicCompanyProfile.LivingDefs.focus(r.Focus);
        if(r.Standing!=null)C.text(r.Standing,96);
        if(r.News!=null) {
            C.fields(r.News,["Kind","Index","Work","Day"]);
            if(r.Owner!="dcp_living")throw "DCP foreign company news";
            C.integer(r.News.Kind,1,3);C.integer(r.News.Day,r.Registered,day);
            if(r.News.Kind==3) {
                C.integer(r.News.Index,1,12);
                if(r.News.Work!="")throw "DCP terminal news has a current assignment";
                local terminal=::DynamicCompanyProfile.LivingDefs.terminal(r.News.Index);
                if(r.Status!="destroyed" && r.Status!="disbanded")throw "DCP terminal news before reported fate";
                if(terminal.Disband!=(r.Status=="disbanded") || r.News.Day!=r.FateDay)throw "DCP terminal news contradicts fate";
            } else {
                C.integer(r.News.Index,0,2);::DynamicCompanyProfile.LivingDefs.assignment(r.News.Work);
            }
        }
        foreach(k in ["Employer","Region"])if(r[k]!=null){C.fields(r[k],["Name","Day"]);C.text(r[k].Name,96);C.integer(r[k].Day,r.Registered,day);}
        // A resident board slot has no captain until the living layer appoints one.
        // A partial pair is not a publication.
        if(r.Owner=="dcp_living") {
            if(r.Captain!=null || r.History!=null)::DynamicCompanyProfile.Captains.validatePublished(r.Captain,r.History,r.Registered,day);
        } else if(r.Captain!=null || r.History!=null)throw "DCP foreign captain";
        if(["player","native","addon"].find(r.Kind)==null || (r.UID==1)!=(r.Kind=="player") || (r.Kind=="native" && r.Owner!="native") || (r.Kind=="player" && r.Owner!="dcp") || (r.Kind=="addon" && ["dcp","native"].find(r.Owner)!=null) || r.Source!=(r.Kind=="player" ? "Native Renown" : r.Kind=="native" ? "Estimated Renown" : "Provider Estimate"))throw "DCP invalid company source";
    }
};
