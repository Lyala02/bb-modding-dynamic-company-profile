local D=::DynamicCompanyProfile;
D.MH.hook("scripts/states/world_state",function(q) {
    q.onInitUI = @(__original) function() {local result=__original();this.m.DCPScreen<-this.new("scripts/ui/screens/world/company_profile_screen");return result;};
    q.onDestroyUI = @(__original) function() {
        if("DCPScreen" in this.m && this.m.DCPScreen!=null){this.m.DCPScreen.destroy();this.m.DCPScreen=null;}
        return __original();
    };
    q.DCP_openCompany <- function() {
        local D=::DynamicCompanyProfile;
        if(!D.Runtime.writable() || this.m.CampaignToLoadFileName!=null || this.isInLoadingScreen()
            || this.m.MenuStack.hasBacksteps() || this.m.EventScreen.isVisible() || this.m.EventScreen.isAnimating())return;
        local prior=this.m.IsGameAutoPaused,screen=this.m.DCPScreen;
        local parent={Root=D,Runtime=D.Runtime,Handle=screen.m.JSHandle,HUDHandle=this.m.WorldScreen.m.JSHandle,World=this,Screen=screen,Stack=this.m.MenuStack,WorldScreen=this.m.WorldScreen,Epoch=D.Epoch,Data=D.Data,Flags=::World.Flags,Token=0,Entry=null,Active=true};
        screen.m.Parent=parent;
        // Retain native MenuStack identity. A child company popup borrows its
        // own exact stack entry; Escape never needs a second JS pop request.
        this.setAutoPause(true);this.Tooltip.hide();this.m.WorldScreen.hide(true);
        local back=function() {
            if(!screen.DCP_owner(parent) || parent.Entry==null || parent.Stack.m.Stack.find(parent.Entry)!=null)return;
            screen.hide();parent.Active=false;
            if(!screen.DCP_sameWorld(parent))return;
            parent.WorldScreen.m.JSHandle.asyncCall("DCP_restoreAfterCompany",null);
            if(screen.DCP_sameWorld(parent))parent.World.setAutoPause(prior);
        };
        local valid=function() {return screen.DCP_owner(parent) && screen.DCP_top(parent.Stack,parent.Entry) && screen.m.Detail==null;};
        if(!this.m.MenuStack.push(back,valid)) {
            screen.m.Parent=null;parent.Active=false;
            this.m.WorldScreen.m.JSHandle.asyncCall("DCP_restoreAfterCompany",null);this.setAutoPause(prior);return;
        }
        parent.Entry=parent.Stack.m.Stack[parent.Stack.m.Stack.len()-1];
        screen.show();
    };
});
D.MH.hook("scripts/ui/screens/world/modules/topbar/world_screen_topbar_options_module",function(q) {
    q.DCP_onCompanyPressed <- function() {::World.State.DCP_openCompany();};
});
