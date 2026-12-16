// Earned company honours own these permanent benefits; no extra saved ledger.
local D=::DynamicCompanyProfile;
D.Passives <- {
    description=function(id){
        local effect=::DynamicCompanyProfile.Honours.effect(id);
        return effect==null ? null : effect.Text;
    },
    read=function(data){
        local honours=::DynamicCompanyProfile.Honours,xp=0,barter=0;
        foreach(id,earned in data.Honours) {
            local effect=honours.effect(id);
            if(effect==null || earned.ID!=id || earned.Owner!=effect.Owner)continue;
            xp+=effect.XP;barter+=effect.Barter;
        }
        return {XPPercent=::Math.min(honours.Caps.XP,xp),BarterPercent=::Math.min(honours.Caps.Barter,barter)};
    },
    serializing=function(){
        if(!("MSU" in getroottable()) || !("Serialization" in ::MSU))return false;
        local s=::MSU.Serialization;
        return ("IsLoading" in s && s.IsLoading) || ("IsSaving" in s && s.IsSaving);
    },
    context=function(){local D=::DynamicCompanyProfile;
        if(!D.Ready || D.Loading || D.Data==null || this.serializing() || !("World" in getroottable())
            || !("State" in ::World) || ::World.State==null || !("Assets" in ::World) || ::World.Assets==null)return null;
        local ctx={Data=D.Data,Epoch=D.Epoch,Flags=::World.Flags,State=D.Runtime.unwrap(::World.State),Assets=D.Runtime.unwrap(::World.Assets)};
        return this.current(ctx) ? ctx:null;
    },
    current=function(ctx){local D=::DynamicCompanyProfile;
        return ctx!=null && D.Ready && !D.Loading && !this.serializing() && D.Data==ctx.Data
            && D.Epoch==ctx.Epoch && ::World.Flags==ctx.Flags && D.Runtime.unwrap(::World.State)==ctx.State && D.Runtime.unwrap(::World.Assets)==ctx.Assets;
    },
    actor=function(ctx,bro){local R=::DynamicCompanyProfile.Runtime;
        if(!this.current(ctx) || R.unwrap(bro)==null)return false;bro=R.unwrap(bro);
        if(!bro.isAlive() || !bro.isPlayerControlled() || bro.isGuest() || !this.current(ctx))return false;
        local flags=bro.getFlags(),found=false;
        foreach(candidate in ::World.getPlayerRoster().getAll())if(R.unwrap(candidate)==bro){found=true;break;}
        return found && this.current(ctx) && bro.getFlags()==flags && this.current(ctx);
    },
    experience=function(bro,xp,scale){
        if(typeof scale!="bool" || !scale || (typeof xp!="integer" && typeof xp!="float") || !(xp>0))return xp;
        local ctx=this.context();if(ctx==null || !this.actor(ctx,bro))return xp;
        local bonus=this.read(ctx.Data).XPPercent;
        return bonus>0 && this.current(ctx) ? xp*(1.0+bonus/100.0):xp;
    },
    price=function(assets,original,direction){local ctx=this.context();
        if(ctx==null || ::DynamicCompanyProfile.Runtime.unwrap(assets)!=ctx.Assets)return original.call(assets);
        local value=original.call(assets);
        if(!this.current(ctx) || ::DynamicCompanyProfile.Runtime.unwrap(assets)!=ctx.Assets)return value;
        local bonus=this.read(ctx.Data).BarterPercent;
        return bonus>0 ? value+direction*bonus/100.0:value;
    }
};
D.MH.hook("scripts/entity/tactical/player",function(q){
    q.addXP = @(__original) function(xp,scale=true){return __original(::DynamicCompanyProfile.Passives.experience(this,xp,scale),scale);};
});
D.MH.hook("scripts/states/world/asset_manager",function(q){
    q.getBuyPriceMult = @(__original) function(){return ::DynamicCompanyProfile.Passives.price(this,__original,-1);};
    q.getSellPriceMult = @(__original) function(){return ::DynamicCompanyProfile.Passives.price(this,__original,1);};
});
