// Exercise admissions against the actual facade with a synchronous native getter callback.
return function(check,rejects,provider) {
    local D=::DynamicCompanyProfile,C=D.Core,previous=D.Data,loading=D.Loading,normalTime=::World.getTime;
    function story(instance) {return {Instance=instance,Title="Company outcome",Text="An observed company outcome.",Participants=[]};}
    function reset() {D.Data=C.fresh(::TestDay,{Schema=1,Rivals=false,RankPay=false});}
    function duringTime(callback,invoke) {
        local fired=false;
        ::World.getTime=function(){
            if(!fired){fired=true;callback();}
            return normalTime.call(this);
        };
        try {local result=invoke();::World.getTime=normalTime;return result;}
        catch(e){::World.getTime=normalTime;throw e;}
    }
    D.Loading=false;reset();local context=provider.getContext(),nested=false;
    local admitted=duringTime(function(){nested=provider.recordStory(context,story("same"));},
        function(){return provider.recordStory(context,story("same"));});
    check(nested && !admitted && D.Data.History.len()==1 && D.Data.ProviderKeys.example.len()==1,"nested identical story wins once in the current ledger");

    reset();local entry=story("outer");
    admitted=duringTime(function(){entry.Instance="changed";nested=provider.recordStory(context,story("inner"));},
        function(){return provider.recordStory(context,entry);});
    check(nested && admitted && "inner" in D.Data.ProviderKeys.example && "outer" in D.Data.ProviderKeys.example
        && !("changed" in D.Data.ProviderKeys.example) && !provider.recordStory(context,story("outer")),"first reentrant key table retains both admissions and detaches the submission");

    reset();for(local i=0;i<127;i++)check(provider.recordStory(context,story("prior_"+i)),"seed provider key capacity");
    admitted=duringTime(function(){nested=provider.recordStory(context,story("last"));},
        function(){return provider.recordStory(context,story("overflow"));});
    check(nested && !admitted && D.Data.ProviderKeys.example.len()==128 && C.validate(D.Data)==D.Data,"nested admission cannot invalidate save capacity");

    reset();
    rejects(function(){duringTime(function(){nested=provider.setProgress(context,"witness",3);},
        function(){return provider.setProgress(context,"witness",1);});},"outer lower progress is rejected against the newly accepted value");
    check(nested && D.Data.Progress.example_witness==3 && D.Data.Honours.example_witness.Day==::TestDay,"nested progress and its first-earned date survive");
    D.Data=previous;D.Loading=loading;
};
