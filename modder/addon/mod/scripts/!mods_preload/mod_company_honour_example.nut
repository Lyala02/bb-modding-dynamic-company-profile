// Optional addon preload example. Place under scripts/!mods_preload/ in its own ZIP.
local mod=::Hooks.register("mod_company_honour_example","0.1.0","Company honour example");
mod.require("mod_dynamic_company_profile >= 0.13.1");
mod.queue(">mod_dynamic_company_profile",function() {
    local company=::CompanyProfile;
    if(company.APIVersion!=1 || !company.hasCapability("company_honour_effects_v1"))return;
    local provider=company.registerProvider("road_example");
    provider.defineHonourWithEffect("road_service",{
        Name="An Old Road Kept",Description="Completed the company's first settled road duty.",
        Goal=1,Tier="Notable",Icon="ui/icons/ambition.png"
    },{XP=2,Barter=0});

    // Wire this call to the addon's confirmed outcome, after its own effects settle.
    ::CompanyHonourExample_OnRoadServiceCompleted <- function() {
        local context=provider.getContext();
        return context!=null && provider.setProgress(context,"road_service",1);
    };
});
