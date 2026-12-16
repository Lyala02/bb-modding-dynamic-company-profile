// Actual production-registered callback wrappers; native originals are explicit
// owner-reentrant stand-ins. These controls make no native-game claim.
return function(check,rejects,wrap) {
    local D=::DynamicCompanyProfile;
    local saved={World=::World,Data=D.Data,Epoch=D.Epoch,Ready=D.Ready,Loading=D.Loading,
        Runtime=D.Runtime,CompanyRuntime=D.CompanyRuntime,LivingRuntime=D.LivingRuntime,Benefits=D.Benefits,CaptainRuntime=D.CaptainRuntime,
        CompanyBattle=D.CompanyRuntime.Battle,CompanyFinishing=D.CompanyRuntime.Finishing};
    local modes=["normal","new-row","new-key","new-table","no-prior-row","data","epoch","flags",
        "runtime","living-runtime","company-runtime","root","new-battle","new-finishing","prior-finishing",
        "throws","throws-new-row","throws-new-table","throws-data","throws-new-battle","throws-new-finishing"];
    foreach(method in ["onCombatWon","onCombatFinished"]) {
        local list=clone modes;
        if(method=="onCombatWon")foreach(mode in ["normal","new-row","new-table","data","epoch","flags","runtime","living-runtime","root"])list.push("captain-"+mode);
        if(method=="onCombatFinished")foreach(mode in ["normal","new-row","new-table","data","new-battle","new-finishing","throws","throws-new-row","throws-new-battle"])
            list.push("settle-"+mode);
        foreach(mode in list) {
            ::DynamicCompanyProfile=D;D.Data={};D.Epoch=19;D.Ready=true;D.Loading=false;::World={Flags={}};
            D.Runtime={current=function(epoch,worldFlags){local d=::DynamicCompanyProfile;
                return d.Ready && !d.Loading && d.Epoch==epoch && ::World.Flags==worldFlags;}};
            local before={Data=D.Data},other={Data=D.Data},fresh={Fresh=true},extra={Extra=true},oldBattle={Token=10},newBattle={Token=11},marker={Marker=true};
            local prior=mode=="prior-finishing" ? {Prior=true} : null,events=[],calls=0;
            local L={Proof={}},R={Battle=oldBattle,Finishing=prior,settle=null};
            L.Proof["100"]<-before;L.Proof["200"]<-other;
            if(mode=="no-prior-row")delete L.Proof["100"];
            D.LivingRuntime=L;D.CompanyRuntime=R;
            local stageMode=mode.find("settle-")==0 ? mode.slice(7) : mode.find("captain-")==0 ? mode.slice(8) : mode;
            local action=stageMode.find("throws-")==0 ? stageMode.slice(7) : stageMode;
            local mutation=function(){
                if(action=="new-row" || action=="no-prior-row")L.Proof["100"]<-fresh;
                else if(action=="new-key")L.Proof["300"]<-extra;
                else if(action=="new-table")L.Proof={["100"]=fresh};
                else if(action=="data"){D.Data={};L.Proof={["100"]=fresh};}
                else if(action=="epoch"){D.Epoch++;L.Proof={["100"]=fresh};}
                else if(action=="flags"){::World.Flags={};L.Proof={["100"]=fresh};}
                else if(action=="runtime"){D.Runtime={current=function(e,f){return true;}};L.Proof={["100"]=fresh};}
                else if(action=="living-runtime")D.LivingRuntime={Proof={["100"]=fresh}};
                else if(action=="company-runtime"){D.CompanyRuntime={Battle=newBattle,Finishing=marker};L.Proof={["100"]=fresh};}
                else if(action=="root")::DynamicCompanyProfile={Ready=true,Loading=false,Data={},Epoch=19,Runtime=D.Runtime,
                    CompanyRuntime={Battle=newBattle,Finishing=marker},LivingRuntime={Proof={["100"]=fresh}}};
                else if(action=="new-battle")R.Battle=newBattle;
                else if(action=="new-finishing")R.Finishing=marker;
            };
            D.CaptainRuntime={settleSurviving=function(proof,party){events.push("captain");if(mode.find("captain-")==0)mutation();}};
            R.settle=function(){
                events.push("settle");check(R.Finishing==oldBattle,"native finish marker survives through settlement "+mode);
                if(mode.find("settle-")==0)mutation();
                if(stageMode=="throws" || stageMode.find("throws-")==0)throw "injected native failure";
                if(action!="new-battle")R.Battle=null;
            };
            local native=function(){
                calls++;events.push("original");
                if(method=="onCombatFinished")check(R.Finishing==oldBattle,"finish marker precedes native original "+mode);
                if(mode.find("settle-")!=0 && mode.find("captain-")!=0){mutation();if(stageMode=="throws" || stageMode.find("throws-")==0)throw "injected native failure";}
                return marker;
            };
            local owner={getID=function(){return 100;}},entry=wrap(method=="onCombatWon" ? "scripts/entity/world/party" : "scripts/states/world_state",method,native,owner);
            local shouldThrow=stageMode=="throws" || stageMode.find("throws-")==0;
            if(shouldThrow)rejects(function(){entry();},"native exception propagates "+method+" "+mode);
            else check(entry()==marker,"native return preserved "+method+" "+mode);
            check(calls==1 && events[0]=="original","native original runs exactly once "+method+" "+mode);
            local current=::DynamicCompanyProfile,proofs=current.LivingRuntime.Proof;
            local replacedOwner=["data","epoch","flags","runtime","living-runtime","company-runtime","root"].find(action)!=null;
            if(replacedOwner || action=="new-table" || action=="new-row" || action=="no-prior-row")
                check("100" in proofs && proofs["100"]==fresh,"replacement proof row/table/owner retained "+method+" "+mode);
            else if(method=="onCombatWon" && !shouldThrow)
                check(!("100" in proofs),"winner retires captured row only "+mode);
            else if(method=="onCombatWon")check(proofs["100"]==before,"failed winner retains captured proof "+mode);
            else if(action=="new-battle" || action=="new-finishing")
                check(proofs["100"]==before && proofs["200"]==other,"replacement finish context retains old proofs "+mode);
            else check(!("100" in proofs) && !("200" in proofs),"current finish retires captured rows "+mode);
            if(action=="new-key")check(proofs["300"]==extra,"new unrelated proof key survives "+method+" "+mode);
            if(method=="onCombatWon")check("200" in proofs || replacedOwner || action=="new-table","winner leaves other party proof "+mode);
            if(method=="onCombatFinished") {
                if(action=="new-battle")check(R.Battle==newBattle,"replacement battle retained "+mode);
                if(action=="new-finishing")check(R.Finishing==marker,"replacement finishing token retained "+mode);
                if(!replacedOwner && action!="new-finishing")check(R.Finishing==prior,"only captured finishing marker restored "+mode);
                if(!replacedOwner && action=="new-row" && !shouldThrow || mode=="settle-throws-new-row" || mode=="throws-new-row")
                    check(!("200" in proofs),"exact old proof removed beside replacement row "+mode);
            }
        }
    }
    // Exercise the actual production settle implementation as well as its
    // registered enclosing wrapper. A fake settle cannot expose its own tail.
    foreach(mode in ["normal","getter-data","getter-epoch","getter-flags","getter-runtime","getter-battle","getter-root",
        "update-data","update-battle","update-throws-battle","getter-throws-battle","day-epoch"]) {
        ::DynamicCompanyProfile=D;D.Ready=true;D.Loading=false;D.Epoch=23;D.Data={Day=1,Companies={Current=null}};::World={Flags={},Assets={}};
        local R=saved.CompanyRuntime,updates=0,reads=0,replacement={Replacement=true},priorData=D.Data;
        local b={Epoch=D.Epoch,Flags=::World.Flags,Data=D.Data,People=[],Changes=[],Outcome=null,Settled=false};
        D.CompanyRuntime=R;R.Battle=b;R.Finishing=null;D.LivingRuntime=saved.LivingRuntime;
        D.Runtime={current=function(e,f){return ::DynamicCompanyProfile.Epoch==e && ::World.Flags==f;},
            day=function(){if(mode=="day-epoch")D.Epoch++;return 2;}};
        local change=function(){
            if(mode=="getter-data" || mode=="update-data")D.Data={Day=3,Companies={Current=null}};
            else if(mode=="getter-epoch")D.Epoch++;
            else if(mode=="getter-flags")::World.Flags={};
            else if(mode=="getter-runtime")D.Runtime={current=function(e,f){return true;},day=function(){return 3;}};
            else if(mode=="getter-battle" || mode=="update-battle" || mode=="update-throws-battle" || mode=="getter-throws-battle")R.Battle=replacement;
            else if(mode=="getter-root")::DynamicCompanyProfile={Data={},Epoch=23,Ready=true,Loading=false,Runtime=D.Runtime,CompanyRuntime=R};
        };
        D.Benefits={update=function(data,day,score){updates++;check(data==priorData,"settle updates captured data only "+mode);
            if(mode.find("update-")==0)change();if(mode=="update-throws-battle")throw "injected settlement update failure";}};
        ::World.Assets.getBusinessReputation<-function(){reads++;if(mode.find("getter-")==0)change();
            if(mode=="getter-throws-battle")throw "injected reputation getter failure";return 100;};
        if(mode=="update-throws-battle" || mode=="getter-throws-battle")rejects(function(){R.settle();},"actual settle native exception visible "+mode);
        else {R.settle();check(true,"actual settle returns through current/replaced owner "+mode);}
        local expected=mode=="normal" || mode.find("update-")==0 ? 1 : 0;
        check(updates==expected,"actual settle refuses benefits after owner/getter replacement "+mode);
        if(mode=="normal")check(R.Battle==null && reads==1,"actual current settle clears its own battle once");
        else if(mode=="getter-battle" || mode=="update-battle" || mode=="update-throws-battle" || mode=="getter-throws-battle")
            check(R.Battle==replacement,"actual settle preserves replacement battle "+mode);
        else check(R.Battle==b,"actual stale settle never clears captured battle "+mode);
        if(mode=="day-epoch")check(priorData.Day==1 && reads==0,"native day getter owner change precedes saved-day write");
    }
    ::DynamicCompanyProfile=D;::World=saved.World;D.Data=saved.Data;D.Epoch=saved.Epoch;D.Ready=saved.Ready;D.Loading=saved.Loading;
    D.Runtime=saved.Runtime;D.CompanyRuntime=saved.CompanyRuntime;D.LivingRuntime=saved.LivingRuntime;D.Benefits=saved.Benefits;D.CaptainRuntime=saved.CaptainRuntime;
    D.CompanyRuntime.Battle=saved.CompanyBattle;D.CompanyRuntime.Finishing=saved.CompanyFinishing;
};
