// One named captain per resident company. Identity is a person UID.
// Troop binding, exact retreat strength and native reacquisition live in captains_runtime.nut.
local D=::DynamicCompanyProfile;
D.Captains <- {
	Styles=["cautious","methodical","opportunistic"],
	Statuses=["present","dead","escaped","unknown","departed"],
	Provenance=["authored","observed","reported"],
	Kinds=["appointment","work","loss","rebuilding","recovery","ended"],
	Names=[
		"Edmund Pell","Harald Voss","Rolf Keene","Osric Hale",
		"Adam Keller","Bruno Hart","Caspar Lind","Dieter Holm",
		"Erik Stahl","Franz Bode","Gert Maier","Hans Ried",
		"Ivo Langer","Janos Feld","Karl Ott","Lars Vogt",
		"Martin Beck","Nils Adler","Otto Brandt","Paul Rehm",
		"Quirin Falk","Stefan Mohr","Tomas Berg","Udo Kern",
		"Viktor Haas","Werner Lutz","Anton Graf","Bernd Koch",
		"Conrad Weiss","Ewald Roth","Friedrich Baum","Gregor Stein",
		"Helmut Kraus","Johann Pfeifer","Klaus Berger","Leonhard Amsel",
		"Markus Huber","Norbert Schulz","Peter Wagner","Rainer Vogel"
	],
	Authored={
		pale_sashes={Name="Edmund Pell",Text="Edmund Pell used to call a levy roll while the town's officers argued over who had paid it. At one muster he kept calling a missing carter until the man arrived with the pay chest. Pell made the officers wait as well. The Pale Sashes hired him to drill their recruits and soon discovered that he remembered every excuse offered on a man's first morning. He still asks questions with the roll open. Men who intend to lie prefer him to put it away first."},
		iron_measure={Name="Harald Voss",Text="Harald Voss came off the carts after an employer counted the delivered sacks and forgot to count the guards. Voss put his own empty bowl on the scale until the man asked what it weighed. That argument earned him his wages and no further cart work. The Iron Measure offered both. He describes a plan by setting objects on a table, then becomes irritated when someone drinks from the flank. His men move the cups before asking him how a job should be done."},
		cinder_hounds={Name="Rolf Keene",Text="Rolf Keene learned to handle dogs from a man who insisted the animals understood a quiet word. Keene says this was true; it was the handlers who needed shouting at. He once stopped a pay discussion to find a missing leash, then made its owner explain why a dog was sitting under the employer's table. The Cinder Hounds still repeat the employer's answer. Keene won't tell the story himself. He is much more interested in whether the fellow asking has remembered to close the gate."},
		red_account={Name="Osric Hale",Text="Osric Hale first made his reputation unpopular by asking who would pay for the men a contract was likely to lose. An employer called him a coward, then tried to lower the price. Hale asked why cheap courage was suddenly worth less. He has been discussing replacements before marching ever since. The Red Account like his arithmetic best when it is applied to somebody else's purse. When a man wants to take a hard fight for glory, Hale offers to let him collect the fee in glory as well."}
	},
	FocusIntro={
		undead_hunters="He talks about a grave road as another man talks about a leaking roof: which part fails, who must stand beneath it, and why the employer ought to pay more.",
		beast_slayers="He lets an employer finish describing the beast before asking how many men gave that description and came back. The answer interests him more than the size of its teeth.",
		greenskin_fighters="He has little patience for a man demonstrating bravery with both hands away from his shield. Ask about a pursuit and he first asks who is keeping the line together.",
		caravan_guards="He judges an impressive march by the last cart. He will hear a merchant complain about the pace, but prefers to hear it while the merchant helps push.",
		border_wardens="He taps a route with one finger and asks where the men are expected to sleep. An employer offering only a proud speech is invited to spend the first night there himself.",
		siege_veterans="He dislikes being told a siege will be short. He asks who brings the dry socks, then waits for the man describing the glorious assault to answer.",
		pathfinders="He asks a guide to point with a hand instead of a story. A longer road may be worth taking, he says; a longer explanation seldom improves the ground.",
		disciplined_generalists="He makes a recruit show how he packs before asking how he fights. A magnificent swordsman who cannot find his own bread gets the same lesson as everyone else."
	},
	Voice={
		cautious=[
			"Tell me where we come out. You can point at the purse afterwards.",
			"I heard the brave part. Now tell me who is bringing the spare shields.",
			"If he wants that road held for nothing, let him stand there first."
		],
		methodical=[
			"Four nights. Say it again with your clerk listening.",
			"He can explain the missing strap while he carries the load. Pack another.",
			"The fellow said tomorrow yesterday. Put a day on it this time."
		],
		opportunistic=[
			"No, let him finish. He has nearly talked himself up another hundred.",
			"For that price I can take the long road. For his first price I could barely leave the inn.",
			"He called the other captain greedy. I asked what the captain had been offered."
		]
	},
	Links={
		recovery=[
			"The company has mustered again. The old losses are still in the account.",
			"A new roll is being called for the men who are still here. The missing are still missing.",
			"They are back in the field. The men they lost are still on the old roll."
		],
		appointment=[
			"His name was entered at the head of the company roll on this date.",
			"From this date, the captain named here answered for the company.",
			"The company entered his name as captain in the account."
		],
		work=[
			"The next hire brought its own terms and dangers.",
			"This was the next piece of work reported under their banner.",
			"Whatever came before, the next employer still wanted the work done."
		],
		unknown=[
			"There has been no fresh account of this captain. His death has not been confirmed.",
			"A late account is not the same thing as news that the captain is dead.",
			"He was last named on the day in this account. Where he is now was not reported."
		]
	},
	adjust=function(weight,numer,denom) {
		// Half up. A positive weight stays at least 1. Zero stays zero and cannot become a new choice.
		if(typeof weight!="integer" || weight<=0)return 0;
		local scaled=(weight*numer+(denom/2))/denom;
		return scaled<1 ? 1 : scaled;
	},
	adjusted=function(v) {
		local F=::DynamicCompanyProfile.LivingDefs,focus=F.focus(v.Focus),style=null,out={};
		if(v.Captain!=null && v.Captain.Status=="present")style=v.Captain.Style;
		local best=null;
		if(style=="opportunistic")foreach(id in F.AssignOrder) {
			if(focus.Weights[id]<=0)continue;
			local work=F.assignment(id);
			if(best==null || work.Pay*best.Days>best.Pay*work.Days)best=work;
		}
		foreach(id in F.AssignOrder) {
			local w=focus.Weights[id];
			if(style=="cautious") {
				if(id=="watch" || id=="escort")w=this.adjust(w,5,4);
				else if(id=="beast" || id=="undead" || id=="siege")w=this.adjust(w,3,4);
			} else if(style=="methodical" && id==focus.Preferred)w=this.adjust(w,5,4);
			else if(style=="opportunistic" && best!=null && focus.Weights[id]>0 && F.assignment(id).Pay*best.Days==best.Pay*F.assignment(id).Days)w=this.adjust(focus.Weights[id],5,4);
			out[id]<-w;
		}
		return out;
	},
	chooseAssignment=function(data,v) {
		local F=::DynamicCompanyProfile.LivingDefs,weights=this.adjusted(v),sum=0,kind=F.focus(v.Focus).Preferred;
		foreach(id in F.AssignOrder)if(weights[id]>0)sum+=weights[id];
		if(sum<=0)return kind;
		// The draw is the existing mix. The modulus is the adjusted positive total, not a fixed 100.
		local roll=::DynamicCompanyProfile.Living.mix(data.Living.Seed,v.UID,v.AssignSeq+1)%sum,acc=0;
		foreach(id in F.AssignOrder) {
			local w=weights[id];if(w<=0)continue;
			acc+=w;if(roll<acc)return id;
		}
		return kind;
	},
	entry=function(kind,day,provenance,person,name,previous,previousName,work,result) {
		return {Kind=kind,Day=day,Provenance=provenance,PersonUID=person,Name=name,PreviousPersonUID=previous,PreviousName=previousName,Work=work,Result=result};
	},
	push=function(v,row) {
		if(typeof v.History!="array")v.History=[];
		v.History.push(row);
		while(v.History.len()>6)v.History.remove(0);
	},
	publicCaptain=function(cap) {
		if(cap==null)return null;
		return {PersonUID=cap.PersonUID,Name=cap.Name,Style=cap.Style,Status=cap.Status,Day=cap.Day,Provenance=cap.Provenance};
	},
	publicHistory=function(rows) {
		if(typeof rows!="array")return null;
		local out=[];
		foreach(row in rows)out.push(this.entry(row.Kind,row.Day,row.Provenance,row.PersonUID,row.Name,row.PreviousPersonUID,row.PreviousName,row.Work,row.Result));
		return out;
	},
	project=function(data,v) {
		local key=v.UID.tostring();if(!(key in data.Companies.Records))return;
		local r=data.Companies.Records[key];
		r.Captain=this.publicCaptain(v.Captain);r.History=this.publicHistory(v.History);
	},
	clearBinding=function(cap) {
		cap.Index=-1;cap.LeaseGen=0;cap.TroopID=0;cap.Variant=0;cap.TroopRow=0;cap.TroopName="";cap.Script="";cap.CohortAt=-1;
	},
	blank=function(person,name,style,day,provenance,strength,nativeStrength=null) {
		if(nativeStrength==null)nativeStrength=::DynamicCompanyProfile.CaptainRuntime.native(strength);
		return {PersonUID=person,Name=name,Style=style,Status="present",Day=day,Provenance=provenance,Strength=strength,NativeStrength=nativeStrength,
			Index=-1,LeaseGen=0,TroopID=0,Variant=0,TroopRow=0,TroopName="",Script="",CohortAt=-1};
	},
	used=function(data) {
		local used={};
		foreach(k,v in data.Living.Residents)if(v.Phase<::DynamicCompanyProfile.Living.Destroyed && v.Captain!=null && (v.Captain.Status=="present" || v.Captain.Status=="unknown"))used[::DynamicCompanyProfile.Living.nameKey(v.Captain.Name)]<-true;
		return used;
	},
	appoint=function(data,v,day,provenance,result,previous,strength,nativeStrength=null) {
		local C=::DynamicCompanyProfile.Core,L=data.Living;
		C.integer(day,v.Founded,data.Day);C.integer(strength,0,400);
		if(nativeStrength==null)nativeStrength=::DynamicCompanyProfile.CaptainRuntime.native(strength);
		if(nativeStrength==null || ::DynamicCompanyProfile.CaptainRuntime.units(::DynamicCompanyProfile.CaptainRuntime.nativeValue(nativeStrength))!=strength)return false;
		if(["appointed","succeeded"].find(result)==null || this.Provenance.find(provenance)==null)return false;
		if(L.NextPerson>=C.Max)return false;
		local name=null,used=this.used(data);
		if(previous==null && v.Charter!="" && v.Charter in this.Authored && !(::DynamicCompanyProfile.Living.nameKey(this.Authored[v.Charter].Name) in used))name=this.Authored[v.Charter].Name;
		if(name==null) {
			for(local n=0;n<this.Names.len();n++) {
				local candidate=this.Names[(L.NextPerson+n)%this.Names.len()];
				if(!(::DynamicCompanyProfile.Living.nameKey(candidate) in used)){name=candidate;break;}
			}
		}
		if(name==null)return false;
		C.text(name,80);
		local person=L.NextPerson;L.NextPerson=person+1;
		local style=this.Styles[::DynamicCompanyProfile.Living.mix(L.Seed,person,13)%3];
		local prevId=previous==null ? null : previous.PersonUID,prevName=previous==null ? null : previous.Name;
		v.Captain=this.blank(person,name,style,day,provenance,strength,nativeStrength);
		v.Cohort=null;
		this.push(v,this.entry("appointment",day,provenance,person,name,prevId,prevName,null,result));
		this.project(data,v);return true;
	},
	lose=function(data,v,day,result,provenance) {
		local cap=v.Captain;if(cap==null || cap.Status!="present")return false;
		if(["dead","escaped","unknown"].find(result)==null || this.Provenance.find(provenance)==null)return false;
		::DynamicCompanyProfile.Core.integer(day,cap.Day,data.Day);
		cap.Status=result;this.clearBinding(cap);cap.Script="";
		this.push(v,this.entry("loss",day,provenance,cap.PersonUID,cap.Name,null,null,null,result));
		this.project(data,v);return true;
	},
	succeed=function(data,v,day,provenance) {
		local cap=v.Captain;if(cap==null || (cap.Status!="dead" && cap.Status!="escaped") || v.Humans<=0)return false;
		local cohort=v.Cohort,strength=20;
		if(cohort!=null && cohort.len()==v.Humans)strength=cohort[0];
		else if(v.HumanMilli<v.Humans*20000)return false;
		local previous=this.publicCaptain(cap);
		if(!this.appoint(data,v,day,provenance,"succeeded",previous,strength))return false;
		if(cohort!=null){v.Cohort=cohort;v.Captain.CohortAt=0;}
		this.project(data,v);return true;
	},
	drawCohort=function(v, cap, cohort, slot, before, after, loss, draw, present, P) {
			local capKnown=present && slot>=0 && slot<before && cohort[slot]==cap.Strength && P.native(cap.Strength)==cap.NativeStrength;
			local removed={},start=draw==null ? 0 : draw%before;
			for(local n=0;n<before && removed.len()<loss;n++) {
				local at=(start+n)%before;
				if(draw==null && capKnown && at==slot && after>0)continue;
				removed[at]<-true;
			}
			local survivors=[],milli=0,nextSlot=-1;
			foreach(i,strength in cohort)if(!(i in removed)){if(i==slot)nextSlot=survivors.len();survivors.push(strength);milli+=strength*1000;}
			local capLost=capKnown && slot in removed;
			v.Humans=after;v.HumanMilli=milli;v.Cohort=survivors;
			if(present)cap.CohortAt=nextSlot;
		
		return [capKnown,capLost];
	},
	drawReserve=function(v, cap, before, after, loss, draw, present, L, P) {
			local capLost=false;
			local value=present ? P.nativeValue(cap.NativeStrength) : null,capMilli=value==null ? 0 : ::DynamicCompanyProfile.LivingRuntime.milli(value);
			local capKnown=present && capMilli>0 && capMilli<=v.HumanMilli;
			if(capKnown) {
				// The unexpanded cohort has one reserved captain and before-1
				// other men. Remove the chosen heads without averaging the known
				// captain's strength into somebody else's survivor.
				local start=draw==null ? 1 : draw%before;
				capLost=after==0 || (draw!=null && (before-start)%before<loss);
				local others=v.HumanMilli-capMilli;
				v.HumanMilli=capLost ? L.scaleCount(others,before-1,after) : capMilli+L.scaleCount(others,before-1,after-1);
			} else v.HumanMilli=L.scaleCount(v.HumanMilli,before,after);
			v.Humans=after;L.dropCohort(v);
		
		return [capKnown,capLost];
	},
	attrition=function(data,v,day,after,draw=null) {
		// This is the already resolved assignment casualty draw, not another
		// daily death roll. An unpaid departure preserves the captain while any
		// men remain. A reported assignment casualty may include that one man.
		local L=::DynamicCompanyProfile.Living,P=::DynamicCompanyProfile.CaptainRuntime;
		local before=v.Humans,loss=before-after;if(loss<=0)return;
		local cap=v.Captain,present=cap!=null && cap.Status=="present",cohort=v.Cohort;
		local known=cohort!=null && cohort.len()==before,slot=present ? cap.CohortAt : -1;
		local capLost=false,capKnown=false;
		if(known) {
			local sum=0;foreach(n in cohort)sum+=n*1000;
			known=sum==v.HumanMilli;
		}
		if(known) {
			local drawn=this.drawCohort(v,cap,cohort,slot,before,after,loss,draw,present,P);
			capKnown=drawn[0];capLost=drawn[1];
		} else {
			local drawn=this.drawReserve(v,cap,before,after,loss,draw,present,L,P);
			capKnown=drawn[0];capLost=drawn[1];
		}
		if(present && !capKnown)this.lose(data,v,day,"unknown","reported");
		else if(capLost && draw!=null)this.lose(data,v,day,"dead","reported");
		if(draw!=null && capLost && after>0)this.succeed(data,v,day,"reported");
		this.project(data,v);
	},
	noteWork=function(data,v,day) {
		local cap=v.Captain;if(cap==null || v.AssignKind=="")return;
		local result=v.AssignOutcome==1 ? "success" : "setback";
		local person=cap.Status=="present" ? cap.PersonUID : null,name=cap.Status=="present" ? cap.Name : null;
		this.push(v,this.entry("work",day,"reported",person,name,null,null,v.AssignKind,result));
		this.project(data,v);
	},
	noteRebuilding=function(data,v,day,provenance) {
		local cap=v.Captain,person=null,name=null;
		if(cap!=null && cap.Status=="present"){person=cap.PersonUID;name=cap.Name;}
		this.push(v,this.entry("rebuilding",day,provenance,person,name,null,null,null,"started"));
		this.project(data,v);
	},
	noteRecovery=function(data,v,day) {
		local cap=v.Captain,person=null,name=null;
		if(cap!=null && cap.Status=="present"){person=cap.PersonUID;name=cap.Name;}
		this.push(v,this.entry("recovery",day,"reported",person,name,null,null,null,"returned_to_work"));
		this.project(data,v);
	},
	noteEnded=function(data,v,day,disband,provenance="reported") {
		local cap=v.Captain;if(cap==null)return;
		if(cap.Status=="present")cap.Status=disband ? "departed" : "unknown";
		this.clearBinding(cap);
		this.push(v,this.entry("ended",day,provenance,cap.PersonUID,cap.Name,null,null,null,disband ? "disbanded" : "destroyed"));
		v.Cohort=null;this.project(data,v);
	},
	line=function(pool,salt) {return pool[(salt<0 ? -salt : salt)%pool.len()];},
	decorate=function(profile,row,charter) {
		local cap=row.Captain,intro=null,voice=null,lines=[];
		if(cap!=null) {
			if(cap.Status=="present") {
				voice=this.Voice[cap.Style][cap.PersonUID%3];
				if(cap.Provenance=="authored" && charter!=null && charter in this.Authored && this.Authored[charter].Name==cap.Name)intro=this.Authored[charter].Text;
				else if(row.Focus!=null && row.Focus in this.FocusIntro)intro=cap.Name+" leads them. "+this.FocusIntro[row.Focus];
			} else {
				intro="Last named captain: "+cap.Name+".";
				if(cap.Status=="unknown" || cap.Status=="escaped")intro+=" "+this.line(this.Links.unknown,cap.PersonUID);
			}
		}
		if(typeof row.History=="array") {
			local previousWork=0;
			foreach(i,entry in row.History) {
				local pool=null;
				if(entry.Kind=="recovery")pool=this.Links.recovery;
				else if(entry.Kind=="appointment")pool=this.Links.appointment;
				else if(entry.Kind=="work" && previousWork>0)pool=this.Links.work;
				else if(entry.Result=="unknown" || entry.Result=="escaped")pool=this.Links.unknown;
				if(entry.Kind=="work")previousWork++;
				lines.push({Day=entry.Day,Kind=entry.Kind,Result=entry.Result,Provenance=entry.Provenance,Name=entry.Name,PreviousName=entry.PreviousName,Work=entry.Work,Text=pool==null ? null : this.line(pool,entry.Day+i)});
			}
		}
		profile.CaptainIntro<-intro;profile.CaptainVoice<-voice;profile.HistoryLines<-lines;
	},
	detached=function(report,row) {
		local C=::DynamicCompanyProfile.Core,history=this.publicHistory(row.History);
		if(history==null)history=[];
		return {ReportID=report.ID,ReportDay=report.Day,CompanyUID=row.UID,Name=row.Name,Focus=row.Focus,Status=row.Status,FateDay=row.FateDay,
			Captain=C.copy(this.publicCaptain(row.Captain)),History=history};
	},
	validateEntry=function(row,earliest,latest) {
		local C=::DynamicCompanyProfile.Core;
		C.fields(row,["Kind","Day","Provenance","PersonUID","Name","PreviousPersonUID","PreviousName","Work","Result"]);
		if(this.Kinds.find(row.Kind)==null || this.Provenance.find(row.Provenance)==null)throw "DCP captain history kind";
		C.integer(row.Day,earliest,latest);
		if((row.PersonUID==null)!=(row.Name==null) || (row.PreviousPersonUID==null)!=(row.PreviousName==null))throw "DCP captain history name";
		if(row.PersonUID!=null){C.integer(row.PersonUID,1);C.text(row.Name,80);}
		if(row.PreviousPersonUID!=null){C.integer(row.PreviousPersonUID,1);C.text(row.PreviousName,80);}
		local results={appointment=["appointed","succeeded"],work=["success","setback"],loss=["dead","escaped","unknown"],rebuilding=["started"],recovery=["returned_to_work"],ended=["destroyed","disbanded"]};
		if(results[row.Kind].find(row.Result)==null)throw "DCP captain history result";
		if(row.Kind=="work")::DynamicCompanyProfile.LivingDefs.assignment(row.Work);
		else if(row.Work!=null)throw "DCP captain history work";
		if(row.Kind=="appointment" && row.PersonUID==null)throw "DCP captain appointment";
		if(row.Result=="succeeded" && row.PreviousPersonUID==null)throw "DCP captain succession";
	},
	validatePublished=function(captain,history,earliest,latest) {
		local C=::DynamicCompanyProfile.Core;
		if(typeof history!="array" || history.len()<1 || history.len()>6 || captain==null)throw "DCP captain publication";
		C.fields(captain,["PersonUID","Name","Style","Status","Day","Provenance"]);
		C.integer(captain.PersonUID,1);C.text(captain.Name,80);C.integer(captain.Day,earliest,latest);
		if(this.Styles.find(captain.Style)==null || this.Statuses.find(captain.Status)==null || this.Provenance.find(captain.Provenance)==null)throw "DCP captain publication";
		local prev=null;
		foreach(row in history){this.validateEntry(row,earliest,latest);if(prev!=null && row.Day<prev)throw "DCP captain history order";prev=row.Day;}
	},
	sameCaptain=function(a,b) {
		if((a==null)!=(b==null))return false;if(a==null)return true;
		foreach(k in ["PersonUID","Name","Style","Status","Day","Provenance"])if(a[k]!=b[k])return false;
		return true;
	},
	sameHistory=function(a,b) {
		if((a==null)!=(b==null))return false;if(a==null)return true;
		if(a.len()!=b.len())return false;
		foreach(i,row in a)foreach(k in ["Kind","Day","Provenance","PersonUID","Name","PreviousPersonUID","PreviousName","Work","Result"])if(row[k]!=b[i][k])return false;
		return true;
	},
	validatePrivate=function(data,v) {
		local C=::DynamicCompanyProfile.Core,cap=v.Captain;
		if(typeof v.History!="array")throw "DCP captain history";
		this.validatePublished(this.publicCaptain(cap),v.History,v.Founded,v.LastDay);
		C.fields(cap,["PersonUID","Name","Style","Status","Day","Provenance","Strength","NativeStrength","Index","LeaseGen","TroopID","Variant","TroopRow","TroopName","Script","CohortAt"]);
		C.integer(cap.Strength,0,400);
		local nativeStrength=::DynamicCompanyProfile.CaptainRuntime.nativeValue(cap.NativeStrength);
		if(nativeStrength==null || ::DynamicCompanyProfile.CaptainRuntime.units(nativeStrength)!=cap.Strength)throw "DCP captain native strength";C.integer(cap.Index,-1,31);C.integer(cap.LeaseGen,0,1000000);C.integer(cap.TroopID,0);C.integer(cap.Variant,0,255);C.integer(cap.TroopRow,0,2);C.integer(cap.CohortAt,-1,23);
		if(cap.TroopName!="")C.text(cap.TroopName,80);
		if(cap.Script!="" && ::DynamicCompanyProfile.CaptainRuntime.natural(cap.Script)==null)throw "DCP captain script";
		if(cap.CohortAt>=0 && (v.Cohort==null || cap.CohortAt>=v.Cohort.len() || v.Cohort[cap.CohortAt]!=cap.Strength))throw "DCP captain cohort slot";
		if(cap.Status=="departed" && v.Phase!=::DynamicCompanyProfile.Living.Disbanded)throw "DCP departed captain";
		if(cap.Status=="present" && (v.Humans==0 || v.Phase>=::DynamicCompanyProfile.Living.Destroyed || v.Phase==::DynamicCompanyProfile.Living.Unknown))throw "DCP present captain without a man";
		if(typeof v.Cohort=="array") {
			if(v.Cohort.len()!=v.Humans || v.Cohort.len()>24)throw "DCP cohort length";
			local sum=0;foreach(n in v.Cohort){C.integer(n,1,400);sum+=n;}
			if(sum*1000!=v.HumanMilli)throw "DCP cohort strength";
		} else if(v.Cohort!=null)throw "DCP cohort";
		local seen=cap.PersonUID;
		foreach(row in v.History) {
			if(row.PersonUID!=null && row.PersonUID>=data.Living.NextPerson)throw "DCP person identity";
			if(row.PreviousPersonUID!=null && row.PreviousPersonUID>=data.Living.NextPerson)throw "DCP person identity";
			if(row.PersonUID!=null && row.PersonUID>seen)seen=row.PersonUID;
		}
		if(cap.PersonUID>=data.Living.NextPerson)throw "DCP person identity";
	},
	validateLedger=function(data) {
		local owners={},names={},currentNames={},L=::DynamicCompanyProfile.Living;
		local person=function(uid,name,company) {
			if(uid==null)return;
			if(uid>=data.Living.NextPerson)throw "DCP unallocated captain person";
			local key=uid.tostring();
			if((key in owners && owners[key]!=company) || (key in names && names[key]!=name))throw "DCP conflicting captain person";
			owners[key]<-company;names[key]<-name;
		};
		local row=function(company,cap,history) {
			if(cap!=null)person(cap.PersonUID,cap.Name,company);
			if(history!=null)foreach(entry in history){person(entry.PersonUID,entry.Name,company);person(entry.PreviousPersonUID,entry.PreviousName,company);}
		};
		foreach(k,v in data.Living.Residents) {
			row(v.UID,v.Captain,v.History);
			if(v.Phase<L.Destroyed && v.Captain!=null && (v.Captain.Status=="present" || v.Captain.Status=="unknown")) {
				local name=L.nameKey(v.Captain.Name);if(name in currentNames)throw "DCP duplicate current captain name";currentNames[name]<-true;
			}
		}
		foreach(k,v in data.Companies.Records)row(v.UID,v.Captain,v.History);
		foreach(report in [data.Companies.Current,data.Companies.Previous])if(report!=null)foreach(v in report.Rows)row(v.UID,v.Captain,v.History);
	},
	validateContent=function() {
		local C=::DynamicCompanyProfile.Core,F=::DynamicCompanyProfile.LivingDefs,seen={};
		if(this.Names.len()<36 || this.Styles.len()!=3)throw "DCP captain content";
		foreach(name in this.Names){C.text(name,80);if(name in seen)throw "DCP captain name";seen[name]<-true;}
		foreach(k,row in this.Authored){if(this.Names.find(row.Name)==null)throw "DCP authored captain";C.text(row.Text,900);F.sober(row.Text);}
		foreach(k,line in this.FocusIntro){C.text(line,240);F.sober(line);}
		foreach(k,lines in this.Voice){if(lines.len()!=3)throw "DCP captain voice";foreach(line in lines){C.text(line,160);F.sober(line);}}
		local n=0;foreach(k,lines in this.Links){if(lines.len()!=3)throw "DCP captain links";n+=lines.len();foreach(line in lines){C.text(line,240);F.sober(line);}}
		if(n!=12)throw "DCP captain links";
		if(this.adjust(0,5,4)!=0 || this.adjust(1,3,4)!=1 || this.adjust(10,5,4)!=13 || this.adjust(10,3,4)!=8)throw "DCP captain weight rounding";
	}
};
D.Captains.validateContent();
