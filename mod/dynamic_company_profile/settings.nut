local D=::DynamicCompanyProfile;
D.Settings <- {
    RivalSetting=null,
    snapshot=function() {return {Schema=1,Rivals=this.RivalSetting==null ? true : this.RivalSetting.getValue(),RankPay=false};}
};
if("ModSettings" in D.Mod) {
    local page=D.Mod.ModSettings.addPage("Campaign","Campaign");
    D.Settings.RivalSetting=page.addBooleanSetting("AdditionalRivals",true,"Established charter companies",
        "Include the four established charter companies among the region's resident companies. They become eligible for ordinary mercenary slots from days 14, 21, 35 and 50. Resident companies share the normal world population; this option adds no extra parties. Their identities and losses persist. This choice is saved in each new campaign.");
    D.Settings.RivalSetting.Data.NewCampaign<-true;D.Settings.RivalSetting.Data.NewCampaignOnly<-true;
    page.addTitle("PayStatus","Rank honours are descriptive. Your contract pay is unchanged.");
}
