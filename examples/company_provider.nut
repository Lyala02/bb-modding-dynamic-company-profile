// Example addon: installed separately, not included in the DCP runtime ZIP.
local mod=::Hooks.register("mod_company_example","0.3.0","Company Profile example");
mod.require("mod_dynamic_company_profile >= 0.3.0");
mod.queue(">mod_dynamic_company_profile",function() {
    local company=::CompanyProfile.registerProvider("company_example");
    // Detached descriptive state; ProspectivePercent is always zero in 0.3.
    ::CompanyExample_ReadRank <- function() {
        return ::CompanyProfile.hasCapability("company_rank_benefits_v1") ? ::CompanyProfile.getBenefits() : null;
    };
    company.defineHonour("first_witness",{
        Name="Witness to the Old Road",Description="Resolve the example provider's old-road story.",
        Goal=1,Tier="Notable",Icon="ui/icons/ambition.png"
    });
    // Call only after this addon successfully creates its real native company party.
    // Keep the same charter key on reload; do not respawn this charter after destruction.
    ::CompanyExample_RegisterFreeblades <- function(party) {
        local context=company.getContext();if(context==null)return null;
        return company.registerCompany(context,party,"freeblades",500);
    };
    // The story owner calls this only after a successful, settled native outcome.
    ::CompanyExample_RecordResolved <- function() {
        local context=company.getContext();if(context==null)return false;
        local accepted=company.recordStory(context,{
            Instance="old_road_resolved",Title="The Old Road",Text="The company returned from the old road.",Participants=[]
        });
        if(accepted)company.setProgress(context,"first_witness",1);
        return accepted;
    };
});
