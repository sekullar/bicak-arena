class_name CharacterGuide
## What the menu and the in-game help say about the characters. Numbers come from the rules
## themselves, so that a change of balance changes the text as well.

const TRAITS: PackedStringArray = ["Rüzgâr gibi hızlı", "Ağır ve dayanıklı", "Hilebaz, arkadan vurur", "Ateşli, alanı yakar",
		"Karanlık, duvar tanımaz", "Kanıyla kumar oynar", "Elektrikli, hep hareket halinde",
		"Samuray, kılıçları savuşturur", "Gölgelerin içinden vurur"]


## "8" or "2,5".
static func num(value: float) -> String:
	return String.num(snappedf(value, 0.1), 1).trim_suffix(".0").replace(".", ",")


static func percent(factor: float) -> int:
	return roundi(absf(factor - 1.0) * 100.0)


## Four entries for C, Q, E and X: [name, text].
static func abilities(character: int) -> Array:
	match character:
		0:
			return [
				["Hortum", "İlerler, yakındakileri içine çeker. Yarım saniyede 5, en fazla 30 hasar."],
				["Duvar İtişi", "Duvarın dibindeyken seni uzağa ve yukarı fırlatır."],
				["Atılma", "Bas: kısa atılma. Basılı tut: uzun atılma. Yerdeyken çalışır."],
				["Dev Hortum", "5 sn sürer, en fazla 70 hasar. Sonuna kadar içinde kalanın %s sn başı döner." % num(Abilities.DIZZY_SECONDS)],
			]
		1:
			return [
				["Koku Alma", "%s sn herkesi duvar arkasından görürsün. Tekrar C: koşup toslarsın, %d hasar. Iskalarsan sersemlersin." % [num(Abilities.REVEAL_SECONDS), Abilities.CHARGE_DAMAGE]],
				["Öfke", "%s sn silahın %%%d sert, sen %%%d hızlı; yediğin hasar %%%d az." % [num(Abilities.RAGE_SECONDS), percent(Abilities.RAGE_DAMAGE), percent(Abilities.RAGE_SPEED), percent(Abilities.RAGE_TAKEN)]],
				["Kaya", "Yerden söker, %s sn'ye kadar taşır, bırakınca fırlatır. %d hasar." % [num(Boulder.MAX_CARRY), Abilities.ROCK_DAMAGE]],
				["Sıçrama", "%d metreye kadar atlar. %d hasar, çevresindekiler %s sn havada çaresiz kalır." % [Abilities.LEAP_RANGE, Abilities.SLAM_DAMAGE, num(Abilities.AIRBORNE_SECONDS)]],
			]
		2:
			return [
				["Sahte Foxi", "%s sn koşan bir kopya. Ona vuran dumanda kalır ve %s sn sana görünür." % [num(Decoy.LIFETIME), num(FoxiKit.MARK_SECONDS)]],
				["Görünmezlik", "%s sn. Buradan sağ tık: önden %%%d, arkadan %%%d fazla hasar." % [num(FoxiKit.VANISH_SECONDS), percent(FoxiKit.AMBUSH_HEAVY), percent(FoxiKit.AMBUSH_HEAVY_BEHIND)]],
				["Zincirli Orak", "%d metre, %d hasar. Düşmanı sana, duvarı tutarsa seni ona çeker. Basılı tut: nişan al." % [FoxiKit.HOOK_RANGE, FoxiKit.HOOK_DAMAGE]],
				["Gölge Dansı", "%d metrede, önündeki en fazla %d kişiye ışınlanır, kişi başı %d hasar. Başlarken saklanan kurtulur." % [FoxiKit.SHADOW_RANGE, FoxiKit.SHADOW_TARGETS, FoxiKit.SHADOW_DAMAGE]],
			]
		3:
			return [
				["Lav Patlaması", "%d hasar, yakar, %d metreye kadar fırlatır. Yerde %s sn lav kalır." % [FismoKit.ERUPT_DAMAGE, FismoKit.THROW_NEAR, num(FismoKit.POOL_SECONDS)]],
				["Ateş Kalkanı", "%s sn boyunca %d hasar emer." % [num(FismoKit.SHIELD_SECONDS), FismoKit.SHIELD_POINTS]],
				["Alevli Tırpan", "%s sn içinde sağ tıkla yere vur: %d hasar, yakar ve %s sn yavaşlatır." % [num(FismoKit.IGNITE_SECONDS), FismoKit.QUAKE_DAMAGE, num(FismoKit.SLOW_SECONDS)]],
				["Ateş Işını", "%s sn, saniyede %d hasar. Bu sırada yavaşsın ve zor dönersin." % [num(FismoKit.BEAM_SECONDS), roundi(FismoKit.BEAM_DAMAGE / FismoKit.BEAM_TICK)]],
			]
		4:
			return [
				["Gölge Yürüyüşü", "%s sn duvarlardan geçer, hasar yemezsin. Bu sırada vuramazsın." % num(MorviKit.PHASE_SECONDS)],
				["Karga", "%s sn uçarsın. Tekrar Q: inersin. Vuruş yersen düşersin." % num(MorviKit.CROW_SECONDS)],
				["Bıçak Yağmuru", "%d metre ileri dalar, %d kez %d hasar. Seni kimse durduramaz." % [MorviKit.FLURRY_LENGTH, MorviKit.FLURRY_CUTS, MorviKit.FLURRY_DAMAGE]],
				["Dev Karga", "%d metre uçar, yoluna çıkan herkese %d hasar. Duvarda durur." % [MorviKit.SOUL_RANGE, MorviKit.SOUL_DAMAGE]],
			]
		5:
			return [
				["Pençe Çemberi", "%d canını harcar. %s metredeki herkese %d hasar, vurduğun kişi başına %d can." % [DrakKit.CLAWS_COST, num(DrakKit.CLAWS_RADIUS), DrakKit.CLAWS_DAMAGE, DrakKit.CLAWS_HEAL]],
				["Atılma", "Baktığın yere %d metre, %d hasar. Iskalarsan %s sn sersemlersin." % [DrakKit.POUNCE_RANGE, DrakKit.POUNCE_DAMAGE, num(DrakKit.POUNCE_MISS_STUN)]],
				["Kan Bulutu", "%s sn saklar, depar %%%d hızlanır. Vurursan ya da yetenek kullanırsan dağılır." % [num(DrakKit.CLOUD_SECONDS), percent(DrakKit.CLOUD_SPRINT)]],
				["Ziyafet", "Uzaktan %%%d, yakından önden %%%d can çalar. Yakından ve arkadan tek atar. Saklanan kurtulur." % [roundi(DrakKit.FEAST_FAR_SHARE * 100.0), roundi(DrakKit.FEAST_FRONT_SHARE * 100.0)]],
			]
		6:
			return [
				["Elektrik Topu", "Düştüğü yerde patlar: %d hasar, %s sn yavaşlatır." % [ZappiKit.ORB_DAMAGE, num(ZappiKit.ORB_SLOW)]],
				["Kıvılcım Atılması", "%d metre. İçinden geçtiğine %d hasar, onu %s sn Yüklü yapar." % [ZappiKit.DASH_RANGE, ZappiKit.DASH_DAMAGE, num(ZappiKit.CHARGED_SECONDS)]],
				["Yıldırım", "İşaretlediğin yere %s sn sonra düşer, %d hasar." % [num(ZappiKit.THUNDER_DELAY), ZappiKit.THUNDER_DAMAGE]],
				["Seken Şimşek", "Şimşek olup duvara uçar ve geri dönersin. Giderken %d, dönerken %d hasar." % [ZappiKit.BOLT_DAMAGE, ZappiKit.BOLT_DAMAGE]],
			]
		7:
			return [
				["Çekiş", "%d metre atılır, yoluna çıkan herkese %d hasar." % [HanzKit.DASH_RANGE, HanzKit.DASH_DAMAGE]],
				["Kılıç Duvarı", "%s sn her yönden gelen silah vuruşunu engeller; vuran sersemler, %s sn içindeki sonraki isabetin %%%d sert olur. Yetenekler %%%d az hasar verir. Tekrar Q ya da vuruş: bırakır." % [num(HanzKit.GUARD_SECONDS), num(HanzKit.RIPOSTE_SECONDS), roundi(100.0 * (HanzKit.RIPOSTE_DAMAGE - 1.0)), roundi(100.0 * (1.0 - HanzKit.GUARD_TAKEN))]],
				["Çifte Kesik", "%d metre uçan iki kesik: önce dikey, sonra yatay. Her biri %d hasar." % [HanzKit.WAVE_RANGE, HanzKit.WAVE_DAMAGE]],
				["Mavi Ejderha", "%d metredeki düşmana yerden fırlayan ejderha atlar ve onu havaya savurur; peşinden çıkıp biçersin. %d + %d hasar." % [HanzKit.DRAGON_RANGE, HanzKit.DRAGON_LIFT_DAMAGE, HanzKit.DRAGON_CUT_DAMAGE]],
			]
		8:
			return [
				["Bıçak Girdabı", "%s metreye %d hasar. Tutarsa C yenilenir: %d. O da tutarsa üçüncüsü kendiliğinden gelir: %d." % [num(ShadKit.SPIN_RADIUS), ShadKit.spin_damage(0), ShadKit.spin_damage(1), ShadKit.spin_damage(2)]],
				["Gölge", "%d metreye kadar gölge bırakır, %s sn durur. Tekrar Q: ışınlan. C: gölgenle birlikte döner, ikiniz de vurursunuz; ama yenilenmez." % [ShadKit.SHADE_RANGE, num(ShadKit.SHADE_SECONDS)]],
				["Bileme", "%s sn bıçakların %%%d fazla vurur." % [num(ShadKit.SHARP_SECONDS), percent(ShadKit.SHARP_DAMAGE)]],
				["Gölge Avı", "%d metredeki düşmana 3 gölgenle atılırsın, toplam %d hasar. Koşarken hasar yemezsin." % [ShadKit.HUNT_RANGE, ShadKit.HUNT_DAMAGE * ShadKit.HUNT_CUTS]],
			]
	return []


## Combos: [name, text]. They only work while the host has them switched on.
static func combos(character: int) -> Array:
	match character:
		0:
			return [
				["Havada Vuruş", "Havadayken silahla vur: C hemen hazır."],
				["Rüzgâr Arkanda", "C'yi tuttur: sonraki dolu E %%%d uzun." % percent(Combos.GALE_DASH)],
				["Fırtına", "C tuttur, E at, %s sn içinde o kişiyi öldür: %s sn E %%%d uzun, hasar %%%d fazla." % [num(Combos.HUNT_SECONDS), num(Combos.TEMPEST_SECONDS), percent(Combos.TEMPEST_DASH), percent(Combos.TEMPEST_DAMAGE)]],
			]
		1:
			return [
				["Öfke Uzaması", "Öfkeliyken öldür: öfke %s sn olur." % num(Combos.RAGE_CHAIN[0])],
				["Katliam", "Aynı öfkede ikinciyi öldür: %s sn ve canın dolar." % num(Combos.RAGE_CHAIN[1])],
				["Kayacı", "%d kaya isabeti ultiyi doldurur." % Combos.ROCKS_FOR_ULTIMATE],
			]
		2:
			return [
				["Pusu", "Görünmezken sağ tık tuttur: Q hazır ve %d bedava zincir, ilki %d vurur." % [Combos.HOOK_CHARGES, roundi(FoxiKit.HOOK_DAMAGE * Combos.HOOK_POWER)]],
				["Zincirli Vuruş", "Bedava zincirden sonra %s sn sağ tık %%%d sert." % [num(Combos.CHAINED_SECONDS), percent(Combos.CHAINED_DAMAGE)]],
				["Bitirici", "O sert sağ tıkla öldür: ulti dolar."],
			]
		3:
			return [
				["Büyüyen Deprem", "Tutan her E'nin menzili %%%d büyür." % roundi(Combos.SLAM_REACH * 100.0)],
				["Beşinci İsabet", "%d isabet ultiyi doldurur, büyüme sıfırlanır." % Combos.SLAMS_FOR_ULTIMATE],
				["Kalkanlı Işın", "Önce Q, sonra X: ışın sürerken kalkanın süresi durur."],
			]
		4:
			return [
				["Gölge Vuruşu", "C'den sonra %s sn içinde sağ tık tuttur: C yenilenir." % num(Combos.SHADE_SECONDS)],
				["Gölge İnfazı", "O sağ tıkla öldür: ulti de dolar."],
				["Ruh Alma", "X ile öldür, %s sn içinde cesede bakıp C'ye bas: oraya ışınlan, can ve ulti dolsun." % num(MorviKit.SOUL_SECONDS)],
			]
		5:
			return [
				["Kana Susamış", "Pençenin her isabeti %d can verir. Kombolar kapalıyken de çalışır." % DrakKit.HIT_HEAL],
				["Kan Banyosu", "Q'yu tuttur, %s sn içinde E: %d can alıp kaç." % [num(Combos.BITE_SECONDS), Combos.BITE_HEAL]],
				["Kan Kokusu", "X'i yakından ve arkadan yap: %s sn herkesi görürsün." % num(Combos.SCENT_SECONDS)],
			]
		6:
			return [
				["İletken", "C ile yavaşlayanın içinden Q ile geç: Q yenilenir."],
				["Paratoner", "Yüklü rakibe E: beklemeden düşer, %d hasar." % Combos.ROD_DAMAGE],
				["Kısa Devre", "X gidişte de dönüşte de değip öldürürse ultinin %%%d kadarı geri gelir." % roundi(Combos.CIRCUIT_SHARE * 100.0)],
			]
		7:
			return [
				["Kan Tadı", "C'yi tuttur, %s sn içinde E: iki kesik de %%%d sert." % [num(Combos.EDGE_SECONDS), percent(Combos.EDGE_DAMAGE)]],
				["Yarım Kalan İş", "X'i yiyen ölmediyse C hemen hazır."],
			]
		8:
			return [
				["İşaretli Av", "X'i tutturduğun kişiye %s sn boyunca E bonusu %%%d yerine %%%d." % [num(Combos.PREY_SECONDS), percent(ShadKit.SHARP_DAMAGE), percent(Combos.PREY_DAMAGE)]],
				["Gölgeden Ölüm", "Gölgenin C'siyle ya da ışınlandıktan sonra %s sn içinde öldür: Q ve C hazır." % num(ShadKit.STEP_SECONDS)],
			]
	return []


## "12 sn" for an ability, "6 puan" for the ultimate. Combos shorten some cooldowns.
static func cost(character: int, slot: int) -> String:
	if slot == Abilities.ULTIMATE:
		return "%d puan" % Abilities.ULTIMATE_COST[character]
	var normal: float = Abilities.COOLDOWNS[character][slot]
	if slot == 2 and character in [2, 3]:
		var short := Combos.HOOK_COOLDOWN if character == 2 else Combos.IGNITE_COOLDOWN
		return "%s sn (kombosuz %s)" % [num(short), num(normal)]
	return "%s sn" % num(normal)


static func ultimate_rule() -> String:
	return "Ulti (X): %d hasar 1 puan, her öldürme %d puan." % [Abilities.CHARGE_PER_POINT, roundi(float(Match.KILL_CHARGE) / Abilities.CHARGE_PER_POINT)]


## Health and damage of the weapon in one line.
static func numbers(character: int) -> String:
	var stats: CharacterStats = Match.CHARACTERS[character]
	var many := "" if stats.weapon.max_targets < 2 else "  •  bir vuruşta %d kişi" % stats.weapon.max_targets
	return "%d can  •  sol tık %d  •  sağ tık %d%s" % [stats.max_health, stats.weapon.damage(false), stats.weapon.damage(true), many]
