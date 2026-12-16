return function(check,rejects,wrap,roster,stats) {
    local D=::DynamicCompanyProfile,C=D.Core,oldData=D.Data,oldOwners=D.Runtime.MemberOwners;
    local oldRoster=roster.All,oldFallen=stats.m.Fallen,oldDepth=D.Runtime.RosterDepth,oldRefreshed=D.Runtime.RefreshedDay;
    local hadEntity="getEntityByID" in ::Tactical,oldEntity=hadEntity ? ::Tactical.getEntityByID:null;
    D.Data=C.fresh(::TestDay,{Schema=1,Rivals=false,RankPay=false});D.Runtime.MemberOwners={};
    local bro=brother("Returning brother");roster.All=[bro];D.Runtime.refresh(true);
    local first=bro.getFlags().get("DCP.UID");roster.All=[];D.Runtime.refresh();
    check(!bro.getFlags().has("DCP.UID") && D.Data.Counters.departed==1,"closed membership clears its exact actor flag");
    roster.All=[bro];D.Runtime.refresh();local second=bro.getFlags().get("DCP.UID");C.validate(D.Data);
    check(second>first && D.Data.Counters.founders==1 && D.Data.Counters.hires==1,"return after an observed departure opens a new service record without blocking saves");
    // Reproduce a pre-existing orphan flag without relying on the new cleanup.
    roster.All=[];C.depart(D.Data,second);D.Runtime.refresh();roster.All=[bro];D.Runtime.refresh();
    local current=bro.getFlags().get("DCP.UID");C.validate(D.Data);
    check(current>second && D.Data.Counters.departed==2 && D.Data.Counters.hires==2,"allocated orphan flag is safely re-admitted rather than throwing");
    local cloneActor=brother("Different actor");cloneActor.getFlags().set("DCP.UID",current);roster.All.push(cloneActor);
    rejects(function(){D.Runtime.refresh();},"a different actor cannot steal a current membership identity");roster.All.remove(1);
    bro.getFlags().set("DCP.UID",D.Data.NextUID+1);
    rejects(function(){D.Runtime.refresh();},"unallocated actor UID remains invalid");bro.getFlags().set("DCP.UID",current);
    bro.Alive=false;D.Runtime.refresh();
    check(current.tostring() in D.Data.Members && D.Data.Counters.departed==2,"unconscious or dying roster entry is not prematurely called an unknown departure");bro.Alive=true;
    ::Tactical.getEntityByID<-function(id){return bro;};
    local dismiss=wrap("scripts/ui/screens/character/character_screen","onDismissCharacter",function(data){
        roster.remove(bro);D.Runtime.refresh();
        check(current.tostring() in D.Data.Members && D.Data.Counters.departed==2,"reentrant dismissal callback cannot steal the terminal reason");
        return "dismissed";
    },{});
    check(dismiss([1,false])=="dismissed" && D.Data.Counters.dismissed==1 && D.Data.Counters.departed==2 && !bro.getFlags().has("DCP.UID"),"confirmed dismissal records its actual reason once");C.validate(D.Data);
    D.Data=C.fresh(::TestDay,{Schema=1,Rivals=false,RankPay=false});D.Runtime.MemberOwners={};
    bro=brother("Dying brother");roster.All=[bro];stats.m.Fallen=[];D.Runtime.refresh(true);
    local obituary=wrap("scripts/entity/tactical/player","getObituaryInfo",function(skill,killer,fatality){return {Name=this.getName()};},bro);
    local insert=wrap("scripts/statistics/statistics_manager","addFallen",::NativeFunctions["scripts/statistics/statistics_manager"].addFallen,stats);
    local death=wrap("scripts/entity/tactical/player","kill",function(killer,skill,fatality,silent){
        D.Runtime.refresh();insert(obituary(skill,killer,fatality));
        // Match native actor.kill: obituary and other-actor callbacks precede
        // IsAlive=false and final roster removal. This exposed the live bug.
        D.Runtime.refresh();
        check(this.Alive && !this.getFlags().has("DCP.UID") && D.Data.Members.len()==0,"dying actor cannot be re-admitted before native kill finishes");
        this.Alive=false;roster.remove(this);D.Runtime.refresh();return "fell";
    },bro);
    check(death(null,null,0,true)=="fell" && D.Data.Counters.fallen==1 && D.Data.Counters.departed==0 && D.Data.Counters.hires==0 && D.Data.Members.len()==0,"reentrant native death keeps the fallen reason and consistent totals");C.validate(D.Data);
    local broken=wrap("scripts/entity/tactical/player","kill",function(killer,skill,fatality,silent){throw "fixture death failure";},bro);
    rejects(function(){broken(null,null,0,true);},"native death exception is preserved");
    check(D.Runtime.RosterDepth==0,"native exception cannot leave membership reconciliation suspended");
    D.Data=C.fresh(::TestDay,{Schema=1,Rivals=false,RankPay=false});D.Runtime.MemberOwners={};
    bro=brother("Unconscious brother");roster.All=[bro];D.Runtime.refresh(true);local retained=bro.getFlags().get("DCP.UID");
    local unconscious=wrap("scripts/entity/tactical/player","kill",function(killer,skill,fatality,silent){this.Alive=false;D.Runtime.refresh();return "unconscious";},bro);
    check(unconscious(null,null,0,true)=="unconscious" && retained.tostring() in D.Data.Members && bro.getFlags().get("DCP.UID")==retained && D.Data.Counters.fallen==0 && D.Data.Counters.departed==0,"native unconscious kill tail retains membership for survivor collection");
    bro.Alive=true;D.Runtime.refresh();C.validate(D.Data);
    check(D.Data.Counters.hires==0 && D.Data.Counters.founders==1 && bro.getFlags().get("DCP.UID")==retained,"rescued unconscious brother resumes the same service record");
    D.Data=oldData;D.Runtime.MemberOwners=oldOwners;D.Runtime.RosterDepth=oldDepth;D.Runtime.RefreshedDay=oldRefreshed;
    roster.All=oldRoster;stats.m.Fallen=oldFallen;
    if(hadEntity)::Tactical.getEntityByID=oldEntity;else delete ::Tactical.getEntityByID;
};
