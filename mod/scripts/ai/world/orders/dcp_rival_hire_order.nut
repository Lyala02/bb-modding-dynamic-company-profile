this.dcp_rival_hire_order <- this.inherit("scripts/ai/world/orders/mercenary_order", {
    function onExecute(entity,changed) {
        local D=::DynamicCompanyProfile;
        if(!D.Ready || D.Loading)return false;
        local target=D.Runtime.unwrap(this.m.TargetSettlement);
        if(target==null || !target.isAlive() || D.RivalRuntime.owned(entity)==null) {this.getController().popOrder();return true;}
        if(target.getTile().ID!=entity.getTile().ID) {
            local move=this.new("scripts/ai/world/orders/move_order");move.setDestination(target.getTile());this.getController().addOrderInFront(move);return true;
        }
        entity.setOrders("Getting Hired");D.RivalRuntime.hire(entity,target);this.getController().popOrder();return true;
    }
});
