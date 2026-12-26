extends RefCounted
class_name ChaosCampaign
## Campaign content plan: 60 levels, 6 chapters, 15 major bosses.
## Data only: gameplay spawning, unlocks, rewards and save integration remain separate tasks.

const CHAPTERS := [
 {"id":"awakening","name":"The Awakening","levels":[1,10],"theme":"Ruined City","boss_levels":[5,10]},
 {"id":"frozen_dominion","name":"Frozen Dominion","levels":[11,20],"theme":"Frozen Pass","boss_levels":[15,20]},
 {"id":"corruption","name":"The Corruption","levels":[21,30],"theme":"Blighted Wilds","boss_levels":[25,30]},
 {"id":"war_of_titans","name":"War of Titans","levels":[31,40],"theme":"Stormfront Citadel","boss_levels":[35,40]},
 {"id":"the_abyss","name":"The Abyss","levels":[41,50],"theme":"Abyssal Depths","boss_levels":[45,50]},
 {"id":"chaos_reigns","name":"Chaos Reigns","levels":[51,60],"theme":"Throne Beyond Time","boss_levels":[54,56,58,59,60]}
]

## Major boss encounters. Each major boss is intended to have a distinct arena,
## telegraphed attack patterns and at least two phases; final boss has three.
const BOSS_ENCOUNTERS := [
 {"level":5,"boss_id":"iron_warden"},
 {"level":10,"boss_id":"volt_tyrant"},
 {"level":15,"boss_id":"frost_colossus"},
 {"level":20,"boss_id":"storm_empress"},
 {"level":25,"boss_id":"dreadmaw"},
 {"level":30,"boss_id":"blood_duchess"},
 {"level":35,"boss_id":"clockwork_behemoth"},
 {"level":40,"boss_id":"ashen_overlord"},
 {"level":45,"boss_id":"bone_matriarch"},
 {"level":50,"boss_id":"sand_devourer"},
 {"level":54,"boss_id":"infernal_general"},
 {"level":56,"boss_id":"void_reaper"},
 {"level":58,"boss_id":"mirror_revenant"},
 {"level":59,"boss_id":"abyssal_dragon"},
 {"level":60,"boss_id":"chaos_emperor"}
]

const MINI_BOSSES := [
 {"id":"scrap_hound","name":"Scrap Hound","level":3,"arena":"Ruined City","style":"Fast pouncing beast"},
 {"id":"riot_captain","name":"Riot Captain","level":8,"arena":"Ruined City","style":"Shield rush and reinforcements"},
 {"id":"glacier_knight","name":"Glacier Knight","level":13,"arena":"Frozen Pass","style":"Ice-lance duelist"},
 {"id":"whiteout_wraith","name":"Whiteout Wraith","level":18,"arena":"Frozen Pass","style":"Blinking frost caster"},
 {"id":"spore_tyrant","name":"Spore Tyrant","level":23,"arena":"Blighted Wilds","style":"Poison clouds and root traps"},
 {"id":"thorn_matron","name":"Thorn Matron","level":28,"arena":"Blighted Wilds","style":"Vine snares and seed bursts"},
 {"id":"siege_breaker","name":"Siege Breaker","level":33,"arena":"Stormfront Citadel","style":"Armoured charging brute"},
 {"id":"tempest_harrier","name":"Tempest Harrier","level":38,"arena":"Stormfront Citadel","style":"Aerial dive attacks"},
 {"id":"rift_stalker","name":"Rift Stalker","level":43,"arena":"Abyssal Depths","style":"Teleport ambushes"},
 {"id":"soul_collector","name":"Soul Collector","level":48,"arena":"Abyssal Depths","style":"Soul projectiles and summons"},
 {"id":"paradox_knight","name":"Paradox Knight","level":53,"arena":"Throne Beyond Time","style":"Time-slowing counters"},
 {"id":"null_harbinger","name":"Null Harbinger","level":57,"arena":"Throne Beyond Time","style":"Gravity wells and void beams"}
]

const ELITE_ENEMIES := [
 {"id":"bulwark","name":"Bulwark","trait":"Heavy shield; vulnerable from behind"},
 {"id":"stalker","name":"Stalker","trait":"Flanks and performs a marked lunge"},
 {"id":"hex_caster","name":"Hex Caster","trait":"Ranged curses and area denial"},
 {"id":"demolitionist","name":"Demolitionist","trait":"Plants timed explosive charges"},
 {"id":"war_beast","name":"War Beast","trait":"Armoured rushes and knockback"}
]

static func chapter_for_level(level: int) -> Dictionary:
 for chapter in CHAPTERS:
  if level >= chapter.levels[0] and level <= chapter.levels[1]:
   return chapter
 return {}

static func boss_for_level(level: int) -> Dictionary:
 for encounter in BOSS_ENCOUNTERS:
  if encounter.level == level:
   return encounter
 return {}

static func mini_boss_for_level(level: int) -> Dictionary:
 for mini_boss in MINI_BOSSES:
  if mini_boss.level == level:
   return mini_boss
 return {}
