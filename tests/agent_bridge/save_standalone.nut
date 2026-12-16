// Standalone save boundary: no DCD recovery wrapper is available.
::AgentBridge.register("audit.standalone_invalid_save",function(args){
    local D=::DynamicCompanyProfile,kind=args.Kind,old=null,caught=false,error=null;
    local prior={Saving=::MSU.Serialization.IsSaving,Loading=::MSU.Serialization.IsLoading};
    if(kind=="counter"){old=D.Data.Counters.battles;D.Data.Counters.battles=-1;}
    else if(kind=="unready"){old=D.Ready;D.Ready=false;}
    else if(kind=="loading"){old=D.Loading;D.Loading=true;}
    else if(kind=="msu_saving")::MSU.Serialization.IsSaving=true;
    else if(kind=="msu_loading")::MSU.Serialization.IsLoading=true;
    else throw "Unknown standalone save fixture";
    local entry={Saving=::MSU.Serialization.IsSaving,Loading=::MSU.Serialization.IsLoading};
    try{::World.State.saveCampaign(args.Name);}catch(e){caught=true;error=e.tostring();}
    if(kind=="counter")D.Data.Counters.battles=old;
    else if(kind=="unready")D.Ready=old;else if(kind=="loading")D.Loading=old;
    local after={Saving=::MSU.Serialization.IsSaving,Loading=::MSU.Serialization.IsLoading};
    // Restore only this deliberate fixture's known serialization markers so a
    // failing candidate cannot contaminate the next independent case.
    ::MSU.Serialization.IsSaving=prior.Saving;::MSU.Serialization.IsLoading=prior.Loading;
    return {Kind=kind,Caught=caught,Error=error,Prior=prior,Entry=entry,After=after,Available=::CompanyProfile.getSummary()!=null};
});
