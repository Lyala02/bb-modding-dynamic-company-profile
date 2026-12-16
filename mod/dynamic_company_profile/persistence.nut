// Uses MSU's campaign flags, never external PersistentData or raw stream appends.
local D=::DynamicCompanyProfile;
D.Persistence <- {
    read=function(flags) {
        local D=::DynamicCompanyProfile,input=::MSU.Class.FlagDeserializationEmulator(D.Mod,"Company",flags);
        local prefix=input.getEmulatorString(),extra=prefix+".",owned=0;
        foreach(k,v in flags.m)if(k==prefix || (k.len()>extra.len() && k.slice(0,extra.len())==extra))owned++;
        if(!flags.has(prefix)) {if(owned>0)throw "DCP orphan save flags";return null;}
        local count=flags.get(prefix);D.Core.integer(count,1,32760);
        if(owned!=count*2+1)throw "DCP incomplete campaign save";
        for(local i=0;i<count;i++)if(!flags.has(prefix+".data."+i) || !flags.has(prefix+".type."+i))throw "DCP missing save token";
        if(!input.loadDataFromFlagContainer())throw "DCP unreadable campaign save";
        // Validate MSU's allocating grammar before deserializing, following DCD.
        local types=::MSU.Serialization.DataType,stream={At=0,Rows=input.SerializationData.getDataArray()};
        local take=function(name) {
            if(stream.At>=count)throw "DCP truncated save";
            local row=stream.Rows[stream.At++],v=row.getData();
            if(row.getType()!=types[name])throw "DCP save primitive mismatch";
            if(name=="String") {if(typeof v!="string" || v.len()>16384)throw "DCP invalid saved text";}
            else if(name=="Bool") {if(typeof v!="bool")throw "DCP invalid saved boolean";}
            else if(name!="Null")D.Core.integer(v,0);
            else if(v!=null)throw "DCP invalid saved null";
            return v;
        };
        local read=null;
        read=function(depth) {
            if(depth>17)throw "DCP deep save";
            local type=take("U8"),name=types.getKeyForValue(type);
            if(name=="Null")return {Kind=name,Value=null};
            if(["Bool","String","U8","U16","U32","I8","I16","I32"].find(name)!=null)return {Kind=name,Value=take(name)};
            if(name!="Array" && name!="Table")throw "DCP unsupported saved object";
            local length=read(depth+1);D.Core.integer(length.Value,0,count-stream.At);
            if(["U8","U16","U32","I8","I16","I32"].find(length.Kind)==null || name=="Table" && length.Value%2!=0)throw "DCP invalid collection length";
            local seen={};
            for(local i=0;i<length.Value;i++) {
                local row=read(depth+1);
                if(name=="Table" && i%2==0) {
                    if(typeof row.Value!="string" || row.Value in seen)throw "DCP invalid saved key";
                    seen[row.Value]<-true;
                }
            }
            return {Kind=name,Value=null};
        };
        if(take("U8")!=types.Array)throw "DCP invalid save root";
        local length=read(0);if(length.Value!=1)throw "DCP invalid root length";
        read(0);if(stream.At!=count)throw "DCP trailing saved tokens";
        local data=::MSU.Serialization.deserialize(input);
        if(input.Idx!=count-1)throw "DCP unconsumed save";
        this.checkPacked(data);
        return D.Core.validate(D.CompactCodec.unpack(data));
    },
    checkPacked=function(packed) {
        local D=::DynamicCompanyProfile;
        if(typeof packed!="table" || !("Chunks" in packed) || typeof packed.Chunks!="array" || packed.Chunks.len()>64
            || !("Tokens" in packed))throw "DCP invalid compact envelope";
        D.Core.integer(packed.Tokens,3,120000);
    },
    clearStaged=function() {::MSU.System.Serialization.clearFlags();}
};
D.MH.hook("scripts/states/world_state",function(q) {
    q.onSerialize = @(__original) function(out) {
        local D=::DynamicCompanyProfile;
        if(D.Ready && !D.Loading) {
            D.Runtime.refresh();D.CaptainRuntime.refreshForSave();D.Core.validate(D.Data);
            try {
                local packed=D.CompactCodec.pack(D.Data);D.Persistence.checkPacked(packed);
                D.Mod.Serialization.flagSerialize("Company",packed,::World.Flags);
                if(::World.Flags.m.len()>65535)throw "DCP campaign flags exceed native capacity";
                return __original(out);
            }catch(e){D.Persistence.clearStaged();throw e;}
        }
        return __original(out);
    };
    q.onDeserialize = @(__original) function(input) {
        local D=::DynamicCompanyProfile;D.Runtime.reset();D.Started=true;D.Loading=true;
        try {
            local result=__original(input),loaded=D.Persistence.read(::World.Flags);
            // No invented past for existing saves. This build requires a DCP campaign.
            if(loaded==null)throw "DCP "+D.Version+" requires a new campaign created with this build enabled";
            D.Data=loaded;D.Loading=false;D.Ready=true;D.VentureRuntime.reacquire();D.CompanyRuntime.reacquire();D.CaptainRuntime.reacquire();D.Runtime.refresh();return result;
        }catch(e){D.Ready=false;D.Loading=false;D.Data=null;throw e;}
    };
});
