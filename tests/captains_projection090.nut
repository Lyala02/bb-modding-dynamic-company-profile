// Browser fixtures come from production publication/profile projectors.
// Their declared reported outcomes are layout scenarios, not native claims.
return function(check) {
	local D=::DynamicCompanyProfile,C=D.Core,L=D.Living,K=D.Captains,oldData=D.Data,oldReady=D.Ready,oldLoading=D.Loading;
	D.Ready=true;D.Loading=false;D.Data=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);L.open(D.Data);
	local data=D.Data,v=L.resident(data,data.Rivals.Charters.pale_sashes.UID),person=v.Captain.PersonUID;
	local present=function(filter) {
		local board=::CompanyProfile.getCompanies(0,filter),profiles=L.profiles(data,board.Rows);
		return {Companies=board,Charters=profiles};
	};
	D.Companies.publish(data.Companies,1,100);local initial=present("active"),initialReport=data.Companies.Current.ID;
	data.Day=11;v.LastDay=11;
	K.push(v,K.entry("work",2,"reported",person,v.Captain.Name,null,null,"watch","setback"));
	K.attrition(data,v,3,5,0);K.noteRebuilding(data,v,3,"reported");K.noteRecovery(data,v,11);L.mirror(data,v,true);
	check(v.History.len()==6 && v.History[0].Kind=="appointment" && v.History[1].Kind=="work" && v.History[1].Work=="watch" && v.History[1].Result=="setback" && v.Captain.PersonUID!=person,"six-kind UI scenario uses a reported casualty and existing-cohort succession");
	D.Companies.publish(data.Companies,11,100);local successor=present("active"),successorReport=data.Companies.Current.ID;
	local profile=null;foreach(row in successor.Charters)if(row.UID==v.UID)profile=row;
	check(profile!=null && profile.HistoryLines.len()==6 && profile.HistoryLines[1].Work=="watch" && profile.HistoryLines[2].Kind=="loss" && profile.HistoryLines[3].PreviousName!=null,"production profile retains all six dated descriptors, work and prior captain");
	local before=D.CompactCodec.pack(data).Digest,detached=::CompanyProfile.getCompanyProfile(v.UID,successorReport);
	detached.Captain.Name="Detached edit";detached.History[0].Name="Detached history";
	check(D.CompactCodec.pack(data).Digest==before && ::CompanyProfile.getCompanyProfile(v.UID,initialReport).Captain.PersonUID==person,"public captain/history reads are detached and old reports remain immutable");
	data.Day=12;v.LastDay=12;K.lose(data,v,12,"escaped","observed");L.mirror(data,v);
	data.Day=18;D.Companies.publish(data.Companies,18,100);local escaped=present("active");
	data.Day=19;L.markUnknown(data,v.UID,19);local unknownUID=data.Rivals.Charters.iron_measure.UID;L.markUnknown(data,unknownUID,19);
	data.Day=25;D.Companies.publish(data.Companies,25,100);local unknown=present("unknown");
	data.Day=26;L.finish(data,v,26,false,1);
	data.Day=32;D.Companies.publish(data.Companies,32,100);local destroyed=present("destroyed");
	C.validate(data);
	D.Data=oldData;D.Ready=oldReady;D.Loading=oldLoading;
	return {Initial=initial,Successor=successor,Escaped=escaped,Unknown=unknown,Destroyed=destroyed,UID=v.UID,UnknownUID=unknownUID};
};
