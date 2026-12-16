// Catch-up fates belong to their resolved ledger day, not the observing day.
return function(check) {
    local D=::DynamicCompanyProfile,C=D.Core,V=D.Ventures,K=D.Companies;
    local fresh=function(seed) {local data=C.fresh(1,null,seed);V.initialize(data);return data;};
    local data=fresh(63),v=data.Ventures.Companies.venture_1;
    v.Treasury=0;v.Troops=[1,0,0];local due=v.Job.Due;
    local initial=C.copy(data.Companies.Records[v.UID.tostring()]);
    V.tick(data,1000);v=data.Ventures.Companies.venture_1;
    local record=data.Companies.Records[v.UID.tostring()];
    check(v.State=="destroyed" && v.LastDay==due && record.FateDay==due,"catch-up destruction retains its actual resolution date");
    check(record.Accounted==due && record.Score==initial.Score-(due-initial.Accounted)*3,"catch-up destruction stops estimate decay at its terminal date");
    check(data.Day==1000,"observed campaign day remains current after a historical destruction");
    C.validate(data);
    data=fresh(12345);V.tick(data,8);v=data.Ventures.Companies.venture_1;v.Treasury=0;
    local closedAt=::Math.max(v.Job.SettledDay+7,v.NextTransition),observed=closedAt+30;
    V.tick(data,observed);v=data.Ventures.Companies.venture_1;record=data.Companies.Records[v.UID.tostring()];
    check(v.State=="closed" && v.LastDay==closedAt && record.FateDay==closedAt && record.Status=="unknown","insolvent catch-up closure uses its earlier resolution date");
    check(record.Accounted==closedAt && data.Day==observed,"insolvent closure separates estimate and world clocks");
    local retained=C.copy(record);V.tick(data,observed+10);record=data.Companies.Records[v.UID.tostring()];
    check(record.FateDay==retained.FateDay && record.Score==retained.Score && record.Accounted==retained.Accounted,"later ticking cannot redraft a terminal fate or decay it further");
    C.validate(data);
    data=fresh(63);v=data.Ventures.Companies.venture_1;v.Treasury=0;v.Troops=[1,0,0];due=v.Job.Due;
    for(local day=2;day<=due;day++)V.tick(data,day);
    record=data.Companies.Records[v.UID.tostring()];
    check(record.FateDay==due && record.Accounted==due && data.Day==due,"ordinary daily terminal resolution keeps its existing date");
    C.validate(data);
    local raw=function(x){local parts=D.CompactCodec.pack(x,"tags").Chunks,out="";foreach(part in parts)out+=part;return out;};
    local reload=function(x){local f=flags();D.Mod.Serialization.flagSerialize("Company",D.CompactCodec.pack(x),f);return D.Persistence.read(f);};
    foreach(early in [false,true]) {
        data=fresh(12345);v=data.Ventures.Companies.venture_1;v.Treasury=20000;v.Job.Sequence=C.Max-32;
        local uid=v.UID,other=K.register(data.Companies,"native","native",70001,"Witnessed company","",1,2000);
        data.Companies.Records[uid.tostring()].Score=2000;
        V.tick(data,1000);v=data.Ventures.Companies.venture_1;record=data.Companies.Records[uid.tostring()];
        check(v.State=="offscreen" && v.LastDay<1000 && v.Job.Sequence==C.Max,"64-boundary catch-up leaves valid unresolved work before terminal closure");
        local before=C.copy(record),projected=C.copy(record);K.account(projected,1000);
        K.publish(data.Companies,1000,2000);
        local row=null;foreach(r in data.Companies.Current.Rows)if(r.UID==uid)row=r;
        check(row!=null && row.Score==projected.Score && row.Score==0 && row.Rank!=null,"normal report still projects current-day decay and standings to zero");
        check(record.Score==before.Score && record.Accounted==before.Accounted,"report projection cannot consume an unresolved venture estimate clock");
        if(early) {
            data.Day=1001;K.close(data.Companies,other,1001,true,true);
            check(K.publish(data.Companies,1001,2100,true,[other]) && data.Companies.NextReport==1007,"witnessed early report keeps normal cadence during pending catch-up");
            check(record.Score==before.Score && record.Accounted==before.Accounted,"early report also leaves the unresolved canonical estimate untouched");
        }
        local observed=data.Day,published=raw(data.Companies.Current);
        data=reload(data);record=data.Companies.Records[uid.tostring()];
        check(record.Score==before.Score && record.Accounted==before.Accounted,"actual MSU roundtrip preserves the independent report and catch-up clocks");
        V.tick(data,observed);v=data.Ventures.Companies.venture_1;record=data.Companies.Records[uid.tostring()];
        local expected=C.copy(before);K.account(expected,v.LastDay);
        check(v.State=="closed" && v.LastDay<observed && record.FateDay==v.LastDay && record.Accounted==v.LastDay,"same-observed-day catch-up closes at its cursor after an intervening report");
        check(record.Score==expected.Score && record.Score>0,"terminal estimate retains earned pre-fate value despite an earlier zero-floor report");
        check(raw(data.Companies.Current)==published,"later resolution cannot rewrite an already published snapshot");
        data.Day=1007;check(K.publish(data.Companies,1007,2100),"next ordinary report publishes the resolved historical fate");
        row=null;foreach(r in data.Companies.Current.Rows)if(r.UID==uid)row=r;
        check(row.Status=="unknown" && row.FateDay==v.LastDay && row.Score==expected.Score && row.Rank==null,"next report exposes the true fate date and its frozen estimate");
        check(raw(data.Companies.Previous)==published,"previous report remains immutable through fate publication");
        C.validate(data);data=reload(data);C.validate(data);
    }
    data=fresh(12345);V.tick(data,8);v=data.Ventures.Companies.venture_1;
    check(V.beginPhysical(data,"venture_1",5001,8,"banner_01",100,101),"physical accounting control starts from a real-bound venture");
    local native=K.register(data.Companies,"native","native",70001,"Native control","",1,2000);
    local addon=K.register(data.Companies,"test_account","addon",70002,"Addon control","",1,2000,"control");
    K.publish(data.Companies,8,2000);record=data.Companies.Records[v.UID.tostring()];
    check(record.Accounted==8 && record.Score==1600-7*3,"physical venture canonical accounting retains normal observed-day decay");
    check(data.Companies.Records[native.tostring()].Accounted==8 && data.Companies.Records[native.tostring()].Score==1979
        && data.Companies.Records[addon.tostring()].Accounted==8 && data.Companies.Records[addon.tostring()].Score==1979,"native and foreign addon accounting remain unchanged");
    C.validate(data);
};
