// Edit these rows to propose a company honour. Current metric names are company
// counters, service days, confirmed rank progress and confirmed rival defeats.
local builtins = [
    {ID="first_victory", Name="First Blood", Description="Win a campaign battle.",
        Metric="victories", Goal=1, Tier="Common", Effect=null},
    {ID="ten_victories", Name="A Proven Company", Description="Win ten campaign battles.",
        Metric="victories", Goal=10, Tier="Notable",
        Effect={XP=5, Barter=0, Text="+5% company experience.", CharacterText="+5% experience"}},
    {ID="five_streak", Name="Unbroken", Description="Win five campaign battles in succession.",
        Metric="best_streak", Goal=5, Tier="Notable", Effect=null},
    {ID="ten_contracts", Name="A Word Kept", Description="Complete ten contracts.",
        Metric="completed", Goal=10, Tier="Notable",
        Effect={XP=0, Barter=1, Text="+1 percentage point to settlement barter (buying and selling).",
            CharacterText="+1 percentage point settlement barter"}},
    {ID="thirty_days", Name="A Month Under Arms", Description="Remain in service for thirty days.",
        Metric="days", Goal=30, Tier="Common",
        Effect={XP=5, Barter=0, Text="+5% company experience.", CharacterText="+5% experience"}},
    {ID="twelve_members", Name="A Full Company", Description="Reach twelve permanent company members.",
        Metric="peak_roster", Goal=12, Tier="Common", Effect=null},
    {ID="top_three", Name="A Name Worth Hiring",
        Description="Hold a reported top-three place with four assessed competitors and 2,500 renown for seven observed days.",
        Metric="top_three", Goal=7, Tier="Renowned", Effect=null},
    {ID="unique_lead", Name="First Among Free Companies",
        Description="Hold the unique reported lead with four assessed competitors and 6,000 renown for seven observed days.",
        Metric="unique_lead", Goal=7, Tier="Legendary", Effect=null},
    {ID="rival_defeated", Name="A Rival Laid Low", Description="Destroy one of the four chartered rivals in a victorious company battle.",
        Metric="rival_defeated", Goal=1, Tier="Renowned", Effect=null}
];

local D=::DynamicCompanyProfile, C=D.Core;
D.Honours <- {
    Limit=19,
    Caps={XP=10, Barter=1},
    Effects={},

    validateArt=function(tier,icon) {
        if(["Common","Notable","Renowned","Legendary","Mythical"].find(tier)==null)throw "DCP invalid honour tier";
        if(typeof icon!="string" || icon.len()>160 || icon.len()<8 || icon.slice(0,3)!="ui/" || icon.slice(-4)!=".png")throw "DCP invalid icon";
        foreach(c in icon)if(!((c>=97 && c<=122)||(c>=48 && c<=57)||c==95||c==47||c==46))throw "DCP invalid icon path";
        if(icon.find("..")!=null || icon.find("//")!=null)throw "DCP unsafe icon path";
    },
    validateEffect=function(xp,barter) {
        C.integer(xp,0,this.Caps.XP);
        C.integer(barter,0,this.Caps.Barter);
        if(xp==0 && barter==0)throw "DCP honour effect must use an existing channel";
    },
    effect=function(key) {
        if(!(key in this.Effects) || !(key in D.Definitions))return null;
        local effect=this.Effects[key];
        return D.Definitions[key].Owner==effect.Owner ? effect : null;
    },
    keyFor=function(owner,id) {
        foreach(key,effect in this.Effects)
            if(effect.Owner==owner && effect.LocalID==id && key in D.Definitions)return key;
        return owner+"_"+id;
    },
    define=function(owner,id,def,effect=null) {
        if(D.Started)throw "DCP honour registration is startup only";
        C.fields(def,["Name","Description","Goal","Tier","Icon"]);
        C.id(id);C.text(def.Name,96);C.text(def.Description,240);C.integer(def.Goal,1);
        this.validateArt(def.Tier,def.Icon);
        local legacy=owner+"_"+id;
        local key=legacy;
        if(this.keyFor(owner,id)!=legacy)throw "DCP duplicate honour";
        if(effect!=null) {
            if(legacy in D.Definitions && D.Definitions[legacy].Owner==owner)throw "DCP duplicate honour";
            C.fields(effect,["XP","Barter"]);
            this.validateEffect(effect.XP,effect.Barter);
            // Legacy keys always contain an underscore. The fixed-width header
            // binds the award/progress to the original owner, goal and effects.
            key=format("dcpfx%02x%08x%02x%02x",owner.len(),def.Goal,effect.XP,effect.Barter);
            foreach(c in owner+id)key+=format("%02x",c);
        }
        C.id(key);
        if(key in D.Definitions || D.Definitions.len()>=this.Limit)throw "DCP duplicate/capacity honour";
        D.Definitions[key]<-{ID=key,Owner=owner,Name=def.Name,Description=def.Description,Goal=def.Goal,Tier=def.Tier,Icon=def.Icon,Metric=""};
        if(effect!=null) {
            local text=effect.XP>0 ? "+"+effect.XP+"% company experience" : "";
            if(effect.Barter>0)text+=(effect.XP>0 ? " and " : "")+"+1 percentage point to settlement barter";
            this.Effects[key]<-{Owner=owner,LocalID=id,XP=effect.XP,Barter=effect.Barter,Text=text+" (shared honour caps apply)."};
        }
        return key;
    }
};

foreach(row in builtins) {
    if(C.Counters.find(row.Metric)==null && ["days","top_three","unique_lead","rival_defeated"].find(row.Metric)==null)
        throw "DCP unknown built-in honour metric: "+row.Metric;
    local icon="Icon" in row ? row.Icon : "ui/mods/dynamic_company_profile/honours/"+row.ID+".png";
    local key=D.Honours.define("dcp",row.ID,{Name=row.Name,Description=row.Description,Goal=row.Goal,Tier=row.Tier,Icon=icon});
    D.Definitions[key].Metric=row.Metric;
    if(row.Effect!=null) {
        D.Honours.validateEffect(row.Effect.XP,row.Effect.Barter);
        local effect=C.copy(row.Effect);effect.Owner<-"dcp";effect.LocalID<-row.ID;
        D.Honours.Effects[key]<-effect;
    }
}
