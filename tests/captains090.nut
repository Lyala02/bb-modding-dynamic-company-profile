// Proposed 0.9 captain regressions. Not executed in the implementation session.
return function(check,rejects) {
	local D=::DynamicCompanyProfile,C=D.Core,L=D.Living,K=D.Captains,P=D.CaptainRuntime;
	local old=D.Data,oldReady=D.Ready,oldDay=::TestDay;
	check(K.adjust(0,5,4)==0 && K.adjust(1,3,4)==1 && K.adjust(10,5,4)==13 && K.adjust(10,3,4)==8,"captain weights round half up and leave zero unchanged");
	check(P.natural("scripts/entity/tactical/humans/dcp_venture_front_0")==20 && P.natural("scripts/entity/tactical/humans/dcp_venture_ranged_2")==50,"saved venture scripts keep their troop strength");
	check(P.natural("scripts/entity/tactical/humans/dcp_rival_pale_bow")==30 && P.natural("scripts/entity/tactical/humans/dcp_rival_cinder_dog")==null,"a ranged charter script can be a captain and a dog cannot");
	::TestDay=1;D.Ready=true;D.Data=C.fresh(1,{Schema=1,Rivals=true,RankPay=false},17);
	check(L.open(D.Data),"captain fixture opens the resident pool");
	local seen={},people={};
	foreach(k,v in D.Data.Living.Residents) {
		check(v.Captain!=null && v.Captain.Status=="present" && v.History.len()==1 && v.History[0].Kind=="appointment","every resident starts with one appointed captain");
		check(!(v.Captain.Name in seen),"current captain names do not collide");seen[v.Captain.Name]<-true;
		check(!(v.Captain.PersonUID.tostring() in people),"person UIDs are unique");people[v.Captain.PersonUID.tostring()]<-true;
		check(v.Captain.PersonUID!=v.UID,"a person UID is not the company UID");
		if(v.Charter=="pale_sashes")check(v.Captain.Name=="Edmund Pell" && v.Captain.Provenance=="authored","the Pale Sashes keep their authored captain");
	}
	local sample=null;foreach(k,v in D.Data.Living.Residents)if(v.Charter==""){sample=v;break;}
	local weights=K.adjusted(sample),sum=0;foreach(id in D.LivingDefs.AssignOrder)if(weights[id]>0)sum+=weights[id];
	check(sum>0 && K.chooseAssignment(D.Data,sample)!=null,"assignment draws against the adjusted positive total");
	local focus=D.LivingDefs.focus(sample.Focus),siege=focus.Weights.siege;focus.Weights.siege=0;
	check(K.adjusted(sample).siege==0,"a zero weight stays zero for every captain style");focus.Weights.siege=siege;
	sample.Captain.Style="opportunistic";
	check(K.adjusted(sample).beast>focus.Weights.beast,"an opportunistic captain raises the highest base daily pay");
	local before=C.copy(sample.Captain),previous=C.copy(sample.History);
	check(K.lose(D.Data,sample,sample.LastDay,"unknown","reported") && sample.Captain.Status=="unknown","an unexplained loss does not invent a death");
	sample.Captain=before;sample.History=previous;K.project(D.Data,sample);
	for(local i=0;i<8;i++)K.push(sample,K.entry("work",sample.LastDay,"reported",sample.Captain.PersonUID,sample.Captain.Name,null,null,"watch",i%2==0?"success":"setback"));
	check(sample.History.len()==6,"captain history keeps six entries");
	sample.History=previous;K.project(D.Data,sample);
	D.Data.Day=1;check(D.Companies.publish(D.Data.Companies,1,100),"first captain report");
	local first=D.Data.Companies.Current.ID,uid=sample.UID,oldName=sample.Captain.Name;
	sample.Captain.Name="Soren Black";K.project(D.Data,sample);
	D.Data.Day=8;check(D.Companies.publish(D.Data.Companies,8,100),"second captain report");
	local oldProfile=::CompanyProfile.getCompanyProfile(uid,first),newer=::CompanyProfile.getCompanyProfile(uid,D.Data.Companies.Current.ID);
	check(oldProfile!=null && oldProfile.Captain.Name==oldName && oldProfile.ReportID==first,"an old report does not expose the newer captain");
	check(newer.Captain.Name=="Soren Black" && ::CompanyProfile.getCompanyProfile(uid,99999)==null,"the current report is explicit and a missing report is null");
	local contacts=::CompanyProfile.getObservedContacts();
	check(contacts==null || contacts.Contacts.len()==0,"contacts are refused or empty without a bound captain in view");
	sample.Captain.Name=oldName;K.project(D.Data,sample);
	local host=C.copy(D.Data);host.Day=30;local row=null;foreach(k,v in host.Living.Residents)if(v.Charter=="" && v.Humans>=6){row=v;break;}
	row.LastDay=30;check(L.beginLease(host,row.UID,77,30,0),"captain strength fixture can take a lease");
	row.Captain.Strength=20;row.HumanMilli=320000;row.Humans=6;
	check(L.applyProof(host,row.UID,30,"retreated",2,80000)=="rebuilding" && row.HumanMilli==80000 && row.HumanMilli!=L.scaleCount(320000,6,2),"exact retreated strength is not the average of the old cohort");
	row.Captain.Status="present";row.Captain.Strength=400;row.Humans=6;row.HumanMilli=120000;row.Cohort=null;
	check(P.plan(row,30)==null,"an unrepresentable captain defers the lease instead of being healed");
	// Report prose uses dated descriptors, never live replacement biography.
	local rowView={Captain=K.publicCaptain(sample.Captain),Focus=sample.Focus,History=K.publicHistory(sample.History)},profile={};
	rowView.Captain.Status="dead";K.decorate(profile,rowView,null);
	check(profile.CaptainVoice==null && profile.CaptainIntro.find("leads")==null,"a dead captain neither leads nor speaks as the current captain");
	rowView.Captain.Status="unknown";K.decorate(profile,rowView,null);
	check(profile.HistoryLines.len()==rowView.History.len() && typeof profile.HistoryLines[0]=="table","unknown context never consumes a chronicle descriptor slot");
	rowView.Captain.Status="present";rowView.Captain.Name="Edmund Pell";rowView.Captain.Provenance="reported";K.decorate(profile,rowView,"pale_sashes");
	check(profile.CaptainIntro!=K.Authored.pale_sashes.Text,"a later unrelated person with the same name cannot inherit the authored biography");
	foreach(text in K.Links.appointment)check(text.find("hired to create")==null && text.find("changed hands")==null,"initial appointment links state only the dated appointment");
	foreach(text in K.Links.work)check(text.find("same captain")==null && text.find("completed hire")==null && text.find("did not change")==null,"work links do not invent completion or a continued captain");
	// Same committed casualty draw, exact existing cohort, no extra man or money.
	foreach(mode in ["loss","survival","payroll"]) {
		local data=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},17);L.open(data);data.Day=30;
		local member=L.resident(data,data.Living.Slots[0]);member.LastDay=30;member.Humans=3;member.HumanMilli=105000;member.Cohort=[20,35,50];member.Captain.Strength=50;member.Captain.NativeStrength="50";member.Captain.CohortAt=2;
		local person=member.Captain.PersonUID,allocator=data.Living.NextPerson,purse=member.Treasury;
		member.AssignKind="watch";member.AssignOutcome=2;K.noteWork(data,member,30);
		if(mode=="payroll")K.attrition(data,member,30,2);else K.attrition(data,member,30,2,mode=="loss" ? 2 : 1);
		check(member.Humans==2 && member.Treasury==purse,"captain "+mode+" consumes only existing heads and leaves the purse alone");
		if(mode=="loss") {
			check(member.HumanMilli==55000 && member.Cohort[0]==20 && member.Cohort[1]==35 && member.Captain.Strength==20 && member.Captain.PersonUID!=person,"committed assignment loss removes the chosen fifty-strength captain and promotes an existing twenty-strength man");
			check(data.Living.NextPerson==allocator+1 && member.History[member.History.len()-1].PreviousPersonUID==person,"one assignment creates exactly one successor identity");
		} else check(member.Captain.PersonUID==person && member.Captain.Strength==50 && member.HumanMilli==(mode=="payroll" ? 85000 : 70000) && data.Living.NextPerson==allocator,"known captain survives without being averaged, healed or recreated during "+mode);
		local originalWork=false;foreach(entry in member.History)if(entry.Kind=="work" && entry.PersonUID==person && entry.Result=="setback")originalWork=true;
		check(originalWork,"the actual original captain owns the resolved setback, never his successor");
		local view={Captain=K.publicCaptain(member.Captain),Focus=member.Focus,History=K.publicHistory(member.History)},p={};K.decorate(p,view,null);
		check(p.HistoryLines.len()==member.History.len() && p.HistoryLines[1].Work=="watch","dated work survives the production profile projector after "+mode);
	}
	local strict=C.fresh(1,{Schema=1,Rivals=false,RankPay=false},17);L.open(strict);K.validateLedger(strict);
	local corrupt=C.copy(strict),first=L.resident(corrupt,corrupt.Living.Slots[0]),second=L.resident(corrupt,corrupt.Living.Slots[1]);second.Captain.PersonUID=first.Captain.PersonUID;
	rejects(function(){K.validateLedger(corrupt);},"one person UID cannot belong to two different companies");
	corrupt=C.copy(strict);first=L.resident(corrupt,corrupt.Living.Slots[0]);first.Captain.PersonUID=corrupt.Living.NextPerson;
	rejects(function(){K.validateLedger(corrupt);},"a saved captain cannot invent an unallocated person UID");
	corrupt=C.copy(strict);first=L.resident(corrupt,corrupt.Living.Slots[0]);first.History[0].Name="Another identity";
	rejects(function(){K.validateLedger(corrupt);},"one person UID cannot carry conflicting historical names");
	corrupt=C.copy(strict);first=L.resident(corrupt,corrupt.Living.Slots[0]);second=L.resident(corrupt,corrupt.Living.Slots[1]);second.Captain.Name=first.Captain.Name;second.History[0].Name=first.Captain.Name;
	rejects(function(){K.validateLedger(corrupt);},"still-resident current captain names stay unique");
	// All style/focus draws use the actual adjusted positive sum, not 100.
	foreach(focusID,definition in D.LivingDefs.Focuses)foreach(style in K.Styles) {
		local member=L.resident(strict,strict.Living.Slots[0]);member.Focus=focusID;member.Captain.Style=style;
		for(local seq=0;seq<9;seq++) {
			member.AssignSeq=seq;local adjusted=K.adjusted(member),total=0;
			foreach(id in D.LivingDefs.AssignOrder)if(adjusted[id]>0)total+=adjusted[id];
			local roll=L.mix(strict.Living.Seed,member.UID,seq+1)%total,acc=0,expected=null;
			foreach(id in D.LivingDefs.AssignOrder)if(adjusted[id]>0){acc+=adjusted[id];if(expected==null && roll<acc)expected=id;}
			check(K.chooseAssignment(strict,member)==expected,"weighted captain draw matches adjusted total: "+focusID+"/"+style+"/"+seq);
		}
	}
	D.Data=old;D.Ready=oldReady;::TestDay=oldDay;
};
