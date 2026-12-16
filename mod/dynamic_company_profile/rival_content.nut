// Owned loadouts on native mercenary actors. All equipment uses ordinary native drops.
local D=::DynamicCompanyProfile;
D.RivalContent <- {
    Roles={
        pale_spear={Strength=30,Row=0,Dog=false,Base="mercenary",Items=["weapons/fighting_spear","shields/wooden_shield","armor/padded_leather","helmets/kettle_hat"]},
        pale_pole={Strength=30,Row=1,Dog=false,Base="mercenary",Items=["weapons/pike","armor/padded_leather","helmets/kettle_hat"]},
        pale_bow={Strength=30,Row=1,Dog=false,Base="mercenary_ranged",Items=["weapons/war_bow","ammo/quiver_of_arrows","armor/padded_leather","helmets/full_leather_cap"]},
        iron_shield={Strength=40,Row=0,Dog=false,Base="mercenary",Items=["weapons/arming_sword","shields/heater_shield","armor/mail_shirt","helmets/mail_coif"]},
        iron_bill={Strength=40,Row=1,Dog=false,Base="mercenary",Items=["weapons/billhook","armor/mail_shirt","helmets/kettle_hat"]},
        iron_crossbow={Strength=40,Row=1,Dog=false,Base="mercenary_ranged",Items=["weapons/crossbow","ammo/quiver_of_bolts","armor/basic_mail_shirt","helmets/mail_coif"]},
        cinder_spear={Strength=40,Row=0,Dog=false,Base="mercenary",Items=["weapons/boar_spear","shields/kite_shield","armor/patched_mail_shirt","helmets/kettle_hat"]},
        cinder_pole={Strength=40,Row=1,Dog=false,Base="mercenary",Items=["weapons/billhook","armor/patched_mail_shirt","helmets/kettle_hat"]},
        cinder_bow={Strength=40,Row=1,Dog=false,Base="mercenary_ranged",Items=["weapons/war_bow","ammo/quiver_of_arrows","armor/padded_leather","helmets/full_leather_cap"]},
        cinder_dog={Strength=5,Row=0,Dog=true,Base="wardog",Items=[]},
        red_axe={Strength=60,Row=0,Dog=false,Base="mercenary",Items=["weapons/fighting_axe","shields/kite_shield","armor/reinforced_mail_hauberk","helmets/full_helm"]},
        red_twohand={Strength=60,Row=0,Dog=false,Base="mercenary",Items=["weapons/greataxe","armor/coat_of_scales","helmets/full_helm"]},
        red_duelist={Strength=60,Row=0,Dog=false,Base="mercenary",Items=["weapons/arming_sword","armor/reinforced_mail_hauberk","helmets/full_helm"]}
    },
    path=function(role) {if(!(role in this.Roles))throw "DCP unknown rival role";return "scripts/entity/tactical/humans/dcp_rival_"+role;},
    role=function(troop) {foreach(role,def in this.Roles)if(troop.Script==this.path(role))return role;throw "DCP unexpected charter troop script";},
    equip=function(actor,role) {
        local def=this.Roles[role];
        foreach(item in def.Items)actor.getItems().equip(::new("scripts/items/"+item));
        if(def.Base=="mercenary_ranged")actor.getItems().addToBag(::new("scripts/items/weapons/dagger"));
        if(role=="red_duelist")actor.getSkills().add(::new("scripts/skills/perks/perk_duelist"));
    },
    add=function(party,role) {
        local def=this.Roles[role],t=clone ::Const.World.Spawn.Unit;
        t.ID=def.Dog ? ::Const.EntityType.Wardog : def.Base=="mercenary_ranged" ? ::Const.EntityType.MercenaryRanged : ::Const.EntityType.Mercenary;
        t.Variant=0;t.Strength=def.Strength;t.Row=def.Row;t.Name="";t.Script=this.path(role);t.Party=::WeakTableRef(party);t.Faction=party.getFaction();
        party.getTroops().push(t);party.updateStrength();return t;
    }
};
