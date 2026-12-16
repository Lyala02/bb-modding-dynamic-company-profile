local D=::DynamicCompanyProfile;
D.Benefits <- {
    PayAvailable=false,
    fresh=function(day) {return {Schema=2,Observed=day,Report=0,RegularDay=null,Top={Since=null,Confirmed=null,Days=0},Lead={Since=null,Confirmed=null,Days=0}};},
    eligibility=function(data,renown) {
        local report=data.Companies.Current,field=0,player=null,leaders=0;
        if(report!=null)foreach(r in report.Rows)if(r.Status=="active" && r.Score!=null) {
            if(r.UID==1)player=r;else field++;
            if(r.Rank==1)leaders++;
        }
        return {Top=player!=null && field>=4 && player.Rank!=null && player.Rank<=3 && player.Score>=2500 && renown>=2500,
            Lead=player!=null && field>=4 && player.Rank==1 && leaders==1 && player.Score>=6000 && renown>=6000,
            Rank=player==null ? null : player.Rank,Field=field,Score=player==null ? null : player.Score,Unique=leaders==1};
    },
    update=function(data,day,renown) {
        local s=data.RankBenefits,C=::DynamicCompanyProfile.Core;C.integer(day,data.Founded);C.integer(renown);
        if(day<s.Observed)throw "DCP benefit clock moved backwards";
        local consecutive=day==s.Observed+1;s.Observed=day;
        local e=this.eligibility(data,renown),report=data.Companies.Current;
        // Missing observations and live renown dips pause progress. They are not
        // a published loss of rank, nor evidence for unobserved elapsed days.
        foreach(k in ["Top","Lead"])if(consecutive && e[k] && s[k].Since!=null)s[k].Days=::Math.min(7,s[k].Days+1);
        if(report==null || s.Report==report.ID)return;
        s.Report=report.ID;
        foreach(k in ["Top","Lead"])if(!e[k]){s[k].Since=null;s[k].Confirmed=null;s[k].Days=0;}
        if(report.Early)return; // Published losses can reset; early reports never start or grant.
        local overdue=s.RegularDay!=null && report.Day-s.RegularDay>7;s.RegularDay=report.Day;
        foreach(k in ["Top","Lead"]) {
            local track=s[k];
            if(!e[k])continue;
            if(overdue || track.Since==null){track.Since=day;track.Confirmed=null;track.Days=0;}
            else if(track.Days>=7 && track.Confirmed==null)track.Confirmed=day;
        }
        ::DynamicCompanyProfile.Core.reconcile(data);
    },
    progress=function(data,key) {
        local s=data.RankBenefits[key];return s.Confirmed!=null ? 7 : ::Math.min(6,s.Days);
    },
    reason=function(data,e,key,renown) {
        if(data.Companies.Current==null)return "Awaiting the first company report.";
        if(e.Field<4)return "Needs four other assessed companies in the published report.";
        if(e.Rank==null || e.Rank>(key=="Lead" ? 1 : 3))return key=="Lead" ? "Needs first place in the published report." : "Needs a reported top-three place.";
        if(key=="Lead" && !e.Unique)return "The published lead is tied.";
        local gate=key=="Lead" ? 6000 : 2500;
        if(e.Score==null || e.Score<gate || renown<gate)return "Needs "+gate+" reported and current renown.";
        if(data.RankBenefits[key].Confirmed!=null)return "Confirmed by a normal report on day "+data.RankBenefits[key].Confirmed+".";
        if(data.RankBenefits[key].Since==null)return "Awaiting a qualifying normal report.";
        return "Needs seven complete observed days and a confirming normal report.";
    },
    read=function(data) {
        local s=data.RankBenefits,renown=::DynamicCompanyProfile.CompanyRuntime.score(),e=this.eligibility(data,renown);
        local percent=s.Lead.Confirmed!=null && e.Lead ? 4 : s.Top.Confirmed!=null && e.Top ? 2 : 0;
        return {ReportID=data.Companies.Current==null ? 0 : data.Companies.Current.ID,ReportDay=data.Companies.Current==null ? null : data.Companies.Current.Day,
            Rank=e.Rank,Competitors=e.Field,TopDays=this.progress(data,"Top"),LeadDays=this.progress(data,"Lead"),
            TopActive=s.Top.Confirmed!=null && e.Top,LeadActive=s.Lead.Confirmed!=null && e.Lead,
            TopConfirmed=s.Top.Confirmed,LeadConfirmed=s.Lead.Confirmed,TopEarned="dcp_top_three" in data.Honours,LeadEarned="dcp_unique_lead" in data.Honours,
            TopReason=this.reason(data,e,"Top",renown),LeadReason=this.reason(data,e,"Lead",renown),EligiblePercent=percent,PayAvailable=this.PayAvailable,PayEnabled=data.Options.RankPay,
            ProspectivePercent=0,Reason="Rank pay is unavailable; contract rewards are unchanged.",RivalsEnabled=data.Options.Rivals};
    },
    validate=function(data) {
        local C=::DynamicCompanyProfile.Core,s=data.RankBenefits;C.fields(s,["Schema","Observed","Report","RegularDay","Top","Lead"]);
        if(s.Schema!=2)throw "DCP unsupported benefits schema";C.integer(s.Observed,data.Founded,data.Day);C.integer(s.Report,0,data.Companies.Sequence);
        if(s.RegularDay!=null)C.integer(s.RegularDay,data.Founded,s.Observed);
        foreach(k in ["Top","Lead"]) {
            local t=s[k];C.fields(t,["Since","Confirmed","Days"]);C.integer(t.Days,0,7);
            if(t.Since!=null)C.integer(t.Since,data.Founded,s.Observed);
            if(t.Since==null && (t.Days!=0 || t.Confirmed!=null))throw "DCP orphan observed rank days";
            if(t.Since!=null && t.Days>s.Observed-t.Since)throw "DCP unobserved rank duration";
            if(t.Confirmed!=null){if(t.Since==null || s.RegularDay==null || t.Days!=7)throw "DCP orphan rank confirmation";C.integer(t.Confirmed,t.Since+7,s.RegularDay);}
            if(t.Since!=null && (s.RegularDay==null || t.Since>s.RegularDay))throw "DCP orphan rank duration";
            if(t.Since!=null && s.Report==0)throw "DCP unreported rank duration";
        }
        if(data.Companies.Current==null && (s.Report!=0 || s.RegularDay!=null))throw "DCP orphan benefit report";
        return s;
    }
};
