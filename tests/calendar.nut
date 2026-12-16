// Reproduce the native ordering: company scans can observe the new day before
// the asset update. Daily roster/honour refresh must have its own observation.
return function(check,wrap) {
    local D=::DynamicCompanyProfile,C=D.Core,oldData=D.Data,oldWorld=::World,oldDay=::TestDay;
    local oldReady=D.Ready,oldLoading=D.Loading,oldMemberOwners=D.Runtime.MemberOwners;
    local oldRefreshed="RefreshedDay" in D.Runtime ? D.Runtime.RefreshedDay : null;
    local playerFlags=flags(),player={getID=function(){return 1;},getFlags=function(){return playerFlags;}};
    local assets={getBusinessReputation=function(){return 1000;},getName=function(){return "Calendar company";},getBanner=function(){return "banner_01";}};
    ::World={Flags=flags(),Assets=assets,State={getPlayer=function(){return player;}},
        getTime=function(){return {Days=::TestDay};},getPlayerRoster=function(){return {getAll=function(){return [];}};},
        EntityManager={getMercenaries=function(){return [];}},FactionManager={isCivilWar=function(){return false;}}};
    D.Data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false});D.Ready=true;D.Loading=false;D.Runtime.MemberOwners={};
    D.Runtime.RefreshedDay<-29;D.Data.Day=29;::TestDay=30;D.CompanyRuntime.reset();
    D.CompanyRuntime.scan(false,false);
    check(D.Data.Day==30 && !("dcp_thirty_days" in D.Data.Honours),"company observation can advance shared day before the daily asset callback");
    local update=wrap("scripts/states/world/asset_manager","update",function(state){return "daily";},assets);
    check(update(null)=="daily" && "dcp_thirty_days" in D.Data.Honours && D.Data.Honours.dcp_thirty_days.Day==30,
        "daily callback awards month honour on observed day30 even after an earlier company scan");
    update(null);::TestDay=31;D.CompanyRuntime.scan(false,false);update(null);
    check(D.Runtime.RefreshedDay==31 && D.Data.Honours.dcp_thirty_days.Day==30,"independent daily refresh advances without changing first earned date");
    D.Runtime.reset();check(D.Runtime.RefreshedDay==null,"campaign reset clears the independent daily observation");
    D.Data=oldData;D.Ready=oldReady;D.Loading=oldLoading;D.Runtime.MemberOwners=oldMemberOwners;D.Runtime.RefreshedDay=oldRefreshed;
    ::World=oldWorld;::TestDay=oldDay;D.CompanyRuntime.reset();
};
