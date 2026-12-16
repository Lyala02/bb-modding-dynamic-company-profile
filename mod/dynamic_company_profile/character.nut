// Player-company traditions, one wage scar, family expertise and one recoverable fear.
local D=::DynamicCompanyProfile;
D.Character <- {
	Families=["orcs","undead","beasts"],
	fresh=function() {
		local recent={};
		foreach(name in this.Families)recent[name]<-[];
		return {Schema=1,Deaths=[],Quartermasters=null,Paychest=null,Blood=null,
			Orcs={Kills=0,Wins=0,Earned=null},Undead={Kills=0,Wins=0,Earned=null},Beasts={Kills=0,Wins=0,Earned=null},
			Fear=null,LastFear=null,ImmuneUntil=null,Recent=recent,LastBattle=0};
	},
	row=function(data,family) {
		if(this.Families.find(family)==null)throw "DCP unknown enemy family";
		return family=="orcs" ? data.Character.Orcs : family=="undead" ? data.Character.Undead : data.Character.Beasts;
	},
	companyDay=function(data,day) {return day-data.Founded+1;},
	deadline=function(day,days) {
		local C=::DynamicCompanyProfile.Core;C.integer(day,1,C.Max-days);return day+days;
	},
	fearActive=function(data) {
		local fear=data.Character.Fear;
		return fear!=null && data.Day<fear.Expiry && fear.Wins<2;
	},
	wagePercent=function(data) {
		local c=data.Character,n=(c.Paychest==null ? 0 : -3)+(c.Blood==null ? 0 : 3);
		if(n < -3)return -3;if(n>3)return 3;return n;
	},
	foodPercent=function(data) {return data.Character.Quartermasters==null ? 0 : -5;},
	damagePercent=function(data,family) {
		if(family==null || this.row(data,family).Earned==null)return 0;
		local fear=data.Character.Fear;
		if(this.fearActive(data) && fear.Family==family)return 0;
		return 5;
	},
	resolvePenalty=function(data,family) {
		local fear=data.Character.Fear;
		return this.fearActive(data) && family!=null && fear.Family==family ? 3 : 0;
	},
	majority=function(hostiles) {
		local counts={orcs=0,undead=0,beasts=0},total=0;
		foreach(actor in hostiles)if(actor.XP>0 && !actor.Summon) {
			total++;if(actor.Family!=null)counts[actor.Family]++;
		}
		foreach(name in this.Families)if(counts[name]*2>total)return name;
		return null;
	},
	sync=function(data) {
		local c=data.Character,day=data.Day,age=this.companyDay(data,day);
		if(c.Quartermasters==null && data.Counters.casualty_free>=12 && age>=30)c.Quartermasters=day;
		if(c.Paychest==null && data.Counters.completed>=20)c.Paychest=day;
		if(c.Blood==null && c.Deaths.len()>=20)c.Blood=day;
		foreach(name in this.Families) {
			local row=this.row(data,name);
			if(row.Earned==null && row.Kills>=250 && row.Wins>=12)row.Earned=day;
		}
	},
	expireAt=function(data,day) {
		local c=data.Character,fear=c.Fear;
		if(fear!=null && day>=fear.Expiry) {
			this.endFear(data,fear.Expiry,"time");
		}
	},
	onDay=function(data) {
		this.expireAt(data,data.Day);this.sync(data);
	},
	noteDeath=function(data,uid,day,battle,arena) {
		local C=::DynamicCompanyProfile.Core;C.integer(uid,1);C.integer(day,data.Founded,data.Day);C.integer(battle,1);
		if(arena==true)return false;
		local age=this.companyDay(data,day);if(age<1 || age>100)return false;
		local c=data.Character;foreach(seen in c.Deaths)if(seen==uid)return false;
		if(c.Deaths.len()>=64)return false;
		c.Deaths.push(uid);this.sync(data);return true;
	},
	endFear=function(data,day,reason) {
		local c=data.Character,fear=c.Fear,until=this.deadline(day,14);
		c.LastFear={Family=fear.Family,Start=fear.Start,End=day,Reason=reason};
		c.ImmuneUntil=c.ImmuneUntil==null || until>c.ImmuneUntil ? until : c.ImmuneUntil;c.Fear=null;
		::DynamicCompanyProfile.Core.row(data,"stories","The company regained its nerve",
            "Its fear of "+(fear.Family=="undead" ? "the undead" : fear.Family)+" ended on day "+day+(reason=="victories" ? " after two qualifying victories." : " as time passed."));
	},
	recordBattle=function(data,facts) {
		local C=::DynamicCompanyProfile.Core,c=data.Character;
		C.fields(facts,["Token","Day","Arena","Outcome","Deaths","Regular","Hostiles","Kills"]);
		C.integer(facts.Token,1);C.integer(facts.Day,data.Founded,data.Day);C.integer(facts.Deaths,0,64);
		if(typeof facts.Arena!="bool" || typeof facts.Regular!="bool")throw "DCP character battle flags";
		if(["victory","defeat","withdrawal"].find(facts.Outcome)==null)throw "DCP character battle outcome";
		if(typeof facts.Hostiles!="array" || facts.Hostiles.len()>64 || typeof facts.Kills!="array" || facts.Kills.len()>64)throw "DCP character battle bounds";
		if(facts.Token<=c.LastBattle)return false;
		// Validate and settle on private plain state before spending the token.
		// A date-capacity or malformed payload refusal cannot partly award a trait.
		local target=data;data=clone data;data.Character=C.copy(c);data.History=data.History.slice(0);c=data.Character;
		local commit=function(){target.Character=data.Character;target.History=data.History;target.NextRow=data.NextRow;return true;};
		local counts={orcs=0,undead=0,beasts=0},kills=[];
		foreach(actor in facts.Hostiles) {
			C.fields(actor,["Family","XP","Summon"]);C.integer(actor.XP,0,100000);if(typeof actor.Summon!="bool")throw "DCP character hostile";
			if(actor.Summon || actor.XP<=0 || actor.Family==null)continue;
			if(this.Families.find(actor.Family)==null)throw "DCP character hostile family";
			counts[actor.Family]++;
		}
		foreach(kill in facts.Kills) {
			C.fields(kill,["Family","Actor","XP","Summon","Regular","Repeat"]);
			C.integer(kill.Actor,1);C.integer(kill.XP,0,100000);
			foreach(flag in ["Summon","Regular","Repeat"])if(typeof kill[flag]!="bool")throw "DCP character kill";
			if(kill.Repeat || kill.Summon || !kill.Regular || kill.XP<=0 || kill.Family==null)continue;
			if(this.Families.find(kill.Family)==null)throw "DCP character kill family";
			kills.push(kill);
		}
		c.LastBattle=facts.Token;this.expireAt(data,facts.Day);
		local shy=c.Fear!=null && facts.Day<c.Fear.Expiry && c.Fear.Wins<2;
		if(facts.Arena){this.expireAt(data,data.Day);this.sync(data);return commit();}
		local seen={};
		foreach(kill in kills) {
			local key=kill.Actor.tostring();if(key in seen)continue;seen[key]<-true;
			local row=this.row(data,kill.Family);if(row.Kills<1000000)row.Kills++;
		}
		local majority=this.majority(facts.Hostiles);
		if(facts.Outcome=="victory" && facts.Regular)foreach(name in this.Families)if(counts[name]>=3) {
			local row=this.row(data,name);if(row.Wins<1000000)row.Wins++;
			if(shy && c.Fear.Family==name) {
				c.Fear.Wins++;if(c.Fear.Wins>=2){this.endFear(data,facts.Day,"victories");shy=false;}
			}
		}
		foreach(name in this.Families)if(counts[name]>0) {
			local window=c.Recent[name];
			window.push({Day=facts.Day,Rout=(majority==name && facts.Outcome!="victory" && facts.Deaths>0)});
			while(window.len()>6)window.remove(0);
			local immune=c.ImmuneUntil==null ? 0 : c.ImmuneUntil,routs=0;
			foreach(item in window)if(item.Rout && item.Day<=facts.Day && facts.Day-item.Day<=30 && item.Day>=immune)routs++;
			if(majority==name && routs>=2 && !shy && facts.Day>=immune) {
				local kept=[];foreach(item in window)if(!item.Rout)kept.push(item);
				c.Recent[name]=kept;
				this.deadline(facts.Day,28);
				c.Fear={Family=name,Start=facts.Day,Expiry=this.deadline(facts.Day,14),Wins=0};shy=true;
				C.row(data,"stories","The company grew wary",
					"Two costly routs left the company afraid of "+(majority=="undead" ? "the undead" : majority)+". It would need time or victories to recover.");
			}
		}
		this.expireAt(data,data.Day);this.sync(data);return commit();
	},
	present=function(data) {
		local D=::DynamicCompanyProfile,C=D.Core,c=data.Character,age=this.companyDay(data,data.Day),rows=[];
		local passives=D.Passives.read(data);
		foreach(id in ["dcp_ten_victories","dcp_thirty_days","dcp_ten_contracts"]) {
			local effect=D.Honours.effect(id);if(effect==null)continue;
			local def=D.Definitions[id],earned=id in data.Honours,value=def.Metric=="days" ? age : data.Counters[def.Metric];
			rows.push({ID=id,Name=def.Name,Status=earned ? "permanent" : "progress",Progress=value,Goal=def.Goal,
				Effect=effect.CharacterText,Since=earned ? data.Honours[id].Day : null,Until=null,
				Detail=earned ? "Earned with the existing honour. It is not a second bonus." : ""+value+" of "+def.Goal+"."});
		}
		local free=data.Counters.casualty_free;
		rows.push({ID="quartermasters",Name="Careful Quartermasters",Status=c.Quartermasters==null ? "progress" : "permanent",
			Progress=free>12 ? 12 : free,Goal=12,Effect="-5% normal provision use",Since=c.Quartermasters,Until=null,
			Detail=c.Quartermasters==null ? "Needs 12 settled casualty-free victories and 30 company days. Company day "+age+"." : "Permanent. It does not change spoilage or hunger."});
		rows.push({ID="paychest",Name="A Trusted Paychest",Status=c.Paychest==null ? "progress" : "permanent",
			Progress=data.Counters.completed>20 ? 20 : data.Counters.completed,Goal=20,Effect="-3% daily brother wages",Since=c.Paychest,Until=null,
			Detail="Completed contracts only. No change to recruitment, tryout, dismissal or a contract quote."});
		rows.push({ID="blood_price",Name="Blood-price Reputation",Status=c.Blood==null ? "progress" : "permanent",
			Progress=c.Deaths.len()>20 ? 20 : c.Deaths.len(),Goal=20,Effect="+3% daily brother wages",Since=c.Blood,Until=null,
			Detail=c.Blood==null && age>100 ? "The first-hundred-day qualification window has closed; no scar was earned." :
				"Direct combat deaths on company days 1 through 100. Dismissals, sacrifices, guests and unproved retreats do not count."});
		foreach(name in this.Families) {
			local row=this.row(data,name),dormant=this.fearActive(data) && c.Fear.Family==name;
			local label=name=="orcs" ? "Orc" : name=="undead" ? "Undead" : "Beast";
			rows.push({ID="expertise_"+name,Name=label+" expertise",Status=row.Earned==null ? "progress" : dormant ? "dormant" : "permanent",
				Progress=row.Kills>250 ? 250 : row.Kills,Goal=250,Effect="+5% damage against this family, once per target",
				Since=row.Earned,Until=null,
				Detail=(row.Earned==null ? "Needs 250 credited kills and 12 qualifying victories ("+row.Wins+"/12)." : "Earned.")+(dormant ? " Dormant while the company is shy of this enemy." : "")});
		}
		if(c.Fear!=null) {
			local label=c.Fear.Family=="orcs" ? "orcs" : c.Fear.Family=="undead" ? "the dead" : "beasts";
			rows.push({ID="fear",Name="Family-shy",Status=this.fearActive(data) ? "temporary" : "recovered",
				Progress=c.Fear.Wins,Goal=2,Effect="-3 Resolve against "+label,Since=c.Fear.Start,Until=c.Fear.Expiry,
				Detail="Ends on day "+c.Fear.Expiry+" or after two qualifying victories, whichever comes first. A clean withdrawal does not cause this."});
		} else if(c.ImmuneUntil!=null && data.Day<c.ImmuneUntil) {
			rows.push({ID="fear_immunity",Name="Recovered nerve",Status="recovered",Progress=0,Goal=0,Effect="No current Resolve penalty",
				Since=null,Until=c.ImmuneUntil,Detail="The company cannot be made shy again before day "+c.ImmuneUntil+"."});
		}
		if(c.LastFear!=null) {
			local prior=c.LastFear,label=prior.Family=="orcs" ? "orcs" : prior.Family=="undead" ? "the dead" : "beasts";
			rows.push({ID="fear_recovered",Name="Nerve regained",Status="recovered",Progress=0,Goal=0,Effect="No current Resolve penalty from this episode",
				Since=prior.Start,Until=prior.End,Detail="The company overcame its fear of "+label+" on day "+prior.End+
				(prior.Reason=="victories" ? " after two qualifying victories." : " when the condition expired.")});
		}
		return {XPPercent=passives.XPPercent,BarterPercent=passives.BarterPercent,WagePercent=this.wagePercent(data),FoodPercent=this.foodPercent(data),
			CompanyDay=age,Rows=rows};
	},
	validate=function(data) {
		local C=::DynamicCompanyProfile.Core,c=data.Character;
		C.fields(c,["Schema","Deaths","Quartermasters","Paychest","Blood","Orcs","Undead","Beasts","Fear","LastFear","ImmuneUntil","Recent","LastBattle"]);
		if(c.Schema!=1 || typeof c.Deaths!="array" || c.Deaths.len()>64)throw "DCP character schema";
		local seen={};foreach(uid in c.Deaths){C.integer(uid,1,data.NextUID);if(uid.tostring() in seen)throw "DCP repeated scar death";seen[uid.tostring()]<-true;}
		foreach(day in [c.Quartermasters,c.Paychest,c.Blood])if(day!=null)C.integer(day,data.Founded,data.Day);
		if(c.ImmuneUntil!=null) {
			C.integer(c.ImmuneUntil,data.Founded);
			if(c.ImmuneUntil>data.Day && c.ImmuneUntil-data.Day>14)throw "DCP immunity too far in future";
		}
		if(c.Quartermasters!=null && (data.Counters.casualty_free<12 || this.companyDay(data,c.Quartermasters)<30))throw "DCP unearned quartermaster";
		if(c.Paychest!=null && data.Counters.completed<20)throw "DCP unearned paychest";
		if(c.Blood!=null && c.Deaths.len()<20)throw "DCP unearned wage scar";
		C.fields(c.Recent,this.Families);C.integer(c.LastBattle,0,data.NextBattle);
		foreach(name in this.Families) {
			local row=this.row(data,name);C.fields(row,["Kills","Wins","Earned"]);C.integer(row.Kills,0,1000000);C.integer(row.Wins,0,1000000);
			if(row.Earned!=null){C.integer(row.Earned,data.Founded,data.Day);if(row.Kills<250 || row.Wins<12)throw "DCP unearned expertise";}
			local window=c.Recent[name];if(typeof window!="array" || window.len()>6)throw "DCP fear memory";
			foreach(item in window){C.fields(item,["Day","Rout"]);C.integer(item.Day,data.Founded,data.Day);if(typeof item.Rout!="bool")throw "DCP fear rout";}
		}
		if(c.Fear!=null) {
			C.fields(c.Fear,["Family","Start","Expiry","Wins"]);if(this.Families.find(c.Fear.Family)==null)throw "DCP fear family";
			C.integer(c.Fear.Start,data.Founded,data.Day);this.deadline(c.Fear.Start,28);C.integer(c.Fear.Expiry,c.Fear.Start,this.deadline(c.Fear.Start,14));C.integer(c.Fear.Wins,0,2);
			if(c.Fear.Expiry!=this.deadline(c.Fear.Start,14))throw "DCP fear expiry moved";
		}
		if(c.LastFear!=null) {
			local prior=c.LastFear;C.fields(prior,["Family","Start","End","Reason"]);
			if(this.Families.find(prior.Family)==null || ["time","victories"].find(prior.Reason)==null)throw "DCP recovered fear";
			C.integer(prior.Start,data.Founded,data.Day);this.deadline(prior.Start,28);C.integer(prior.End,prior.Start,this.deadline(prior.Start,14));C.integer(prior.End,data.Founded,data.Day);
			if(prior.Reason=="time" && prior.End!=this.deadline(prior.Start,14) || c.ImmuneUntil!=this.deadline(prior.End,14))throw "DCP recovered fear dates";
		}
		else if(c.ImmuneUntil!=null)throw "DCP immunity lacks recovered episode";
		local wage=this.wagePercent(data),food=this.foodPercent(data);
		if(wage < -3 || wage>3 || food>0 || food < -5)throw "DCP character factor bounds";
		return c;
	}
};
