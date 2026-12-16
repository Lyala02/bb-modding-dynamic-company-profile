this.company_profile_screen <- {
    m={JSHandle=null,Visible=false,OpenToken=0,Epoch=0,Parent=null,Detail=null,DetailSerial=0,LastRequest=0,CompanyQuery=null},
    function create() {this.m.JSHandle=this.UI.connect("CompanyProfileScreen",this);},
    function destroy() {this.DCP_dropDetail();this.m.Detail=null;this.m.Visible=false;this.m.OpenToken++;this.m.Parent=null;this.m.CompanyQuery=null;this.m.JSHandle=this.UI.disconnect(this.m.JSHandle);},
    function show() {
        local D=::DynamicCompanyProfile,parent=this.m.Parent;
        if(this.m.Visible || !this.DCP_sameWorld(parent))return false;
        D.Runtime.refresh();if(this.m.Parent!=parent || !this.DCP_sameWorld(parent))return false;
        this.m.Visible=true;this.m.Epoch=D.Epoch;this.m.OpenToken++;this.m.Detail=null;this.m.DetailSerial=0;this.m.LastRequest=0;this.m.CompanyQuery=null;
        if(this.m.Parent!=null)this.m.Parent.Token=this.m.OpenToken;
        local summary=::CompanyProfile.getSummary();if(!this.DCP_owner(parent))return false;
        this.m.JSHandle.asyncCall("show",{Summary=summary,OpenToken=this.m.OpenToken});return true;
    },
    function hide() {this.DCP_dropDetail();this.m.Detail=null;this.m.Visible=false;this.m.OpenToken++;this.m.Parent=null;this.m.CompanyQuery=null;if(this.m.JSHandle!=null)this.m.JSHandle.asyncCall("hide",null);},
    function onQuery(data) {
        local D=::DynamicCompanyProfile;
        if(!this.DCP_owner(this.m.Parent) || typeof data!="table")return null;
        foreach(k in ["Epoch","OpenToken","Page","Kind","Request"])if(!(k in data))return null;
        if(data.Epoch!=this.m.Epoch || data.Epoch!=D.Epoch || data.OpenToken!=this.m.OpenToken)return null;
        if(!this.DCP_integer(data.Page,0,100000) || !this.DCP_integer(data.Request,1,2147483647))return null;
        if(["all","battles","contracts","people","stories"].find(data.Kind)==null)return null;
        if(data.Request<=this.m.LastRequest)return null;this.m.LastRequest=data.Request.tointeger();
        if(!this.DCP_dropDetail() || this.m.LastRequest!=data.Request)return null;this.m.CompanyQuery=null;
        local parent=this.m.Parent,page=::CompanyProfile.getChronicle(data.Page.tointeger(),data.Kind);
        if(!this.DCP_owner(parent) || this.m.LastRequest!=data.Request)return null;
        return {Epoch=D.Epoch,OpenToken=this.m.OpenToken,Request=data.Request.tointeger(),Kind=data.Kind,Chronicle=page};
    },
    function DCP_integer(value,min,max) {return (typeof value=="integer" || typeof value=="float") && value==value && value>=min && value<=max && value.tointeger()==value;},
    function onCompanies(data) {
        local D=::DynamicCompanyProfile;
        if(!this.DCP_owner(this.m.Parent) || typeof data!="table")return null;
        foreach(k in ["Epoch","OpenToken","Page","Filter","Request"])if(!(k in data))return null;
        if(data.Epoch!=this.m.Epoch || data.Epoch!=D.Epoch || data.OpenToken!=this.m.OpenToken)return null;
        if(!this.DCP_integer(data.Page,0,100000) || !this.DCP_integer(data.Request,1,2147483647) || ["active","destroyed","unknown","disbanded"].find(data.Filter)==null)return null;
        if(data.Request<=this.m.LastRequest)return null;this.m.LastRequest=data.Request.tointeger();
        if(!this.DCP_dropDetail() || this.m.LastRequest!=data.Request)return null;this.m.CompanyQuery=null;
        local parent=this.m.Parent,companies=::CompanyProfile.getCompanies(data.Page.tointeger(),data.Filter);
        local profiles=D.Rivals.profiles(D.Data,companies.Rows);
        foreach(profile in D.Ventures.profiles(D.Data,companies.Rows))profiles.push(profile);
        foreach(profile in D.Living.profiles(D.Data,companies.Rows))profiles.push(profile);
        if(!this.DCP_owner(parent) || this.m.LastRequest!=data.Request)return null;
        local uids=[];foreach(row in companies.Rows)uids.push(row.UID);
        this.m.CompanyQuery={Request=data.Request.tointeger(),Report=companies.ReportID,UIDs=uids};
        return {Epoch=D.Epoch,OpenToken=this.m.OpenToken,Request=data.Request.tointeger(),Companies=companies,Charters=profiles};
    },
    function DCP_sameWorld(parent) {
        local D=::DynamicCompanyProfile;
        return parent!=null && parent.Root==D && parent.Runtime==D.Runtime && this.m.JSHandle==parent.Handle && parent.WorldScreen.m.JSHandle==parent.HUDHandle && D.Runtime.current(parent.Epoch,parent.Flags) && D.Data==parent.Data
            && D.Runtime.unwrap(::World.State)==parent.World && parent.World.m.DCPScreen==this
            && parent.World.m.MenuStack==parent.Stack && parent.World.m.WorldScreen==parent.WorldScreen;
    },
    function DCP_owner(parent) {
        return this.DCP_sameWorld(parent) && this.m.Parent==parent && parent.Active && this.m.Visible
            && this.m.JSHandle!=null && this.m.OpenToken==parent.Token && this.m.Epoch==parent.Epoch;
    },
    function DCP_top(stack,entry) {return stack.m.Stack!=null && stack.m.Stack.len()>0 && stack.m.Stack[stack.m.Stack.len()-1]==entry;},
    function DCP_detailOwner(detail) {return detail!=null && this.m.Detail==detail && this.DCP_owner(detail.Parent) && detail.Handle==this.m.JSHandle;},
    function DCP_dropDetail() {
        local detail=this.m.Detail;
        if(detail==null)return true;
        if(!this.DCP_detailOwner(detail) || !this.DCP_top(detail.Parent.Stack,detail.Entry))return false;
        return detail.Parent.Stack.pop();
    },
    function onCompanyDetailOpen(data) {
        if(typeof data!="table" || !this.DCP_owner(this.m.Parent))return null;
        foreach(key in ["Epoch","OpenToken","Request","ReportID","UID","Serial"])if(!(key in data))return null;
        if(data.Epoch!=this.m.Epoch || data.OpenToken!=this.m.OpenToken || !this.DCP_integer(data.Serial,1,2147483647)
            || !this.DCP_integer(data.Request,1,2147483647) || !this.DCP_integer(data.ReportID,0,2147483647) || !this.DCP_integer(data.UID,1,2147483647)
            || data.Serial<=this.m.DetailSerial)return null;
        local parent=this.m.Parent,query=this.m.CompanyQuery;
        if(query==null || data.Request!=query.Request || data.ReportID!=query.Report || query.UIDs.find(data.UID)==null
            || this.m.Detail!=null || !this.DCP_top(parent.Stack,parent.Entry))return null;
        this.m.DetailSerial=data.Serial.tointeger();
        local screen=this,detail={Parent=parent,Handle=this.m.JSHandle,Request=data.Request.tointeger(),Report=data.ReportID.tointeger(),UID=data.UID.tointeger(),Serial=data.Serial.tointeger(),Entry=null};
        this.m.Detail=detail;
        local back=function() {
            if(!screen.DCP_detailOwner(detail) || detail.Entry==null || parent.Stack.m.Stack.find(detail.Entry)!=null)return;
            screen.m.Detail=null;
            screen.m.JSHandle.asyncCall("onCompanyDetailClosed",{Epoch=parent.Epoch,OpenToken=parent.Token,Request=detail.Request,ReportID=detail.Report,UID=detail.UID,Serial=detail.Serial});
        };
        local valid=function() {return screen.DCP_detailOwner(detail) && screen.DCP_top(parent.Stack,detail.Entry);};
        if(!parent.Stack.push(back,valid)){this.m.Detail=null;return null;}
        detail.Entry=parent.Stack.m.Stack[parent.Stack.m.Stack.len()-1];
        return {Accepted=true,Epoch=parent.Epoch,OpenToken=parent.Token,Request=detail.Request,ReportID=detail.Report,UID=detail.UID,Serial=detail.Serial};
    },
    function onCompanyDetailClose(data) {
        if(typeof data!="table" || !this.DCP_owner(this.m.Parent))return false;
        foreach(key in ["Epoch","OpenToken","Request","ReportID","UID","Serial"])if(!(key in data))return false;
        if(data.Epoch!=this.m.Epoch || data.OpenToken!=this.m.OpenToken || !this.DCP_integer(data.Serial,1,2147483647))return false;
        local detail=this.m.Detail;
        if(data.Serial>this.m.DetailSerial)this.m.DetailSerial=data.Serial.tointeger();
        if(detail==null)return true;
        if(data.Serial!=detail.Serial || data.Request!=detail.Request || data.ReportID!=detail.Report || data.UID!=detail.UID)return false;
        return this.DCP_dropDetail();
    },
    function onClose(data) {
        if(typeof data!="table" || !this.DCP_owner(this.m.Parent) || !("OpenToken" in data) || data.OpenToken!=this.m.OpenToken
            || !("Epoch" in data) || data.Epoch!=this.m.Epoch || this.m.Detail!=null)return;
        local parent=this.m.Parent;
        if(this.DCP_top(parent.Stack,parent.Entry))parent.Stack.pop();
    }
};
