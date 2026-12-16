this.dcp_venture_order <- this.inherit("scripts/ai/world/orders/mercenary_order", {
    m={Sequence=0,ArrivedDay=0},
    function configure(target,sequence){this.setSettlement(target);this.m.Sequence=sequence;this.m.ArrivedDay=0;},
    function onSerialize(out){
        this.mercenary_order.onSerialize(out);out.writeI32(this.m.Sequence);
        // The native controller does not serialize LastBehavior. Discard old
        // service credit when saving while another behavior has interrupted us.
        local previous=this.getController().getActiveBehavior();
        out.writeI32(previous!=null && previous!=this ? 0:this.m.ArrivedDay);
    },
    function onDeserialize(input){this.mercenary_order.onDeserialize(input);this.m.Sequence=input.readI32();this.m.ArrivedDay=input.readI32();},
    function onExecute(entity,changed) {
        local D=::DynamicCompanyProfile;if(!D.Runtime.writable() || entity.isInCombat())return false;
        local key=D.VentureRuntime.owned(entity);
        if(key==null){this.getController().popOrder();return true;}
        local row=D.Data.Ventures.Companies[key],target=D.Runtime.unwrap(this.m.TargetSettlement);
        if(row.Job.Sequence!=this.m.Sequence || row.Job.Settled){this.getController().popOrder();return true;}
        // Native changed compares this order with the previously executed
        // behavior. Null is the ordinary first execution after a load, whose
        // saved ongoing service may resume; a real flee/pursuit resets it.
        if(changed && this.getController().getActiveBehavior()!=null)this.m.ArrivedDay=0;
        if(target==null || !target.isAlive() || target.isIsolated() || !target.isAlliedWith(entity)) {
            D.VentureRuntime.service(entity,target,this.m.Sequence,this.m.ArrivedDay);this.getController().popOrder();return true;
        }
        if(target.getTile().ID!=entity.getTile().ID) {
            this.m.ArrivedDay=0;
            local move=this.new("scripts/ai/world/orders/move_order");move.setDestination(target.getTile());move.setRoadsOnly(false);this.getController().addOrderInFront(move);return true;
        }
        if(this.m.ArrivedDay==0)this.m.ArrivedDay=D.Runtime.day();
        entity.setOrders(row.Job.Kind=="guard" ? "Standing guard" : "Completing patrol");
        if(D.VentureRuntime.service(entity,target,this.m.Sequence,this.m.ArrivedDay))this.getController().popOrder();
        return true;
    }
});
