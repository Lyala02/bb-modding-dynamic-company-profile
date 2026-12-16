// Offscreen resident pool. No world actors, no global RNG and no second copy of a company.
local D=::DynamicCompanyProfile;
D.Living <- {
	Catchup=96, TreasuryCap=20000, XpCap=100000, EnvelopeCap=330, PayPercent=185,
	Working=0, Road=1, Rebuilding=2, Physical=3, Unknown=4, Destroyed=5, Disbanded=6,
	fresh=function(day,seed) {
		local C=::DynamicCompanyProfile.Core;C.integer(day,1);C.integer(seed,1,65520);
		local slots=[],free=[];for(local i=0;i<15;i++){slots.push(0);free.push(null);}
		return {Schema=1,Opened=false,Seed=seed,Cursor=day,BirthSeq=0,LastBirth=null,VacancySince=null,Ended=[],Slots=slots,SlotFree=free,NextPerson=1,Residents={}};
	},
	mix=function(a,b,c) {
		local x=(a%65521)*10007+(b%65521)*101+(c%65521)*17+1;
		return x<=0 ? 1 : x;
	},
	root=function(data) {return data.Living;},
	resident=function(data,uid) {
		local key=uid.tostring();if(!(key in data.Living.Residents))return null;
		return data.Living.Residents[key];
	},
	activeCount=function(data) {local n=0;foreach(uid in data.Living.Slots)if(uid!=0)n++;return n;},
	envelope=function(day) {return ::Math.min(this.EnvelopeCap,150+day);},
	maxHeads=function(v) {
		if(v.Charter=="")return v.Focus=="beast_slayers" ? 10 : 10;
		return ::DynamicCompanyProfile.Rivals.design(v.Charter).Humans;
	},
	maxDogs=function(v) {
		if(v.Charter!="")return ::DynamicCompanyProfile.Rivals.design(v.Charter).Dogs;
		return ::DynamicCompanyProfile.LivingDefs.focus(v.Focus).Roles.dog>0 ? 2 : 0;
	},
	standing=function(v) {
		if(v.Phase==this.Destroyed)return "Destroyed";
		if(v.Phase==this.Disbanded)return "Disbanded";
		if(v.Phase==this.Unknown)return "No word since";
		if(v.Phase==this.Physical)return "Reported in service";
		if(v.Phase==this.Rebuilding)return "Reported short of men";
		if(v.Phase==this.Road)return "Reported on the road";
		return "Reported at work";
	},
	note=function(v) {
		local F=::DynamicCompanyProfile.LivingDefs;
		if(v.NoteKind==3)return F.terminal(v.NoteIndex).Text;
		if(v.NoteKind==0 || v.NoteWork=="")return null;
		local lines=v.NoteKind==2 ? F.assignment(v.NoteWork).Setback : F.assignment(v.NoteWork).Success;
		return lines[v.NoteIndex];
	},
	news=function(v) {return v.NoteKind==0 ? null : {Kind=v.NoteKind,Index=v.NoteIndex,Work=v.NoteWork,Day=v.NoteDay};},
	nameKey=function(name) {
		local out="",space=false;foreach(ch in name.tolower()) {
			if(ch==32 || ch==9){if(out.len()>0)space=true;continue;}
			if(space){out+=" ";space=false;}
			out+=format("%c",ch);
		}
		return out;
	},
	usedNames=function(data) {
		local used={};foreach(name in ::DynamicCompanyProfile.LivingDefs.Reserved)used[this.nameKey(name)]<-true;
		foreach(k,v in data.Living.Residents)used[this.nameKey(v.Name)]<-true;
		foreach(k,r in data.Companies.Records)if(r.Name!="")used[this.nameKey(r.Name)]<-true;
		try {if("World" in getroottable() && "Assets" in ::World)used[this.nameKey(::World.Assets.getName())]<-true;}catch(e){}
		try {foreach(raw in ::World.EntityManager.getMercenaries()){local p=::DynamicCompanyProfile.Runtime.unwrap(raw);if(p!=null && p.isAlive())used[this.nameKey(p.getName())]<-true;}}catch(e){}
		return used;
	},
	banners=function() {
		if("Const" in getroottable() && "PlayerBanners" in ::Const && typeof ::Const.PlayerBanners=="array" && ::Const.PlayerBanners.len()>0)return ::Const.PlayerBanners;
		local out=[];for(local i=1;i<=16;i++)out.push("banner_"+(i<10 ? "0"+i : i.tostring()));return out;
	},
	playerBanner=function() {try {if("World" in getroottable() && "Assets" in ::World)return ::World.Assets.getBanner();}catch(e){}return "";},
	pickName=function(data,serial) {
		local F=::DynamicCompanyProfile.LivingDefs,used=this.usedNames(data);
		for(local attempt=0;attempt<24;attempt++) {
			local name=F.nameAt(this.mix(data.Living.Seed,serial,attempt)%96);
			if(name!=null && !(this.nameKey(name) in used))return name;
		}
		return null;
	},
	pickBanner=function(data,serial) {
		local list=this.banners(),player=this.playerBanner(),counts={};
		foreach(k,v in data.Living.Residents)if(v.Banner!="")counts[v.Banner]<-(v.Banner in counts ? counts[v.Banner] : 0)+1;
		local unused=[];foreach(b in list)if(b!=player && !(b in counts))unused.push(b);
		if(unused.len()>0)return unused[this.mix(data.Living.Seed,serial,3)%unused.len()];
		local best=null,n=null;
		foreach(b in list)if(b!=player) {local c=b in counts ? counts[b] : 0;if(n==null || c<n){best=b;n=c;}}
		return best;
	},
	blankAssign=function(v) {
		v.AssignKind <- "";v.AssignSeq <- 0;v.AssignStart <- 0;v.AssignDue <- 0;v.AssignFrom <- 0;v.AssignTo <- 0;
		v.AssignSettled <- false;v.AssignOutcome <- 0;v.AssignDraw <- -1;
	},
	create=function(data,slot,day,focus,charter,name,banner) {
		local C=::DynamicCompanyProfile.Core,K=::DynamicCompanyProfile.Companies,F=::DynamicCompanyProfile.LivingDefs;
		C.integer(day,data.Founded,C.Max-20000);
		F.focus(focus);if(name==null || banner==null || banner=="")return null;
		local uid=K.register(data.Companies,"dcp_living","addon",0,name,banner,day,1000,charter=="" ? null : charter);
		if(uid==null)return null;
		local dogs=charter!="" ? (charter=="cinder_hounds" ? 1 : 0) : F.focus(focus).Roles.dog>0 ? 1 : 0;
		local v={UID=uid,Slot=slot,Charter=charter,Name=name,Banner=banner,Focus=focus,Founded=day,
			Eligible=charter=="" ? 0 : ::DynamicCompanyProfile.Rivals.design(charter).Day,
			Phase=this.Working,Treasury=800+(this.mix(data.Living.Seed,uid,5)%400),XP=0,Tier=0,
			Humans=6,Dogs=dogs,HumanMilli=120000,DogMilli=dogs*5000,Broke=0,Cohort=null,Captain=null,History=[],
			LastPlace=0,LeaseGen=0,PartyID=0,LeaseSince=null,LastRepresented=null,
			FateDay=null,Cause=0,LastDay=day,RebuildUntil=null,NoteKind=0,NoteIndex=0,NoteWork="",NoteDay=null,Loot=null};
		this.blankAssign(v);
		data.Living.Slots[slot]=uid;data.Living.Residents[uid.tostring()]<-v;
		if(!::DynamicCompanyProfile.Captains.appoint(data,v,day,charter=="" ? "reported" : "authored","appointed",null,20)){this.undoCreate(data,uid);return null;}
		local r=data.Companies.Records[uid.tostring()];r.Focus=focus;r.Standing=this.standing(v);
		if(charter!="") {
			local c=data.Rivals.Charters[charter];
			c.State="rostered";c.UID=uid;c.NativeID=null;c.Banner=banner;c.Spawned=day;c.Attempt=null;c.Recruited=null;
		}
		return v;
	},
	undoCreate=function(data,uid) {
		local key=uid.tostring(),v=this.resident(data,uid);
		if(v!=null) {
			if(v.Charter!="") {
				local c=data.Rivals.Charters[v.Charter];
				c.State=data.Options.Rivals ? "pending" : "disabled";c.UID=null;c.NativeID=null;c.Banner="";c.Spawned=null;c.Attempt=null;c.Recruited=null;c.FateDay=null;c.Credit=false;
			}
			if(data.Living.Slots[v.Slot]==uid)data.Living.Slots[v.Slot]=0;
			delete data.Living.Residents[key];
		}
		if(key in data.Companies.Records)delete data.Companies.Records[key];
		local drop=[];foreach(name,bound in data.Companies.Keys)if(bound==uid)drop.push(name);
		foreach(name in drop)delete data.Companies.Keys[name];
	},
	open=function(data) {
		local s=data.Living;if(s.Opened)return false;
		local serial=0,generated=0,made=[];
		if(data.Options.Rivals)foreach(i,def in ::DynamicCompanyProfile.Rivals.Designs) {
			serial++;
			local focus=::DynamicCompanyProfile.LivingDefs.Charters[def.Key];
			local banner=this.pickBanner(data,serial);
			local v=this.create(data,i,data.Day,focus,def.Key,def.Name,banner);
			if(v==null){foreach(uid in made)this.undoCreate(data,uid);return false;}
			made.push(v.UID);
		}
		for(local slot=0;slot<15 && generated<(data.Options.Rivals ? 11 : 15);slot++)if(s.Slots[slot]==0) {
			serial++;
			local focus=::DynamicCompanyProfile.LivingDefs.FocusOrder[this.mix(s.Seed,serial,1)%8];
			local name=this.pickName(data,serial),banner=this.pickBanner(data,serial);
			if(name==null || banner==null)break;
			local v=this.create(data,slot,data.Day,focus,"",name,banner);
			if(v==null)break;
			generated++;made.push(v.UID);
		}
		if(this.activeCount(data)!=15){foreach(uid in made)this.undoCreate(data,uid);return false;}
		s.Opened=true;s.Cursor=data.Day;s.LastBirth=data.Day;s.BirthSeq=generated;return true;
	},
	dropCohort=function(v) {v.Cohort=null;if(v.Captain!=null)v.Captain.CohortAt=-1;},
	scaleCount=function(total,before,after) {
		if(after<=0 || total<=0)return 0;
		if(before<=0 || after>=before)return total;
		local next=(total*after)/before;
		return next>0 ? next : after;
	},
	mirror=function(data,v,refreshScore=false) {
		local r=data.Companies.Records[v.UID.tostring()];
		r.Name=v.Name;r.Banner=v.Banner;r.Focus=v.Focus;r.Standing=this.standing(v);r.News=this.news(v);r.MissingDay=v.Phase==this.Unknown ? v.LastDay : null;
		r.NativeID=v.PartyID;
		::DynamicCompanyProfile.Captains.project(data,v);
		if(refreshScore && r.Status=="active" && v.LastDay>=r.Accounted) {
			r.Score=::Math.min(1000000,400+v.Humans*120+v.Tier*200);
			r.Accounted=v.LastDay;
		}
	},
	finish=function(data,v,day,disband,cause,provenance="reported") {
		local F=::DynamicCompanyProfile.LivingDefs;
		if(v.Phase>=this.Destroyed)return false;
		::DynamicCompanyProfile.Core.integer(day,data.Founded,data.Day);
		if(typeof disband!="bool" || F.terminal(cause).Disband!=disband)throw "DCP contradictory terminal cause";
		v.Phase=disband ? this.Disbanded : this.Destroyed;v.FateDay=day;v.Cause=cause;v.LastDay=day;
		v.Humans=0;v.Dogs=0;v.HumanMilli=0;v.DogMilli=0;v.PartyID=0;v.RebuildUntil=null;this.dropCohort(v);
		::DynamicCompanyProfile.Captains.noteEnded(data,v,day,disband,provenance);
		v.NoteKind=3;v.NoteIndex=cause;v.NoteWork="";v.NoteDay=day;this.blankAssign(v);v.AssignSettled=false;
		data.Living.Slots[v.Slot]=0;data.Living.SlotFree[v.Slot]=day;
		if(v.Charter!="" && data.Living.Ended.find(v.Charter)==null)data.Living.Ended.push(v.Charter);
		local key=v.UID.tostring(),r=data.Companies.Records[key],closeDay=r!=null && r.Accounted>day ? r.Accounted : day;
		::DynamicCompanyProfile.Companies.close(data.Companies,v.UID,closeDay,!disband,false,disband);
		if(key in data.Companies.Records) {
			r=data.Companies.Records[key];
			r.NativeID=0;r.Focus=v.Focus;r.Standing=this.standing(v);
			r.FateDay=day;r.News=this.news(v);r.MissingDay=null;
			::DynamicCompanyProfile.Captains.project(data,v);
		}
		if(v.Charter!="") {
			local c=data.Rivals.Charters[v.Charter];c.State="destroyed";c.FateDay=day;c.NativeID=null;c.Credit=false;
		}
		F.terminal(cause);
		// Native loss callbacks can finish outside the calendar tick. Pruning
		// their archive must leave no resident whose registry row was removed.
		this.dropMissing(data);
	},
	charge=function(data,v,day) {
		if(v.Phase>=this.Destroyed)return;
		local rate=v.Humans*(5+v.Tier*2)+v.Dogs*2;
		if(v.Treasury>=rate){v.Treasury-=rate;if(v.Treasury>0)v.Broke=0;}
		else {
			v.Treasury=0;v.Broke++;
			if(v.Humans>0)::DynamicCompanyProfile.Captains.attrition(data,v,day,v.Humans-1);
			if(v.Humans==0)this.finish(data,v,day,true,4);
			else if(v.Broke>=7 && v.Humans<=2)this.finish(data,v,day,true,11);
		}
	},
	nearest=function(places,origin,roll) {
		if(places==null || places.len()==0 || origin==0)return origin;
		local here=null;foreach(p in places)if(p.ID==origin)here=p;
		if(here==null)return origin;
		local ranked=[];
		foreach(p in places)if(p.ID!=origin) {
			local dx=p.X-here.X,dy=p.Y-here.Y;ranked.push({ID=p.ID,D=dx*dx+dy*dy});
		}
		if(ranked.len()==0)return origin;
		ranked.sort(function(a,b){return a.D!=b.D ? a.D-b.D : a.ID-b.ID;});
		local n=::Math.min(3,ranked.len());
		return ranked[roll%n].ID;
	},
	startAssign=function(data,v,day,places) {
		local F=::DynamicCompanyProfile.LivingDefs;
		::DynamicCompanyProfile.Core.integer(day,data.Founded,::DynamicCompanyProfile.Core.Max-20000);
		if(v.LastPlace==0 && places!=null && places.len()>0)v.LastPlace=places[this.mix(data.Living.Seed,v.UID,0)%places.len()].ID;
		local kind=::DynamicCompanyProfile.Captains.chooseAssignment(data,v);
		if(v.Phase==this.Rebuilding)kind="watch";
		local def=F.assignment(kind);
		v.AssignKind=kind;v.AssignSeq=v.AssignSeq+1;v.AssignStart=day;v.AssignDue=day+def.Days-1;
		v.AssignFrom=v.LastPlace;v.AssignSettled=false;v.AssignOutcome=0;v.AssignDraw=-1;
		v.AssignTo=def.Local || places==null ? v.LastPlace : this.nearest(places,v.LastPlace,this.mix(data.Living.Seed,v.UID,v.AssignSeq)%97);
		if(v.AssignTo!=v.AssignFrom && places!=null) {
			local origin=null,destination=null;foreach(p in places){if(p.ID==v.AssignFrom)origin=p;if(p.ID==v.AssignTo)destination=p;}
			if(origin!=null && destination!=null) {
				local dx=origin.X-destination.X,dy=origin.Y-destination.Y;if(dx<0)dx=-dx;if(dy<0)dy=-dy;
				v.AssignDue+=::Math.max(1,(dx+dy+5)/6);
			}
		}
		v.Phase=def.Local ? this.Working : this.Road;
	},
	resolve=function(data,v,day) {
		if(v.AssignSettled || v.AssignKind=="" || v.Phase>=this.Destroyed)return;
		local F=::DynamicCompanyProfile.LivingDefs,def=F.assignment(v.AssignKind),focus=F.focus(v.Focus);
		local duration=v.AssignDue-v.AssignStart+1;
		::DynamicCompanyProfile.Core.integer(duration,def.Days,20000);
		// Employers budget the whole declared itinerary. Multiply the bounded
		// base first so this remains signed32-safe even at the duration limit.
		local budget=((def.Pay*this.PayPercent)/100)*duration/def.Days;
		local draw=this.mix(data.Living.Seed,v.UID,v.AssignSeq*17+3)%100;
		local danger=def.Danger+(v.AssignKind==focus.Preferred ? focus.Risk : 0);
		if(v.Treasury<v.Humans*(5+v.Tier*2)*def.Days)danger+=12;
		if(v.Humans<5)danger+=10;
		danger=::Math.max(5,::Math.min(80,danger-v.Tier*4));
		local before=v.Humans,heavy=draw<danger/3,light=!heavy && draw<danger;
		v.AssignDraw=draw;v.AssignSettled=true;v.AssignOutcome=heavy || light ? 2 : 1;
		v.NoteKind=v.AssignOutcome;v.NoteIndex=draw%3;v.NoteWork=v.AssignKind;v.NoteDay=day;
		::DynamicCompanyProfile.Captains.noteWork(data,v,day);
		local loss=heavy ? ::Math.max(2,before/2) : light ? 1 : 0;
		if(loss>0)::DynamicCompanyProfile.Captains.attrition(data,v,day,::Math.max(0,before-loss),draw);
		if(heavy && v.Dogs>0){local dogsBefore=v.Dogs;v.Dogs--;v.DogMilli=this.scaleCount(v.DogMilli,dogsBefore,v.Dogs);}
		local pay=v.AssignOutcome==1 ? budget : light ? budget/2 : 0;
		v.Treasury=::Math.min(this.TreasuryCap,v.Treasury+pay);
		v.XP=::Math.min(this.XpCap,v.XP+(v.AssignOutcome==1 ? 8 : 4));
		if(v.Humans==0) {
			local cause=v.AssignKind=="watch" ? 7 : v.AssignKind=="escort" ? 10 : v.AssignKind=="patrol" ? 6 : v.AssignKind=="beast" ? 2 : v.AssignKind=="undead" ? 9 : v.AssignKind=="siege" ? 5 : 1;
			this.finish(data,v,day,false,cause);return;
		}
		this.spend(v,day);
		::DynamicCompanyProfile.Captains.succeed(data,v,day,"reported");
		if(v.Phase>=this.Destroyed)return;
		if(heavy || v.Humans*2<=before){v.Phase=this.Rebuilding;v.RebuildUntil=day+7;::DynamicCompanyProfile.Captains.noteRebuilding(data,v,day,"reported");}
		else {v.Phase=this.Working;if(v.AssignTo!=0)v.LastPlace=v.AssignTo;}
		this.mirror(data,v,true);
	},
	spend=function(v,day) {
		local payroll=(v.Humans*(5+v.Tier*2)+v.Dogs*2)*7,cost=200+v.Tier*80,hired=0;
		// Fractional native attrition is paid back slowly in supplies/equipment,
		// never rounded up for free when a new physical slot becomes available.
		local humans=v.Humans,milli=v.HumanMilli,dogs=v.Dogs,dogMilli=v.DogMilli,tier=v.Tier;
		local gap=::Math.max(0,v.Humans*20000-v.HumanMilli),restore=::Math.min(20000,gap),repair=((restore+999)/1000)*5;
		if(restore>0 && v.Treasury-repair>=payroll){v.Treasury-=repair;v.HumanMilli+=restore;}
		gap=::Math.max(0,v.Dogs*5000-v.DogMilli);restore=::Math.min(5000,gap);repair=((restore+999)/1000)*5;
		if(restore>0 && v.Treasury-repair>=payroll){v.Treasury-=repair;v.DogMilli+=restore;}
		local room=this.envelope(day)*1000-v.HumanMilli-v.DogMilli;
		while(hired<1 && v.Humans<this.maxHeads(v) && v.Treasury-cost>=payroll && room>=20000) {
			v.Humans++;v.HumanMilli+=20000;v.Treasury-=cost;room-=20000;hired++;
		}
		if(v.Dogs<this.maxDogs(v) && v.Treasury-80>=payroll && room>=5000){v.Dogs++;v.DogMilli+=5000;v.Treasury-=80;}
		local next=v.Tier==0 ? 80 : v.Tier==1 ? 220 : 999999,upgrade=v.Tier==0 ? 2500 : 5000;
		local improvement=::Math.min(v.Humans*15000,::Math.max(0,this.envelope(day)*1000-v.HumanMilli-v.DogMilli));
		// A company's tier permits mixed equipment. It never requires every man
		// to upgrade together, nor promises a full elite roster inside one slot.
		local useful=improvement>=15000 || (v.Tier==1 && v.HumanMilli>=v.Humans*20000+30000);
		if(v.Tier<2 && v.XP>=next && v.Treasury-upgrade>=payroll && useful){v.Treasury-=upgrade;v.HumanMilli+=improvement;v.Tier++;}
		if(v.Humans!=humans || v.HumanMilli!=milli)this.dropCohort(v);
	},
	step=function(data,v,day,places) {
		if(v.Phase>=this.Destroyed)return;
		if(v.Phase==this.Unknown){this.mirror(data,v);return;}
		v.LastDay=day;
		if(v.Phase==this.Physical) {
			// Native troops own losses. The wallet still pays, and nobody is deleted from it here.
			local rate=v.Humans*(5+v.Tier*2)+v.Dogs*2;
			if(v.Treasury>=rate)v.Treasury-=rate;else {v.Treasury=0;v.Broke=::Math.min(30,v.Broke+1);}
			this.mirror(data,v);return;
		}
		if(v.Phase==this.Rebuilding && v.RebuildUntil!=null && day<v.RebuildUntil){this.charge(data,v,day);return;}
		if(v.Phase==this.Rebuilding){v.Phase=this.Working;::DynamicCompanyProfile.Captains.noteRecovery(data,v,day);}
		if(v.AssignKind=="" || (v.AssignSettled && day>v.AssignDue))this.startAssign(data,v,day,places);
		if(v.Phase>=this.Destroyed)return;
		this.charge(data,v,day);
		if(v.Phase<this.Destroyed && v.AssignKind!="" && !v.AssignSettled && day>=v.AssignDue)this.resolve(data,v,day);
		if(v.Phase<this.Destroyed)this.mirror(data,v);
	},
	birth=function(data,day) {
		::DynamicCompanyProfile.Core.integer(day,data.Founded,::DynamicCompanyProfile.Core.Max-20000);
		local s=data.Living,slot=null,since=null;
		for(local i=0;i<15;i++)if(s.Slots[i]==0 && s.SlotFree[i]!=null && (since==null || s.SlotFree[i]<since)){slot=i;since=s.SlotFree[i];}
		s.VacancySince=since;if(slot==null || day<since+7 || (s.LastBirth!=null && day<s.LastBirth+14))return false;
		if(data.Living.Ended.len()>4)return false;
		local serial=s.BirthSeq+1,focus=::DynamicCompanyProfile.LivingDefs.FocusOrder[this.mix(s.Seed,serial,9)%8];
		local name=this.pickName(data,serial),banner=this.pickBanner(data,serial);
		if(name==null || banner==null)return false;
		if(this.create(data,slot,day,focus,"",name,banner)==null)return false;
		s.SlotFree[slot]=null;s.LastBirth=day;s.BirthSeq=serial;return true;
	},
	tick=function(data,day,places=null) {
		local C=::DynamicCompanyProfile.Core,s=data.Living;
		if(!s.Opened)return false;
		C.integer(day,s.Cursor,C.Max-20000);if(day==s.Cursor)return false;
		local steps=0;
		while(s.Cursor<day && steps<this.Catchup) {
			local next=s.Cursor+1;
			// Writers resolve events on this chronological day. Preserve a later
			// engine observation while admitting today's terminal facts first.
			if(next>data.Day)data.Day=next;
			for(local i=0;i<15;i++)if(s.Slots[i]!=0)this.step(data,this.resident(data,s.Slots[i]),next,places);
			if(s.Cursor==next-1)this.birth(data,next);
			s.Cursor=next;steps++;
		}
		this.dropMissing(data);return steps>0;
	},
	dropMissing=function(data) {
		local remove=[];
		foreach(k,v in data.Living.Residents)if(!(k in data.Companies.Records))remove.push(k);
		foreach(k in remove) {
			local v=data.Living.Residents[k];
			if(data.Living.Slots[v.Slot]==v.UID) {
				data.Living.Slots[v.Slot]=0;
				if(data.Living.SlotFree[v.Slot]==null)data.Living.SlotFree[v.Slot]=v.LastDay;
			}
			delete data.Living.Residents[k];
		}
	},
	canRepresent=function(data,v,day,place) {
		if(!data.Living.Opened || v==null || v.PartyID!=0 || v.Phase==this.Physical || v.Phase>=this.Unknown)return false;
		if(v.Charter!="" && (day<v.Eligible || data.Living.Ended.find(v.Charter)!=null))return false;
		if(v.LastPlace!=0 && place!=0 && v.LastPlace!=place)return false;
		if(v.Phase==this.Road || (v.Phase==this.Rebuilding && v.RebuildUntil!=null && day<v.RebuildUntil))return false;
		return true;
	},
	choose=function(data,day,place) {
		local best=null,score=-1;
		foreach(k,v in data.Living.Residents)if(this.canRepresent(data,v,day,place)) {
			local waited=day-(v.LastRepresented==null ? v.Founded : v.LastRepresented);
			if(waited>score || (waited==score && (best==null || v.Slot<best.Slot))){best=v;score=waited;}
		}
		return best==null ? null : best.UID;
	},
	adoptRoster=function(data,uid,humans,dogs,humanMilli,dogMilli) {
		local C=::DynamicCompanyProfile.Core,v=this.resident(data,uid);
		if(v==null || v.Phase==this.Physical || v.PartyID!=0)return false;
		C.integer(humans,1,24);C.integer(dogs,0,4);C.integer(humanMilli,1,400000);C.integer(dogMilli,0,20000);
		// A quota birth offers a physical slot, never free replacements or healing.
		return v.Humans==humans && v.Dogs==dogs && v.HumanMilli==humanMilli && v.DogMilli==dogMilli;
	},
	beginLease=function(data,uid,partyID,day,place) {
		local C=::DynamicCompanyProfile.Core,v=this.resident(data,uid);
		C.integer(partyID,1);C.integer(place,0);C.integer(day,data.Founded,data.Day);
		if(!this.canRepresent(data,v,day,place) || v.LeaseGen>=1000000)return false;
		foreach(k,other in data.Living.Residents)if(other.UID!=uid && other.PartyID==partyID)return false;
		local recovering=v.Phase==this.Rebuilding;
		if(v.AssignKind!="" && !v.AssignSettled){v.AssignSettled=true;v.AssignOutcome=3;v.AssignDraw=-1;}
		v.Phase=this.Physical;v.PartyID=partyID;v.LeaseGen++;v.LeaseSince=day;v.LastRepresented=day;if(day>v.LastDay)v.LastDay=day;
		if(v.LastPlace==0 && place!=0)v.LastPlace=place;
		if(recovering)::DynamicCompanyProfile.Captains.noteRecovery(data,v,day);
		this.mirror(data,v,true);
		if(v.Charter!="") {
			local c=data.Rivals.Charters[v.Charter];c.State="live";c.NativeID=partyID;c.Banner=v.Banner;if(c.Attempt==null)c.Attempt=day;
		}
		return true;
	},
	endLease=function(data,uid,day,place) {
		local v=this.resident(data,uid);if(v==null || v.Phase!=this.Physical || v.PartyID==0 || v.LeaseSince==null)return false;
		::DynamicCompanyProfile.Core.integer(day,v.LeaseSince,::Math.min(data.Day,::DynamicCompanyProfile.Core.Max-7));
		if(day<v.LeaseSince+7)return false;
		v.Phase=v.Humans<4 ? this.Rebuilding : this.Working;if(v.Phase==this.Rebuilding)v.RebuildUntil=day+7;
		v.PartyID=0;if(place!=0)v.LastPlace=place;if(day>v.LastDay)v.LastDay=day;
		if(v.Captain!=null)::DynamicCompanyProfile.CaptainRuntime.clear(v);this.mirror(data,v,true);
		if(v.Charter!=""){local c=data.Rivals.Charters[v.Charter];c.State="rostered";c.NativeID=null;}
		return true;
	},
	releaseLease=function(data,uid) {
		local v=this.resident(data,uid);if(v==null || v.Phase!=this.Physical)return false;
		::DynamicCompanyProfile.Core.integer(v.LastDay,data.Founded,::DynamicCompanyProfile.Core.Max-7);
		v.Phase=v.Humans<4 ? this.Rebuilding : this.Working;if(v.Phase==this.Rebuilding && v.RebuildUntil==null)v.RebuildUntil=v.LastDay+7;
		v.PartyID=0;if(v.Captain!=null)::DynamicCompanyProfile.CaptainRuntime.clear(v);this.mirror(data,v,true);
		if(v.Charter!=""){local c=data.Rivals.Charters[v.Charter];c.State="rostered";c.NativeID=null;}
		return true;
	},
	revokeGrant=function(data,uid,humans,dogs) {
		local v=this.resident(data,uid);if(v==null)return false;
		if(humans>0 && v.Humans>0) {
			if(humans>v.Humans)humans=v.Humans;
			local before=v.Humans,cost=200+v.Tier*80;v.Humans-=humans;v.HumanMilli=this.scaleCount(v.HumanMilli,before,v.Humans);this.dropCohort(v);
			v.Treasury=::Math.min(this.TreasuryCap,v.Treasury+cost*humans);
		}
		if(dogs>0 && v.Dogs>0) {
			if(dogs>v.Dogs)dogs=v.Dogs;
			local before=v.Dogs;v.Dogs-=dogs;v.DogMilli=this.scaleCount(v.DogMilli,before,v.Dogs);
			v.Treasury=::Math.min(this.TreasuryCap,v.Treasury+80*dogs);
		}
		this.mirror(data,v,true);return true;
	},
	syncDown=function(data,uid,day,humans,dogs,humanMilli,dogMilli) {
		local C=::DynamicCompanyProfile.Core,v=this.resident(data,uid);if(v==null)return false;
		C.integer(humans,0,24);C.integer(dogs,0,4);C.integer(humanMilli,0,400000);C.integer(dogMilli,0,20000);C.integer(day,v.LastDay,data.Day);
		if(v.Phase!=this.Physical || (humans==0 && dogs==0) || humans>v.Humans || dogs>v.Dogs || humanMilli>v.HumanMilli || dogMilli>v.DogMilli)return false;
		local same=humans==v.Humans && dogs==v.Dogs && humanMilli==v.HumanMilli && dogMilli==v.DogMilli;
		v.Humans=humans;v.Dogs=dogs;v.HumanMilli=humans==0 ? 0 : humanMilli;v.DogMilli=dogs==0 ? 0 : dogMilli;
		if(!same)this.dropCohort(v);if(day>v.LastDay)v.LastDay=day;
		this.mirror(data,v,true);return true;
	},
	grant=function(data,uid,day,humans,dogs,humanMilli=null,dogMilli=null) {
		local C=::DynamicCompanyProfile.Core,v=this.resident(data,uid);if(v==null)return false;
		C.integer(humans,0,2);C.integer(dogs,0,1);C.integer(day,1,data.Day);if(day<v.LastDay)return false;
		if(humanMilli==null)humanMilli=humans*20000;if(dogMilli==null)dogMilli=dogs*5000;
		C.integer(humanMilli,humans==0 ? 0 : humans*20000,400000);C.integer(dogMilli,dogs==0 ? 0 : dogs*5000,20000);
		if((humans==0)!=(humanMilli==0) || (dogs==0)!=(dogMilli==0))return false;
		if(v.Phase!=this.Physical || (humans==0 && dogs==0))return false;
		local payroll=(v.Humans*(5+v.Tier*2)+v.Dogs*2)*7,room=this.envelope(day)*1000-v.HumanMilli-v.DogMilli,cost=200+v.Tier*80;
		if(humans>0 && v.Humans+humans>this.maxHeads(v))return false;
		if(dogs>0 && v.Dogs+dogs>this.maxDogs(v))return false;
		if(v.Treasury-cost*humans-80*dogs<payroll || room<humanMilli+dogMilli)return false;
		v.Humans+=humans;v.HumanMilli+=humanMilli;v.Dogs+=dogs;v.DogMilli+=dogMilli;this.dropCohort(v);
		v.Treasury-=cost*humans+80*dogs;v.LastDay=day;this.mirror(data,v,true);return true;
	},
	unbind=function(data,v) {
		if(v.Charter=="")return;
		local c=data.Rivals.Charters[v.Charter];c.State="rostered";c.NativeID=null;
	},
	applyProof=function(data,uid,day,kind,survivors,exactHuman=null) {
		local v=this.resident(data,uid);
		::DynamicCompanyProfile.Core.integer(survivors,0,24);::DynamicCompanyProfile.Core.integer(day,1,::Math.min(data.Day,::DynamicCompanyProfile.Core.Max-7));
		if(["annihilated","retreated","unknown"].find(kind)==null)throw "DCP unknown company proof";
		if(v==null || v.Phase!=this.Physical)return "refused";
		if(kind=="retreated" && exactHuman!=null && (typeof exactHuman!="integer" || exactHuman<=0 || exactHuman>v.HumanMilli))kind="unknown";
		if(kind=="unknown" || (kind=="retreated" && (survivors<=0 || survivors>v.Humans)) || (kind=="annihilated" && survivors>0)) {
			v.Phase=this.Unknown;v.PartyID=0;if(day>v.LastDay)v.LastDay=day;this.dropCohort(v);
			::DynamicCompanyProfile.Captains.lose(data,v,day,"unknown","observed");this.mirror(data,v);this.unbind(data,v);return "unknown";
		}
		if(kind=="annihilated"){v.Humans=0;v.Dogs=0;v.HumanMilli=0;v.DogMilli=0;this.dropCohort(v);this.finish(data,v,day,false,1,"observed");return "destroyed";}
		local before=v.Humans;
		if(exactHuman!=null)v.HumanMilli=exactHuman;else v.HumanMilli=this.scaleCount(v.HumanMilli,before,survivors);
		v.Humans=survivors;this.dropCohort(v);
		// The emptied physical party's native loot is lost there. A later slot
		// must not duplicate money or supplies already dropped in that battle.
		v.Loot={Money=0,ArmorParts=0,Medicine=0,Ammo=0,Inventory=[]};
		v.Phase=this.Rebuilding;v.RebuildUntil=day+7;v.PartyID=0;if(day>v.LastDay)v.LastDay=day;this.mirror(data,v,true);this.unbind(data,v);
		return "rebuilding";
	},
	markUnknown=function(data,uid,day) {
		local v=this.resident(data,uid);if(v==null || v.Phase>=this.Destroyed)return false;
		::DynamicCompanyProfile.Core.integer(day,v.LastDay,data.Day);
		v.Phase=this.Unknown;v.PartyID=0;v.LastDay=day;this.dropCohort(v);
		::DynamicCompanyProfile.Captains.lose(data,v,day,"unknown","reported");this.mirror(data,v);this.unbind(data,v);return true;
	},
	profiles=function(data,rows) {
		local out=[],D=::DynamicCompanyProfile,C=D.Core,F=D.LivingDefs;
		foreach(row in rows)if(row.Owner=="dcp_living") {
			// Published rows own news. Current private work may have advanced beyond this report.
			local charter=null;
			foreach(key,saved in data.Rivals.Charters)if(saved.UID==row.UID){charter=key;break;}
			local profile;
			if(charter!=null) {profile=C.copy(D.Rivals.Profiles[charter]);profile.Charter<-charter;}
			else {
				if(row.Focus==null)continue;
				local focus=F.focus(row.Focus);
				profile={Background=focus.Charter,Doctrine=focus.Practice,Practice=focus.Report[row.UID%focus.Report.len()]};
			}
			profile.UID<-row.UID;profile.News<-null;profile.NewsDay<-null;
			::DynamicCompanyProfile.Captains.decorate(profile,row,charter);
			if(row.News!=null) {
				local news=row.News;
				profile.News=news.Kind==3 ? F.terminal(news.Index).Text : news.Kind==2 ? F.assignment(news.Work).Setback[news.Index] : F.assignment(news.Work).Success[news.Index];
				profile.NewsDay=news.Day;
			}
			out.push(profile);
		}
		return out;
	},
	validateNews=function(C, F, v) {
			if(v.NoteKind==0){if(v.NoteDay!=null || v.NoteWork!="" || v.NoteIndex!=0)throw "DCP empty company news";}
			else {
				C.integer(v.NoteDay,v.Founded,v.LastDay);
				if(v.NoteKind==3){if(v.NoteWork!="" || F.terminal(v.NoteIndex).Disband!=(v.Phase==this.Disbanded))throw "DCP terminal company news";}
				else {F.assignment(v.NoteWork);C.integer(v.NoteIndex,0,2);}
			}
	},
	validateAssignment=function(C, F, v) {
			if(v.AssignKind==""){if(v.AssignSettled || v.AssignOutcome!=0 || v.AssignDraw!=-1 || v.AssignSeq<0)throw "DCP empty assignment";}
			else {
				local work=F.assignment(v.AssignKind);
				C.integer(v.AssignSeq,1);
				C.integer(v.AssignStart,v.Founded,v.LastDay);
				C.integer(v.AssignDue,v.AssignStart,C.Max);
				C.integer(v.AssignDue-v.AssignStart+1,work.Days,20000);
				C.integer(v.AssignFrom,0);C.integer(v.AssignTo,0);C.integer(v.AssignOutcome,0,3);
				if(!v.AssignSettled && (v.AssignOutcome!=0 || v.AssignDraw!=-1))throw "DCP unsettled assignment draw";
				if(v.AssignSettled && v.AssignOutcome==3 && v.AssignDraw!=-1)throw "DCP cancelled assignment draw";
				if(v.AssignSettled && v.AssignOutcome!=3)C.integer(v.AssignDraw,0,99);
			}
	},
	validateLease=function(v, s, parties) {
			if((v.Phase==this.Physical)!=(v.PartyID>0) && v.Phase!=this.Unknown)throw "DCP living lease phase";
			if(v.Phase==this.Physical) {
				if(v.LeaseGen==0 || v.LeaseSince==null || (v.Humans==0 && v.Dogs==0) || v.PartyID.tostring() in parties)throw "DCP duplicate or empty living lease";
				parties[v.PartyID.tostring()]<-true;
			}
			if(v.Phase>=this.Destroyed && (v.PartyID!=0 || v.FateDay==null || v.Cause==0 || s.Slots[v.Slot]==v.UID))throw "DCP ended resident still seated";
	},
	validateRegistry=function(data, k, v) {
			if(!(k in data.Companies.Records))throw "DCP living registry missing";
			local r=data.Companies.Records[k];
			if(r.Owner!="dcp_living" || r.Kind!="addon" || r.Name!=v.Name || r.Banner!=v.Banner || r.Focus!=v.Focus)throw "DCP living registry mismatch";
			if(r.NativeID!=v.PartyID || r.Status!=(v.Phase==this.Destroyed ? "destroyed" : v.Phase==this.Disbanded ? "disbanded" : "active"))throw "DCP living registry authority";
			if(r.MissingDay!=(v.Phase==this.Unknown ? v.LastDay : null))throw "DCP living unknown-date mismatch";
			local news=this.news(v);
			if((r.News==null)!=(news==null))throw "DCP living registry news";
			if(news!=null)foreach(field in ["Kind","Index","Work","Day"])if(r.News[field]!=news[field])throw "DCP living registry news mismatch";
			::DynamicCompanyProfile.Captains.validatePrivate(data,v);
			if(!::DynamicCompanyProfile.Captains.sameCaptain(r.Captain,::DynamicCompanyProfile.Captains.publicCaptain(v.Captain)) || !::DynamicCompanyProfile.Captains.sameHistory(r.History,v.History))throw "DCP captain registry";
	},
	validate=function(data) {
		local C=::DynamicCompanyProfile.Core,F=::DynamicCompanyProfile.LivingDefs,s=data.Living;
		C.fields(s,["Schema","Opened","Seed","Cursor","BirthSeq","LastBirth","VacancySince","Ended","Slots","SlotFree","NextPerson","Residents"]);
		if(s.Schema!=1 || typeof s.Opened!="bool")throw "DCP unsupported living schema";
		C.integer(s.Seed,1,65520);C.integer(s.Cursor,data.Founded,data.Day);C.integer(s.BirthSeq,0,1000000);C.integer(s.NextPerson,1);
		if(s.LastBirth!=null)C.integer(s.LastBirth,data.Founded,data.Day);
		if(s.VacancySince!=null)C.integer(s.VacancySince,data.Founded,data.Day);
		if(typeof s.Ended!="array" || s.Ended.len()>4 || typeof s.Slots!="array" || s.Slots.len()!=15 || typeof s.SlotFree!="array" || s.SlotFree.len()!=15)throw "DCP living bounds";
		if(typeof s.Residents!="table" || s.Residents.len()>47)throw "DCP living archive bounds";
		foreach(key in s.Ended)if(!(key in F.Charters))throw "DCP ended charter identity";
		if(!s.Opened) {
			if(s.Residents.len()!=0 || s.BirthSeq!=0 || s.LastBirth!=null || s.VacancySince!=null || s.Ended.len()!=0)throw "DCP unopened living pool";
			foreach(uid in s.Slots)if(uid!=0)throw "DCP unopened living slot";
			foreach(free in s.SlotFree)if(free!=null)throw "DCP unopened vacancy";
			return s;
		}
		local seen={},parties={},ended={};foreach(charter in s.Ended){if(charter in ended)throw "DCP duplicate ended charter";ended[charter]<-true;}
		for(local i=0;i<15;i++) {
			local uid=s.Slots[i];C.integer(uid,0,data.Companies.NextUID);
			if(s.SlotFree[i]!=null)C.integer(s.SlotFree[i],data.Founded,data.Day);
			if(uid==0)continue;
			if(uid.tostring() in seen || s.SlotFree[i]!=null)throw "DCP living slot occupancy";
			seen[uid.tostring()]<-i;
		}
		foreach(k,v in s.Residents) {
			C.fields(v,["UID","Slot","Charter","Name","Banner","Focus","Founded","Eligible","Phase","Treasury","XP","Tier","Humans","Dogs","HumanMilli","DogMilli","Broke","Cohort","Captain","History","AssignKind","AssignSeq","AssignStart","AssignDue","AssignFrom","AssignTo","AssignSettled","AssignOutcome","AssignDraw","LastPlace","LeaseGen","PartyID","LeaseSince","LastRepresented","FateDay","Cause","LastDay","RebuildUntil","NoteKind","NoteIndex","NoteWork","NoteDay","Loot"]);
			C.integer(v.UID,2,data.Companies.NextUID);if(k!=v.UID.tostring())throw "DCP living identity";
			C.integer(v.Slot,0,14);C.text(v.Name,96);::DynamicCompanyProfile.Companies.banner(v.Banner);F.focus(v.Focus);
			C.integer(v.Founded,data.Founded,data.Day);C.integer(v.Eligible,0,100000);C.integer(v.Phase,0,6);
			C.integer(v.Treasury,0,this.TreasuryCap);C.integer(v.XP,0,this.XpCap);C.integer(v.Tier,0,2);
			if((v.Tier>=1 && v.XP<80) || (v.Tier==2 && v.XP<220))throw "DCP unearned company tier";
			C.integer(v.Humans,0,24);C.integer(v.Dogs,0,4);C.integer(v.HumanMilli,0,400000);C.integer(v.DogMilli,0,20000);C.integer(v.Broke,0,30);
			if((v.Humans==0)!=(v.HumanMilli==0) || (v.Dogs==0)!=(v.DogMilli==0))throw "DCP living strength without heads";
			C.integer(v.LastPlace,0);C.integer(v.LeaseGen,0,1000000);C.integer(v.PartyID,0);C.integer(v.LastDay,v.Founded,data.Day);C.integer(v.Cause,0,12);C.integer(v.NoteKind,0,3);C.integer(v.NoteIndex,0,12);
			this.validateNews(C, F, v);
			if(v.Loot!=null) {
				C.fields(v.Loot,["Money","ArmorParts","Medicine","Ammo","Inventory"]);
				foreach(field in ["Money","ArmorParts","Medicine","Ammo"])C.integer(v.Loot[field],0,20000);
				if(typeof v.Loot.Inventory!="array" || v.Loot.Inventory.len()>16)throw "DCP carried company inventory";
				foreach(path in v.Loot.Inventory){C.text(path,96);foreach(ch in path)if(!((ch>=97 && ch<=122)||(ch>=48 && ch<=57)||ch==95||ch==47))throw "DCP company inventory path";}
			}
			if(v.LeaseSince!=null)C.integer(v.LeaseSince,v.Founded,data.Day);
			if(v.LastRepresented!=null)C.integer(v.LastRepresented,v.Founded,data.Day);
			if(v.FateDay!=null)C.integer(v.FateDay,v.Founded,data.Day);
			if(v.RebuildUntil!=null)C.integer(v.RebuildUntil,v.Founded,C.Max);
			if(typeof v.AssignSettled!="bool")throw "DCP living assignment flag";
			if(v.Charter==""){if(v.Eligible!=0)throw "DCP generated eligibility";}
			else {
				if(!(v.Charter in F.Charters) || F.Charters[v.Charter]!=v.Focus || s.Ended.find(v.Charter)!=null && v.Phase<this.Destroyed)throw "DCP living charter";
				if(v.Eligible!=::DynamicCompanyProfile.Rivals.design(v.Charter).Day)throw "DCP charter eligibility";
			}
			this.validateAssignment(C, F, v);
			this.validateLease(v, s, parties);
			this.validateRegistry(data, k, v);
			if(v.Phase<this.Destroyed && !(k in seen))throw "DCP active resident without slot";
			if(k in seen && seen[k]!=v.Slot)throw "DCP living slot mismatch";
		}
		foreach(key,slot in seen)if(!(key in s.Residents))throw "DCP dangling living slot";
		::DynamicCompanyProfile.Captains.validateLedger(data);
		return s;
	}
};
