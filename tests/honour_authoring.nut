// Source authoring check. The documented additions never enter the runtime ZIP.
return function(check,rejects,exampleSource) {
    local D=::DynamicCompanyProfile,C=D.Core;
    local mirrored=["dcp_ten_victories","dcp_thirty_days","dcp_ten_contracts"];
    local validateMirrors=function(definitions) {
        foreach(id in mirrored) {
            if(!(id in definitions))throw "Missing Character honour mirror: "+id;
            local metric=definitions[id].Metric;
            if(metric!="days" && C.Counters.find(metric)==null)
                throw "Character honour mirror requires days or a company counter: "+id;
        }
    };
    validateMirrors(D.Definitions);
    check(true,"all original Character honour mirrors use readable progress metrics");
    foreach(id in mirrored) {
        local changed=clone D.Definitions;
        changed[id]=clone changed[id];
        foreach(metric in ["top_three","unique_lead","rival_defeated"]) {
            changed[id].Metric=metric;
            rejects(function(){validateMirrors(changed);},"Character mirror rejects "+metric+" for "+id);
        }
    }

    if(exampleSource==null)return;
    local shipped=D.Definitions,shippedHonours=D.Honours,started=D.Started;
    D.Definitions={};D.Started=false;
    dofile(exampleSource);
    validateMirrors(D.Definitions);
    local recognition="dcp_twenty_victories",benefit="dcp_steady_company";
    check(!(recognition in shipped) && !(benefit in shipped) && D.Definitions.len()==11,
        "the two source examples are additions to the nine shipped honours");
    foreach(id,def in shipped) {
        if(def.Owner!="dcp")continue;
        foreach(key,value in def)check(D.Definitions[id][key]==value,"the example preserves "+id+"."+key);
        local before=id in shippedHonours.Effects ? shippedHonours.Effects[id] : null;
        local after=D.Honours.effect(id);
        check((before==null)==(after==null),"the example preserves presence of the "+id+" effect");
        if(before!=null)foreach(key,value in before)check(after[key]==value,"the example preserves "+id+" effect "+key);
    }

    local data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});
    data.Day=2;
    local win=function(token) {
        data.NextBattle=token;C.battle(data,token,"victory",0,[]);C.reconcile(data);
    };
    win(1);win(2);
    check(!(benefit in data.Honours) && D.Passives.read(data).XPPercent==0,
        "two victories do not earn the documented streak benefit");
    data.Day=3;win(3);
    check(data.Honours[benefit].Day==3 && D.Passives.read(data).XPPercent==2
        && D.Passives.description(benefit)=="+2% company experience.","the documented third victory earns the honour and its XP");
    local character=D.Character.present(data),rows=[];
    foreach(row in character.Rows)if(row.ID.find("dcp_")==0)rows.push(row.ID);
    check(character.XPPercent==2 && rows.len()==mirrored.len(),"aggregate XP includes the new effect and only the three mirrors get rows");
    foreach(index,id in mirrored)check(rows[index]==id,"original Character mirror remains in place: "+id);

    for(local i=4;i<=19;i++)win(i);
    check(!(recognition in data.Honours),"recognition still needs the twentieth campaign victory");
    data.Day=30;win(20);
    check(data.Honours[recognition].Day==30 && D.Passives.description(recognition)==null
        && D.Passives.read(data).XPPercent==10,"recognition is inert and the new benefit respects the existing cap");
    C.validate(data);
    check(true,"example awards fit the existing saved schema");
    D.Honours=shippedHonours;D.Definitions=shipped;D.Started=started;
};
