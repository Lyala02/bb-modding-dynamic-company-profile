// Deliberate invalid-owned-data fixture. Never shipped or enabled in a mod ZIP.
::AgentBridge.register("audit.invalid_save",function(args){
    local D=::DynamicCompanyProfile,C=::DynamicCharacterDossier,w=::World.State;
    local recovery=C.SaveRecovery.snapshot(),bro=::World.getPlayerRoster().getAll()[0],kind=args.Kind,old=null,archive=null,caught=false,error=null,priorLoading=C.Loading,reconstructed=false;
    if(kind=="company"){old=D.Data.Counters.battles;D.Data.Counters.battles=-1;}
    else if(kind=="company_unready"){old=D.Ready;D.Ready=false;}
    else if(kind=="company_loading"){old=D.Loading;D.Loading=true;}
    else if(kind=="personal"){old=bro.m.DCDData.Schema;bro.m.DCDData.Schema=-1;}
    else if(kind=="personal_loading"){old=bro.m.DCDData;C.Loading=true;bro.m.DCDData=null;}
    else if(kind=="msu_saving")::MSU.Serialization.IsSaving=true;
    else if(kind=="msu_loading")::MSU.Serialization.IsLoading=true;
    else if(kind=="memorial" || kind=="former") {
        archive=kind=="memorial" ? C.Memorials.current() : C.FormerBrothers.current();
        old=archive.Links;archive.Links=[{UID=2147483647,Row={}}];
    }
    else throw "Unknown invalid-save fixture";
    local entry={Saving=::MSU.Serialization.IsSaving,Loading=::MSU.Serialization.IsLoading};
    try{w.saveCampaign(args.Name);}catch(e){caught=true;error=e.tostring();}
    if(kind=="company")D.Data.Counters.battles=old;
    else if(kind=="company_unready")D.Ready=old;
    else if(kind=="company_loading")D.Loading=old;
    else if(kind=="personal")bro.m.DCDData.Schema=old;
    else if(kind=="personal_loading"){reconstructed=bro.m.DCDData!=null;bro.m.DCDData=old;C.Loading=priorLoading;}
    else if(kind=="memorial" || kind=="former")archive.Links=old;
    local markers={Saving=::MSU.Serialization.IsSaving,Loading=::MSU.Serialization.IsLoading};
    // Restore only fixture-owned invalid fields and known failed-I/O markers.
    // The host retains before/after file hashes; a bad file is never loaded.
    if(!caught)C.SaveRecovery.recover(recovery);
    ::MSU.Serialization.IsSaving=recovery.Saving;::MSU.Serialization.IsLoading=recovery.Loading;
    return {Kind=kind,CaughtBeforeNativeReturn=caught,Error=error,MarkersAtEntry=entry,MarkersAfterCall=markers,CompanyAvailable=::CompanyProfile.getSummary()!=null,ReconstructedDuringLoading=reconstructed};
});
