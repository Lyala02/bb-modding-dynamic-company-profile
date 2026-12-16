// Included after MSU in VeryLate, outside its saveCampaign marker wrapper.
// Rejecting inside MSU would bypass its IsSaving=false tail without DCD.
::DynamicCompanyProfile.MH.hook("scripts/states/world_state",function(q) {
    q.saveCampaign = @(__original) function(file,label=null) {
        local D=::DynamicCompanyProfile;
        if(!D.Ready || D.Loading || D.Data==null)
            throw "DCP company history is unavailable or loading; refusing save";
        if(D.Runtime.RosterDepth>0)throw "DCP roster removal is in progress; refusing save";
        if(::MSU.Serialization.IsSaving || ::MSU.Serialization.IsLoading)
            throw "DCP cannot save during campaign serialization";
        // Native I/O can swallow later onSerialize exceptions after replacing
        // the file. Validate owned state before native I/O or MSU markers.
        D.Runtime.refresh();D.CaptainRuntime.refreshForSave();D.Core.validate(D.Data);
        D.Persistence.checkPacked(D.CompactCodec.pack(D.Data));
        return __original(file,label);
    };
});
