// Finite 0.8 content. No runtime JSON and no generated prose outside these sentences.
local D=::DynamicCompanyProfile;
D.LivingDefs <- {
	Stems=["Grey","Copper","Ash","Bent","White","Black","Long","Stone","Dun","Holt","Marsh","West"],
	Suffixes=["Lanterns","Bells","Pikes","Kestrels","Rooks","Bridles","Pennons","Hammers"],
	Excluded=["Bent|Lanterns","Dun|Pennons","Marsh|Hammers","Holt|Bells","West|Kestrels","Ash|Bridles","Copper|Rooks","White|Pikes"],
	Reserved=["The Pale Sashes","The Iron Measure","The Cinder Hounds","The Red Account"],
	FocusOrder=["undead_hunters","beast_slayers","greenskin_fighters","caravan_guards","border_wardens","siege_veterans","pathfinders","disciplined_generalists"],
	AssignOrder=["watch","escort","patrol","beast","undead","siege"],
	// Orcs only. Goblins are a different family and are named so tests can reject them.
	Orcs=["OrcYoung","OrcWarrior","OrcBerserker","OrcWarlord"],
	// Actual native undead types. Living necromancers are human opponents.
	Undead=["Zombie","ZombieYeoman","ZombieKnight","ZombieBoss","ZombieBetrayer","ZombieTreasureHunter","Ghost","SkeletonLight","SkeletonMedium","SkeletonHeavy","SkeletonPriest","SkeletonBoss","SkeletonLich","Vampire"],
	// Wild beasts. Barbarian-held unholds, hexen and humans are not this family.
	Beasts=["Ghoul","Direwolf","Hyena","Unhold","UnholdFrost","UnholdBog","Lindwurm","Schrat","Spider","Serpent","Alp","Kraken","SandGolem"],
	ExcludedTypes=["Necromancer","GoblinFighter","GoblinAmbusher","GoblinLeader","GoblinShaman","GoblinWolfrider","Wolf","BarbarianUnhold","BarbarianUnholdFrost","Hexe","Mercenary","MercenaryRanged","BanditThug","BanditRaider","Wardog","ArmoredWardog","Warhound","SpiderEggs","SchratSmall","KrakenTentacle","AlpShadow","SkeletonLichMirrorImage","SkeletonPhylactery","FlyingSkull","LesserFleshGolem","GreaterFleshGolem","FaultFinder","GrandDiviner","FleshCradle"],
	Focuses={
		undead_hunters={Name="Undead hunters",Charter="They take work around old graves and ruined settlements, where ordinary watchmen refuse to stay after dark.",
			Practice="They prepare for a long fight and keep their distance where they can. A quiet watch pays the bills, but work against the dead is their trade.",
			Report=["Their accounts name the roads searched and the graves left undisturbed.","They count a night among the dead as service, whether or not a sword was drawn."],
			Weights={watch=10,escort=10,patrol=15,beast=10,undead=40,siege=15},Roles={front=40,pole=20,ranged=40,dog=0},Preferred="undead",Risk=-8},
		beast_slayers={Name="Beast slayers",Charter="They hire out to follow tracks away from the road, with dogs when the country allows it.",
			Practice="They favour tracks they can follow and ground they can search. Holding a siege ditch makes little use of their hunters and handlers.",
			Report=["Their accounts distinguish an animal brought down from a trail abandoned.","Lost dogs are entered alongside the cost of the hire. A handler must replace them before the next hunt."],
			Weights={watch=10,escort=10,patrol=20,beast=40,undead=10,siege=10},Roles={front=35,pole=25,ranged=25,dog=15},Preferred="beast",Risk=-8},
		greenskin_fighters={Name="Greenskin fighters",Charter="They seek employers troubled by orcs and goblins, and ask enough to replace the men such work costs.",
			Practice="They put their strength in the front line and keep the supporting weapons close. Long, scattered pursuits suit them less well.",
			Report=["Their accounts say whether the line held and how many men answered the roll afterward.","A cleared road and a destroyed camp are different claims in their reports."],
			Weights={watch=10,escort=15,patrol=25,beast=15,undead=10,siege=25},Roles={front=55,pole=25,ranged=20,dog=0},Preferred="patrol",Risk=-6},
		caravan_guards={Name="Caravan guards",Charter="Merchants hire them to stay with the carts, through the day's march and the night beside the load.",
			Practice="They keep the cargo together and the guards within supporting distance. Chasing an enemy away from the wagons is a poor bargain.",
			Report=["A report names the road's end and whether the load arrived.","If a cart was lost, they say so before they mention the fighting."],
			Weights={watch=25,escort=40,patrol=15,beast=5,undead=5,siege=10},Roles={front=40,pole=20,ranged=40,dog=0},Preferred="escort",Risk=-8},
		border_wardens={Name="Border wardens",Charter="They take boundary work: patrols, gates and the ground between two settlements.",
			Practice="They prefer a familiar circuit with places to resupply. A long expedition into unknown country gives them fewer advantages.",
			Report=["They name the stretch they walked and the day they came back.","An unfinished circuit is reported as unfinished."],
			Weights={watch=25,escort=15,patrol=30,beast=10,undead=5,siege=15},Roles={front=35,pole=30,ranged=35,dog=0},Preferred="patrol",Risk=-6},
		siege_veterans={Name="Siege veterans",Charter="They hire on to hold a breach, a wall or the ditch in front of one.",
			Practice="They are accustomed to holding a narrow position while the longer weapons work behind it. A running hunt across open country is a different trade.",
			Report=["Their accounts name the position held and the days spent there.","They distinguish leaving a position on orders from being driven out of it."],
			Weights={watch=15,escort=10,patrol=15,beast=10,undead=10,siege=40},Roles={front=45,pole=35,ranged=20,dog=0},Preferred="siege",Risk=-8},
		pathfinders={Name="Pathfinders",Charter="They sell knowledge of routes: where a column can pass and where it should not.",
			Practice="Scouting ahead is part of the fee. They prefer a route around trouble to a costly stand against it.",
			Report=["Their notes distinguish a passable road from one they merely reached.","They describe obstacles plainly enough for the next column to prepare for them."],
			Weights={watch=15,escort=20,patrol=30,beast=15,undead=10,siege=10},Roles={front=25,pole=25,ranged=45,dog=5},Preferred="patrol",Risk=-4},
		disciplined_generalists={Name="Disciplined generalists",Charter="They take ordinary mercenary work and teach each replacement the same drill.",
			Practice="A gate, a caravan or a patrol is acceptable work. They keep a mixed company rather than equip every man for one kind of enemy.",
			Report=["The report says what was asked, what was done and what it cost.","They keep the same plain account when the purse is short."],
			Weights={watch=20,escort=20,patrol=20,beast=15,undead=15,siege=10},Roles={front=40,pole=30,ranged=30,dog=0},Preferred="watch",Risk=-4}
	},
	Assignments={
		watch={Name="Watch duty",Days=4,Pay=280,Danger=28,Local=true,
			Success=[
				"The nights passed without a breach. The employer paid the purse agreed for the watch.",
				"A false alarm cost them sleep and nothing else. They kept the posts and took full pay.",
				"Rain stalled the road. The watch still finished, and the company was paid for the nights it stood."
			],
			Setback=[
				"An attack reached the weakest post before help arrived. The company lost men and could not claim the full watch fee.",
				"The gate held, but men were missing from the morning roll. The employer disputed payment for the breached post.",
				"Fighting at an outer post cost the company men. The employer ended the watch and refused the full purse."
			]},
		escort={Name="Caravan escort",Days=6,Pay=420,Danger=34,Local=false,
			Success=[
				"The carts reached their destination with the load intact. The company received its agreed fee.",
				"Mud made the march unpleasant, but the carts arrived. The company collected its escort fee.",
				"Armed men looked at the column and let it pass. The company finished the hire and took its pay."
			],
			Setback=[
				"An attack broke up the column and cost the company men. The missing cargo left no claim to the full fee.",
				"The escort lost men in an ambush. Some carts went through, but the employer refused full payment.",
				"After losses on the road, the company could not finish the escort as agreed. The hire ended short of the promised purse."
			]},
		patrol={Name="Patrol",Days=5,Pay=360,Danger=42,Local=false,
			Success=[
				"The patrol returned on the day it had named. The roads they were paid to walk were still open.",
				"They turned back a handful of thieves without a pitched fight. The settlement paid the patrol.",
				"The days on the boundary brought no battle. The company took the ordinary pay for the circuit."
			],
			Setback=[
				"The patrol was driven away from the far end of its circuit. Men were lost, and the full fee went unpaid.",
				"They came back short of hands after a fight on the circuit. The far mark was not reached.",
				"The patrol lost men trying to pass a blocked road. It returned before completing the circuit and could not collect the full fee."
			]},
		beast={Name="Beast hunt",Days=7,Pay=520,Danger=58,Local=false,
			Success=[
				"They followed the track away from the road and ended the hunt they had been paid for.",
				"The quarry had left the road before they arrived. They searched the agreed ground and received their fee.",
				"A hard stalk finished the work before the weather turned. The employer paid what was promised."
			],
			Setback=[
				"The beast broke their line. They brought fewer men back than they had led out, and the hunt was abandoned.",
				"The hunters lost men after following the trail into broken ground. The hire ended without the full fee.",
				"A night attack cost the company men before it reached the quarry. The hunt was left unfinished."
			]},
		undead={Name="Undead expedition",Days=8,Pay=560,Danger=64,Local=false,
			Success=[
				"They put down the dead haunting the agreed stretch of road. The employer paid the expedition's fee.",
				"The dead were fewer than the rumour suggested. The company searched the agreed ground and collected its fee.",
				"A long day among old graves left the road open again. The settlement paid the expedition."
			],
			Setback=[
				"The dead came out of a ditch the company had already passed. They fell back with losses and no claim to full pay.",
				"A night attack in camp cost the company men. They abandoned the expedition without collecting the full fee.",
				"The company lost men and asked for time to try again. The employer ended the expedition instead of paying the full purse."
			]},
		siege={Name="Siege support",Days=7,Pay=500,Danger=56,Local=false,
			Success=[
				"They held their assigned stretch of the siege works until relieved. The employer paid the agreed fee.",
				"The company kept its place in the siege line through days of waiting. When the hire ended, the employer paid the agreed fee.",
				"An assault they supported carried the gate. The company took its pay and left the place to the hirer."
			],
			Setback=[
				"The works were lost. They left short of men and short of the promised purse.",
				"Stone and bolts cost the company men before the assault began. They withdrew without earning the full fee.",
				"The siege was abandoned after costly fighting. The company left men behind and could not collect the full purse."
			]}
	},
	Terminals=[
		{Id=1,Disband=false,Text="The company's fighting men were killed. No survivors remained to muster under its banner."},
		{Id=2,Disband=false,Text="The hunting party did not return. The company ended with it."},
		{Id=3,Disband=true,Text="The purse failed after a broken escort. The company disbanded rather than march for nothing."},
		{Id=4,Disband=true,Text="Wages stopped and the hired men left. The company disbanded on an empty chest."},
		{Id=5,Disband=false,Text="The siege works consumed the company. There was no second muster."},
		{Id=6,Disband=false,Text="A patrol did not return. The company is ended, not merely late."},
		{Id=7,Disband=false,Text="They died holding a gate they had been paid to watch. The name ends there."},
		{Id=8,Disband=false,Text="Beasts overran the camp. The company did not form again."},
		{Id=9,Disband=false,Text="The expedition against the dead ended the company. Nothing of that hire came home."},
		{Id=10,Disband=false,Text="The column was lost on the road. The company is destroyed."},
		{Id=11,Disband=true,Text="The last men refused another day without pay or replacement. The company disbanded."},
		{Id=12,Disband=false,Text="Losses and an empty chest arrived together. The company is finished."}
	],
	Charters={
		pale_sashes="disciplined_generalists",
		iron_measure="caravan_guards",
		cinder_hounds="beast_slayers",
		red_account="greenskin_fighters"
	},
	validate=function() {
		local C=::DynamicCompanyProfile.Core,self=this;
		if(this.Stems.len()!=12 || this.Suffixes.len()!=8 || this.combos()<80)throw "DCP living names below the curated minimum";
		if(this.FocusOrder.len()!=8 || this.AssignOrder.len()!=6 || this.Terminals.len()!=12)throw "DCP living content bounds";
		local names={};
		for(local i=0;i<96;i++) {
			local name=this.nameAt(i);if(name==null)continue;
			if(name in names || this.Reserved.find(name)!=null)throw "DCP living name collision";
			names[name]<-true;C.text(name,96);
		}
		foreach(id in this.FocusOrder) {
			local f=this.Focuses[id];C.text(f.Name,96);C.text(f.Charter,240);C.text(f.Practice,240);
			if(f.Report.len()<2)throw "DCP living focus reports";
			foreach(line in f.Report)C.text(line,240);
			local sum=0;foreach(k in this.AssignOrder){C.integer(f.Weights[k],0,100);sum+=f.Weights[k];}
			if(sum!=100 || this.AssignOrder.find(f.Preferred)==null)throw "DCP living focus weights";
			sum=0;foreach(k in ["front","pole","ranged","dog"]){C.integer(f.Roles[k],0,100);sum+=f.Roles[k];}
			if(sum!=100)throw "DCP living role weights";
			this.sober(f.Charter);this.sober(f.Practice);foreach(line in f.Report)this.sober(line);
		}
		foreach(id in this.AssignOrder) {
			local a=this.Assignments[id];C.text(a.Name,96);C.integer(a.Days,1,30);C.integer(a.Pay,1,5000);C.integer(a.Danger,1,80);
			if(typeof a.Local!="bool" || a.Success.len()!=3 || a.Setback.len()!=3)throw "DCP living assignment variants";
			foreach(line in a.Success){C.text(line,240);this.sober(line);}
			foreach(line in a.Setback){C.text(line,240);this.sober(line);}
		}
		local seen={};
		foreach(t in this.Terminals) {
			if(t.Id in seen || typeof t.Disband!="bool")throw "DCP living terminal id";
			seen[t.Id]<-true;C.text(t.Text,240);this.sober(t.Text);
		}
		foreach(family in [this.Orcs,this.Undead,this.Beasts,this.ExcludedTypes]) {
			local prior={};foreach(name in family){this.typeId(name);if(name in prior)throw "DCP duplicate family type";prior[name]<-true;}
		}
		return true;
	},
	typeId=function(value) {
		if(typeof value!="string" || value.len()<3 || value.len()>40)throw "DCP invalid native type";
		foreach(c in value)if(!((c>=65 && c<=90)||(c>=97 && c<=122)||(c>=48 && c<=57)))throw "DCP invalid native type";
	},
	sober=function(line) {
		foreach(bad in ["simulated","Simulated","offscreen","Offscreen","leverage","delve","blood and ash"])
			if(line.find(bad)!=null)throw "DCP living prose exposes its machinery";
	},
	combos=function() {local n=0;for(local i=0;i<96;i++)if(this.nameAt(i)!=null)n++;return n;},
	nameAt=function(index) {
		if(index<0 || index>=96)return null;
		local stem=this.Stems[index%12],suffix=this.Suffixes[index/12];
		if(this.Excluded.find(stem+"|"+suffix)!=null)return null;
		return "The "+stem+" "+suffix;
	},
	focus=function(id) {if(!(id in this.Focuses))throw "DCP unknown focus";return this.Focuses[id];},
	assignment=function(id) {if(!(id in this.Assignments))throw "DCP unknown assignment";return this.Assignments[id];},
	terminal=function(id) {foreach(t in this.Terminals)if(t.Id==id)return t;throw "DCP unknown terminal";},
	familyOf=function(typeName) {
		if(this.Orcs.find(typeName)!=null)return "orcs";
		if(this.Undead.find(typeName)!=null)return "undead";
		if(this.Beasts.find(typeName)!=null)return "beasts";
		return null;
	},
	typeName=function(type) {
		if(!("Const" in getroottable()) || !("EntityType" in ::Const))return null;
		foreach(family in [this.Orcs,this.Undead,this.Beasts,this.ExcludedTypes])
			foreach(name in family)if(name in ::Const.EntityType && ::Const.EntityType[name]==type)return name;
		return null;
	}
};
D.LivingDefs.validate();
