local D=::DynamicCompanyProfile;
D.Runtime <- {
    ContractContext=null, Battle=null, FatalContext=null, MemberOwners={}, RefreshedDay=null, RosterDepth=0,
    rosterCall=function(call) {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags;
        this.RosterDepth++;
        try {local result=call();if(D.Epoch==epoch && ::World.Flags==flags)this.RosterDepth--;return result;}
        catch(e){if(D.Epoch==epoch && ::World.Flags==flags)this.RosterDepth--;throw e;}
    },
    depart=function(uid,reason="departed") {
        local D=::DynamicCompanyProfile,key=uid.tostring();
        if(!D.Core.depart(D.Data,uid,reason))return false;
        if(key in this.MemberOwners) {
            local flags=this.MemberOwners[key];
            if(flags.has("DCP.UID") && flags.get("DCP.UID")==uid)flags.remove("DCP.UID");
            delete this.MemberOwners[key];
        }
        return true;
    },
    clean=function(text,max=96) {
        if(typeof text!="string" || text.len()==0)return "Unknown";
        local out="";
        for(local i=0;i<text.len();i++) {
            local ch=text[i] & 0xff;
            out+=(ch<32 || ch==60 || ch==62 || ch==91 || ch==93) ? " " : text.slice(i,i+1);
        }
        try {::DynamicCompanyProfile.Core.text(out,out.len());}catch(e){return "Unknown";}
        if(out.len()>max) {
            local end=max;while(end>0 && ((out[end] & 0xc0)==0x80))end--;
            out=out.slice(0,end);
        }
        return out.len()>0 ? out : "Unknown";
    },
    unwrap=function(value) {try {return typeof value=="instance" ? value.get() : value;}catch(e){return value;}},
    day=function() {return ::Math.max(1,::World.getTime().Days.tointeger());},
    writable=function() {
        local D=::DynamicCompanyProfile;
        if(!D.Ready || D.Loading || D.Data==null)return false;
        try {if(::Tactical.isActive())return false;}catch(e){}
        return true;
    },
    current=function(epoch,flags) {local D=::DynamicCompanyProfile;return D.Ready && !D.Loading && D.Epoch==epoch && ::World.Flags==flags;},
    owner=function() {
        local D=::DynamicCompanyProfile;
        if(!D.Ready || D.Loading || D.Data==null || !("World" in getroottable()) || ::World==null || !("Flags" in ::World))return null;
        return {Module=D,Runtime=this,Data=D.Data,Epoch=D.Epoch,World=::World,Flags=::World.Flags};
    },
    owns=function(owner) {
        if(owner==null)return false;
        local D=owner.Module;
        return ::DynamicCompanyProfile==D && D.Runtime==this && owner.Runtime==this && D.Ready && !D.Loading
            && D.Data!=null && D.Data==owner.Data && D.Epoch==owner.Epoch && ::World==owner.World && ::World.Flags==owner.Flags;
    },
    active=function(bro) {
        bro=this.unwrap(bro);if(bro==null)return false;
        try {
            if(bro.isGuest() || !bro.isPlayerControlled())return false;
            foreach(b in ::World.getPlayerRoster().getAll())if(this.unwrap(b)==bro)return true;
        }catch(e){}
        return false;
    },
    uid=function(bro,founder=false) {
        local D=::DynamicCompanyProfile,owner=this.owner();if(!this.owns(owner))return null;
        local data=owner.Data,owners=this.MemberOwners,flags=bro.getFlags(),uid=flags.has("DCP.UID") ? flags.get("DCP.UID") : null;
        local originalUID=uid;
        local name=this.clean(bro.getName(),80),dossier=null,dossierRead=false,hasDossier="Dossier" in getroottable(),retiredKey=null;
        if(!this.owns(owner))return null;
        if(hasDossier)try {local career=::Dossier.get(bro);if(career!=null){dossier=career.UID;dossierRead=true;}}catch(e){}
        // Optional providers execute script, including on failure. A stale
        // continuation cannot admit the old actor into either campaign.
        if(!this.owns(owner) || this.MemberOwners!=owners)return null;
        local active=this.active(bro),sameFlags=bro.getFlags()==flags;
        if(!this.owns(owner) || this.MemberOwners!=owners || !active || !sameFlags
            || (flags.has("DCP.UID") ? flags.get("DCP.UID") : null)!=originalUID)return null;
        if(uid!=null) {
            D.Core.integer(uid,1,data.NextUID);
            if(uid.tostring() in this.MemberOwners && this.MemberOwners[uid.tostring()]!=flags)throw "DCP company identity belongs to a different actor";
            if(!(uid.tostring() in data.Members)) {
                // A prior spell of service is already closed. Re-admit the actor
                // with a fresh membership identity; never recycle historical IDs.
                retiredKey=uid.tostring();
                uid=null;founder=false;
            }
        }
        uid=D.Core.member(data,name,founder,uid,dossier);flags.set("DCP.UID",uid);
        if(retiredKey!=null && retiredKey in this.MemberOwners)delete this.MemberOwners[retiredKey];
        this.MemberOwners[uid.tostring()]<-flags;
        // DCD may still be loading when our native deserialize wrapper returns.
        // An unavailable public read must not erase the saved character link.
        if((dossierRead || !hasDossier) && uid.tostring() in data.Members)data.Members[uid.tostring()].DossierUID=dossier;
        return uid;
    },
    person=function(bro) {
        local uid=this.uid(bro);if(uid==null)return null;
        local m=::DynamicCompanyProfile.Data.Members[uid.tostring()];
        return {UID=uid,Name=m.Name,DossierUID=m.DossierUID};
    },
    battlefield=function() {
        try {
            local state=this.unwrap(::World.State);
            foreach(party in state.m.PartiesInCombat)if(party.isLocation() && !party.isAlliedWithPlayer())return this.clean(party.getName());
            local region=state.getTileRegion(state.getPlayer().getTile());
            if(region!=null && "Name" in region)return "Battle in "+this.clean(region.Name,80);
        }catch(e){}
        return "Campaign battle";
    },
    refresh=function(founders=false) {
        local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || this.RosterDepth>0)return;
        local owner=this.owner(),day;if(owner==null)return;
        try {day=this.day();}catch(e){if(!this.owns(owner))return;throw e;}
        if(!this.owns(owner))return;
        local data=owner.Data;data.Day=day;local seen={},arrivals=[];
        foreach(b in ::World.getPlayerRoster().getAll()) {
            if(!this.owns(owner))return;
            local bro=this.unwrap(b),active=this.active(bro);if(!this.owns(owner))return;if(!active)continue;
            if(!bro.isAlive()) {
                // Native death/unconscious handling owns the final reason.
                // A body still in the roster is not an unknown departure.
                local flags=bro.getFlags();
                if(flags.has("DCP.UID") && flags.get("DCP.UID").tostring() in D.Data.Members) {
                    local uid=this.uid(bro);if(uid==null || !this.owns(owner))return;if(uid.tostring() in seen)throw "DCP duplicate company identity";
                    seen[uid.tostring()]<-true;
                }
                continue;
            }
            if(!bro.getFlags().has("DCP.UID")){arrivals.push(bro);continue;}
            local uid=this.uid(bro,founders);if(uid==null || !this.owns(owner))return;if(uid.tostring() in seen)throw "DCP duplicate company identity";
            seen[uid.tostring()]<-true;
        }
        if(!this.owns(owner))return;
        local missing=[];foreach(key,m in data.Members)if(!(key in seen))missing.push(m.UID);
        foreach(uid in missing)this.depart(uid);
        // Reconcile departures before admitting new actors. A single native
        // refresh may observe both; their temporary sum is not a roster peak.
        foreach(bro in arrivals) {
            local uid=this.uid(bro,founders);if(uid==null || !this.owns(owner))return;if(uid.tostring() in seen)throw "DCP duplicate company identity";
            seen[uid.tostring()]<-true;
        }
        local retired=[];foreach(key,flags in this.MemberOwners)if(!(key in D.Data.Members))retired.push(key);
        foreach(key in retired)delete this.MemberOwners[key];
        D.Core.reconcile(D.Data);
        this.RefreshedDay=D.Data.Day;
    },
    summary=function() {
        local D=::DynamicCompanyProfile;if(!D.Ready || D.Loading || D.Data==null)return null;
        local runtime=this,data=D.Data,epoch=D.Epoch,world=::World.Flags,assets=::World.Assets,rows=[],seen={};
        local current=function(){return ::DynamicCompanyProfile==D && D.Runtime==runtime && D.Data==data && runtime.current(epoch,world) && ::World.Assets==assets;};
        foreach(id,def in D.Definitions) {
            local row=D.Core.copy(def);row.Value<-D.Core.value(data,def);row.Earned<-id in data.Honours;
            row.Day<-row.Earned ? data.Honours[id].Day : null;row.PassiveBonus<-D.Passives.description(id);rows.push(row);seen[id]<-true;
        }
        foreach(id,h in data.Honours)if(!(id in seen)) {
            local row=D.Core.copy(h);row.Value<-1;row.Goal<-1;row.Earned<-true;row.Inactive<-true;row.PassiveBonus<-null;rows.push(row);
        }
        rows.sort(function(a,b){return a.ID<b.ID ? -1 : a.ID>b.ID ? 1 : 0;});
        local name="Company",origin="Unknown origin",banner="",renown=0,reputation="Unknown";
        try {
            name=this.clean(assets.getName());if(!current())return null;
            local originOwner=assets.getOrigin();if(!current())return null;
            origin=this.clean(originOwner.getName());if(!current())return null;
            banner=assets.getBanner();if(!current())return null;
            renown=assets.getBusinessReputation();if(!current())return null;
            reputation=this.clean(assets.getMoralReputationAsText());
        }catch(e){}
        if(!current())return null;
        local members=[];foreach(k,m in data.Members)members.push(D.Core.copy(m));
        members.sort(function(a,b){return a.Joined!=b.Joined ? a.Joined-b.Joined : a.UID-b.UID;});
        local benefits=::CompanyProfile.getBenefits();if(!current())return null;
        local chronicle=::CompanyProfile.getChronicle(0);if(!current() || chronicle==null)return null;
        local passives=D.Passives.read(data);if(!current())return null;
        local character=D.Character.present(data);if(!current())return null;
        return {Version=D.Version,Epoch=epoch,Name=name,Origin=origin,Banner=banner,Renown=renown,Reputation=reputation,
            Founded=data.Founded,Day=data.Day,Days=data.Day-data.Founded+1,Counters=D.Core.copy(data.Counters),Members=members,
            Honours=rows,Passives=passives,Benefits=benefits,Character=character,LastCasualtyFree=data.LastCasualtyFree,Recent=chronicle.Rows};
    },
    reset=function() {
        local D=::DynamicCompanyProfile;D.Epoch++;D.Ready=false;D.Data=null;this.ContractContext=null;this.Battle=null;this.FatalContext=null;this.MemberOwners={};this.RefreshedDay=null;this.RosterDepth=0;D.CompanyRuntime.reset();
        if("RivalRuntime" in D)D.RivalRuntime.EmployerDepth=0;
        if("VentureRuntime" in D)D.VentureRuntime.reset();
        if("CharacterRuntime" in D)D.CharacterRuntime.reset();
        if("LivingRuntime" in D)D.LivingRuntime.reset();
    },
    contract=function(c) {
        if(c==null)return false;
        local type=c.getType();return type!="contract.arena" && type!="contract.arena_tournament";
    },
    acceptContract=function(c) {
        local D=::DynamicCompanyProfile;
        if(D.Data.Contract!=null && D.Data.Contract.NativeID==c.getID())return false;
        return D.Core.accept(D.Data,c.getID(),this.clean(c.getTitle()));
    },
    scope=function(c,call) {
        local previous=this.ContractContext,epoch=::DynamicCompanyProfile.Epoch;this.ContractContext=c;
        try {local result=call();this.ContractContext=epoch==::DynamicCompanyProfile.Epoch ? previous : null;return result;}
        catch(e){this.ContractContext=epoch==::DynamicCompanyProfile.Epoch ? previous : null;throw e;}
    }
};
local hookStartNewCampaign=@(__original) function() {
        local D=::DynamicCompanyProfile;D.Runtime.reset();D.Started=true;local epoch=D.Epoch;
        local result=__original();if(D.Epoch!=epoch)return result;
        D.Data=D.Core.fresh(D.Runtime.day(),D.Settings.snapshot(),::Math.rand(1,65520));D.Living.open(D.Data);D.Ready=true;D.Runtime.refresh(true);
        D.Core.row(D.Data,"people","The company was founded","The company began its service.");
        local c=::World.Contracts.getActiveContract();
        if(D.Runtime.contract(c))D.Runtime.acceptContract(c);
        return result;
    };

local hookCampaignFinish=@(__original) function() {::DynamicCompanyProfile.Runtime.reset();return __original();};

local hookAssetsUpdate=@(__original) function(worldState) {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags;
        if(D.Runtime.current(epoch,flags)){D.Character.onDay(D.Data);if(D.Data.Living.Opened)D.LivingRuntime.advance(D.Runtime.day());}
        local before=D.Ready && !D.Loading ? this.getBusinessReputation() : null,result=__original(worldState);
        if(D.Runtime.current(epoch,flags)) {
            // Company observations can advance Data.Day before this callback.
            if(D.Runtime.RefreshedDay!=D.Runtime.day())D.Runtime.refresh();
            // Native daily decay writes the field directly, bypassing addBusinessReputation.
            if(before!=this.getBusinessReputation())D.Benefits.update(D.Data,D.Data.Day,D.CompanyRuntime.score());
        }
        return result;
    };

local hookAddMoney=@(__original) function(amount) {
        local D=::DynamicCompanyProfile,c=D.Runtime.ContractContext,epoch=D.Epoch,flags=::World.Flags;
        local before=this.getMoney(),result=__original(amount);
        if(D.Runtime.current(epoch,flags) && c!=null && D.Runtime.contract(c) && amount>0) {
            // Attribute actual positive native money changes, never a payment getter/tooltip.
            local paid=(this.getMoney()-before).tointeger();
            if(paid>0) {
                if(D.Data.Contract!=null && D.Data.Contract.NativeID==c.getID())D.Core.receipt(D.Data,paid);
                else c.m.Flags.increment("DCP.PendingReceipts",paid);
            }
        }
        return result;
    };

local hookAddReputation=@(__original) function(amount) {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,result=__original(amount),c=D.Runtime.ContractContext;
        if(D.Runtime.current(epoch,flags) && c!=null && D.Data.Contract!=null && D.Data.Contract.NativeID==c.getID()
            && D.Data.Contract.Hint!="cancelled" && amount==::Const.World.Assets.ReputationOnContractFail)D.Data.Contract.Hint="failed";
        if(D.Runtime.current(epoch,flags)) {
            D.Data.Day=D.Runtime.day();D.Benefits.update(D.Data,D.Data.Day,D.CompanyRuntime.score());
        }
        return result;
    };

local hookContractProcessInput=@(__original) function(option) {return ::DynamicCompanyProfile.Runtime.scope(this,function(){return __original(option);}.bindenv(this));};

local hookContractSetState=@(__original) function(state) {return ::DynamicCompanyProfile.Runtime.scope(this,function(){return __original(state);}.bindenv(this));};

local hookContractSetScreen=@(__original) function(screen,restart=true) {return ::DynamicCompanyProfile.Runtime.scope(this,function(){return __original(screen,restart);}.bindenv(this));};

local hookContractUpdate=@(__original) function() {return ::DynamicCompanyProfile.Runtime.scope(this,function(){return __original();}.bindenv(this));};

local hookContractCancel=@(__original) function() {
        local D=::DynamicCompanyProfile;
        if(D.Ready && !D.Loading && D.Data.Contract!=null && D.Data.Contract.NativeID==this.getID())D.Data.Contract.Hint="cancelled";
        return __original();
    };

local hookSetActiveContract=@(__original) function(c,started=false) {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,result=__original(c,started);
        if(D.Runtime.current(epoch,flags) && this.getActiveContract()==c && D.Runtime.contract(c) && !c.m.Flags.get("DCP.Closed")) {
            if(D.Runtime.acceptContract(c)) {
                local paid=c.m.Flags.getAsInt("DCP.PendingReceipts");if(paid>0)D.Core.receipt(D.Data,paid);c.m.Flags.remove("DCP.PendingReceipts");
            }
            D.Core.reconcile(D.Data);
        }
        return result;
    };

local hookFinishActiveContract=@(__original) function(cancelled=false) {
        local D=::DynamicCompanyProfile,c=this.getActiveContract(),epoch=D.Epoch,flags=::World.Flags;
        local tracked=D.Runtime.current(epoch,flags) && D.Runtime.contract(c) && D.Data.Contract!=null && D.Data.Contract.NativeID==c.getID();
        local hint=tracked ? D.Data.Contract.Hint : "",result=D.Runtime.scope(c,function(){return __original(cancelled);}.bindenv(this));
        if(tracked && D.Runtime.current(epoch,flags) && this.getActiveContract()!=c) {
            D.Core.finish(D.Data,c.getID(),hint=="cancelled" ? "cancelled" : cancelled || hint=="failed" ? "failed" : "completed");c.m.Flags.set("DCP.Closed",true);D.Character.sync(D.Data);D.Core.reconcile(D.Data);
        }
        return result;
    };

// Native kill invokes skills/onDeath while isAlive is still true, then
// removes the brother. Keep reconciliation suspended through that tail.

local hookPlayerKill=@(__original) function(killer=null,skill=null,fatality=::Const.FatalityType.None,silent=false) {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags;
        local result=D.Runtime.rosterCall(function(){return __original(killer,skill,fatality,silent);}.bindenv(this));
        if(D.Runtime.current(epoch,flags))D.Runtime.refresh();
        return result;
    };

local hookPlayerHired=@(__original) function() {
        local result=__original(),D=::DynamicCompanyProfile;if(D.Ready && !D.Loading && D.Runtime.active(this))D.Runtime.refresh();return result;
    };

local hookPlayerDeath=@(__original) function(killer,skill,tile,fatality) {
        local D=::DynamicCompanyProfile,R=D.Runtime,previous=R.FatalContext,epoch=D.Epoch,flags=::World.Flags,data=D.Data,battle=R.Battle,context=null;
        if(R.current(epoch,flags) && battle!=null && battle.Epoch==epoch && battle.Flags==flags
            && D.CharacterRuntime.current(D.CharacterRuntime.Battle) && D.CharacterRuntime.Battle.Token==battle.Token
            && fatality!=::Const.FatalityType.Unconscious && R.active(this)) {
            local memberFlags=this.getFlags(),uid=memberFlags.has("DCP.UID") ? memberFlags.get("DCP.UID") : null,deployed=false;
            if(uid!=null)foreach(person in battle.People)if(person.UID==uid){deployed=true;break;}
            if(deployed && uid.tostring() in R.MemberOwners && R.MemberOwners[uid.tostring()]==memberFlags
                && D.Data==data && D.CharacterRuntime.current(D.CharacterRuntime.Battle))
                context={Epoch=epoch,Flags=flags,Data=data,Battle=battle,UID=uid,MemberFlags=memberFlags,Day=R.day(),Fallen=null,Received=false};
        }
        R.FatalContext=context;
        try {local result=__original(killer,skill,tile,fatality);R.FatalContext=D.Epoch==epoch && D.Data==data && ::World.Flags==flags ? previous : null;return result;}
        catch(e){R.FatalContext=D.Epoch==epoch && D.Data==data && ::World.Flags==flags ? previous : null;throw e;}
    };

local hookObituary=@(__original) function(skill,killer,fatality) {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,data=D.Data,result=__original(skill,killer,fatality);
        if(D.Runtime.current(epoch,flags) && D.Data==data && !this.isGuest() && this.getFlags().has("DCP.UID")) {
            local uid=this.getFlags().get("DCP.UID"),key=uid.tostring();
            if(key in D.Runtime.MemberOwners && D.Runtime.MemberOwners[key]==this.getFlags() && D.Runtime.current(epoch,flags) && D.Data==data) {
                result.DCPMemberUID<-uid;result.DCPCampaignEpoch<-epoch;
                local direct=D.Runtime.FatalContext;
                if(direct!=null && direct.Epoch==epoch && direct.Flags==flags && direct.Data==data && direct.UID==uid && direct.MemberFlags==this.getFlags() && !direct.Received)
                    direct.Fallen=result;
            }
        }
        return result;
    };

local hookAddFallen=@(__original) function(fallen) {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,data=D.Data,uid="DCPMemberUID" in fallen ? fallen.DCPMemberUID : null;
        local origin="DCPCampaignEpoch" in fallen ? fallen.DCPCampaignEpoch : null;
        local direct=D.Runtime.FatalContext;
        local fatal=direct!=null && !direct.Received && direct.Fallen==fallen && direct.Epoch==epoch && direct.Flags==flags
            && direct.Data==data && direct.UID==uid && direct.Battle==D.Runtime.Battle && D.CharacterRuntime.current(D.CharacterRuntime.Battle)
            && D.CharacterRuntime.Battle.Token==direct.Battle.Token;
        if(uid!=null)delete fallen.DCPMemberUID;
        if("DCPCampaignEpoch" in fallen)delete fallen.DCPCampaignEpoch;
        local before=this.getFallen().len(),result=__original(fallen);
        if(D.Runtime.current(epoch,flags) && D.Data==data && origin==epoch && uid!=null && this.getFallen().len()==before+1 && this.getFallen()[0]==fallen
            && D.Runtime.current(epoch,flags) && D.Data==data) {
            D.Runtime.depart(uid,"fallen");
            local arena=false;try {arena=::Tactical.State!=null && ::Tactical.State.m.StrategicProperties!=null && ::Tactical.State.m.StrategicProperties.IsArenaMode;}catch(e){arena=false;}
            if(fatal) {
                direct.Received=true;
                D.Data.Day=D.Runtime.day();
                D.Character.noteDeath(D.Data,uid,direct.Day,direct.Battle.Token,arena);
                if(!arena)D.CharacterRuntime.death();
            }
        }
        return result;
    };

local hookDismiss=@(__original) function(data) {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,bro=::Tactical.getEntityByID(data[0]),uid=null;
        if(D.Ready && !D.Loading && D.Runtime.active(bro))uid=D.Runtime.uid(bro);
        local result=D.Runtime.rosterCall(function(){return __original(data);}.bindenv(this));
        if(D.Runtime.current(epoch,flags)) {
            if(uid!=null && !D.Runtime.active(bro))D.Runtime.depart(uid,"dismissed");
            D.Runtime.refresh();
        }
        return result;
    };

local hookInitMap=@(__original) function() {
        local D=::DynamicCompanyProfile,epoch=D.Epoch,flags=::World.Flags,result=__original();
        if(!this.isScenarioMode() && D.Runtime.current(epoch,flags)) {
            D.Runtime.refresh();local people=[];
            foreach(b in ::Tactical.Entities.getAllInstancesAsArray())if(D.Runtime.active(b) && people.len()<24)people.push(D.Runtime.person(b));
            D.CompanyRuntime.capture();
            D.Runtime.Battle={Token=++D.Data.NextBattle,Epoch=D.Epoch,Flags=::World.Flags,People=people,Fallen=D.Data.Counters.fallen,Place=D.Runtime.battlefield()};
            D.CharacterRuntime.begin(D.Runtime.Battle.Token);
            foreach(actor in ::Tactical.Entities.getAllInstancesAsArray())if(!D.Runtime.active(actor))D.CharacterRuntime.hostile(actor);
        }
        return result;
    };

local hookGatherBrothers=@(__original) function(victory) {
        local D=::DynamicCompanyProfile,b=D.Runtime.Battle,left=[];
        if(!this.isScenarioMode() && b!=null && D.Runtime.current(b.Epoch,b.Flags) && !victory)
            foreach(bro in ::Tactical.getSurvivorRoster().getAll())if(D.Runtime.active(bro))left.push(D.Runtime.uid(bro));
        local result=D.Runtime.rosterCall(function(){return __original(victory);}.bindenv(this));
        if(!this.isScenarioMode() && b!=null && D.Runtime.current(b.Epoch,b.Flags)) {
            local arena=this.m.StrategicProperties!=null && this.m.StrategicProperties.IsArenaMode;
            if(!arena)foreach(uid in left)D.Runtime.depart(uid,"fallen");
            local outcome=::Tactical.Entities.getCombatResult()==::Const.Tactical.CombatResult.PlayerRetreated ? "withdrawal" : victory ? "victory" : "defeat";
            local accepted=D.Core.battle(D.Data,b.Token,outcome,D.Data.Counters.fallen-b.Fallen,b.People,arena,b.Place);
            if(accepted)D.CharacterRuntime.commit(D.Data,outcome,arena);else D.CharacterRuntime.Battle=null;
            D.Character.sync(D.Data);D.Core.reconcile(D.Data);
            if(accepted)D.CompanyRuntime.outcome(outcome,arena);
        }
        return result;
    };

D.MH.hook("scripts/states/world_state",function(q) {
    q.startNewCampaign = hookStartNewCampaign;
    q.onFinish = hookCampaignFinish;
});

D.MH.hook("scripts/states/world/asset_manager",function(q) {
    q.update = hookAssetsUpdate;
    q.addMoney = hookAddMoney;
    q.addBusinessReputation = hookAddReputation;
});

D.MH.hook("scripts/contracts/contract",function(q) {
    q.processInput = hookContractProcessInput;
    q.setState = hookContractSetState;
    q.setScreen = hookContractSetScreen;
    q.update = hookContractUpdate;
    q.cancel = hookContractCancel;
});

D.MH.hook("scripts/contracts/contract_manager",function(q) {
    q.setActiveContract = hookSetActiveContract;
    q.finishActiveContract = hookFinishActiveContract;
});

D.MH.hook("scripts/entity/tactical/player",function(q) {
    q.kill = hookPlayerKill;
    q.onHired = hookPlayerHired;
    q.onDeath = hookPlayerDeath;
    q.getObituaryInfo = hookObituary;
});

D.MH.hook("scripts/statistics/statistics_manager",function(q) {
    q.addFallen = hookAddFallen;
});

D.MH.hook("scripts/ui/screens/character/character_screen",function(q) {
    q.onDismissCharacter = hookDismiss;
});

D.MH.hook("scripts/states/tactical_state",function(q) {
    q.initMap = hookInitMap;
    q.gatherBrothers = hookGatherBrothers;
});
