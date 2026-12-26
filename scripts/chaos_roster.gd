extends RefCounted
class_name ChaosRoster
## Canonical content roster for Stickman Chaos.

const FIGHTERS := [
 {"id":"vanguard","name":"Vanguard","role":"Balanced swordsman","hp":120,"damage":12,"speed":1.0,"skills":["Shield Break","Rising Cleave","Aegis Crash"]},
 {"id":"striker","name":"Striker","role":"Combo brawler","hp":105,"damage":14,"speed":1.12,"skills":["Rapid Fists","Cyclone Kick","Meteor Combo"]},
 {"id":"phantom","name":"Phantom","role":"Stealth assassin","hp":92,"damage":16,"speed":1.2,"skills":["Shadow Step","Backstab","Nightfall"]},
 {"id":"sentinel","name":"Sentinel","role":"Armoured defender","hp":155,"damage":10,"speed":0.82,"skills":["Bulwark","Ground Quake","Iron Verdict"]},
 {"id":"volt","name":"Volt","role":"Electric fighter","hp":108,"damage":13,"speed":1.08,"skills":["Arc Bolt","Chain Surge","Thunder Cage"]},
 {"id":"reaper","name":"Reaper","role":"Heavy scythe fighter","hp":118,"damage":17,"speed":0.91,"skills":["Harvest","Soul Pull","Grim Reversal"]},
 {"id":"velocity","name":"Velocity","role":"Speed specialist","hp":96,"damage":11,"speed":1.32,"skills":["Afterimage Dash","Crosswind","Sonic Break"]},
 {"id":"titan","name":"Titan","role":"Heavy bruiser","hp":180,"damage":18,"speed":0.72,"skills":["Earthshaker","Iron Fist","Colossus Slam"]},
 {"id":"tempest","name":"Tempest","role":"Wind-and-storm wielder","hp":110,"damage":14,"speed":1.04,"skills":["Gale Cutter","Cyclone Lift","Stormfall"]},
 {"id":"riftblade","name":"Riftblade","role":"Teleporting dual-blade duelist","hp":102,"damage":15,"speed":1.16,"skills":["Rift Dash","Twin Eclipse","Dimensional Rend"]}
]
const ALLIES := [
 {"id":"blade_ally","name":"Blade Ally","role":"Melee damage","hp":100,"damage":12,"skills":["Whirlwind Cut","Lunge","Blade Rush"]},
 {"id":"medic_ally","name":"Medic Ally","role":"Healing support","hp":115,"damage":4,"skills":["Pulse Heal","Field Recovery","Revival Wave"]},
 {"id":"guardian_ally","name":"Guardian Ally","role":"Tank and protection","hp":180,"damage":8,"skills":["Shield Bash","Team Barrier","Fortress Break"]},
 {"id":"ranger_ally","name":"Ranger Ally","role":"Ranged damage","hp":85,"damage":11,"skills":["Arrow Volley","Piercing Line","Explosive Shot"]},
 {"id":"engineer_ally","name":"Engineer Ally","role":"Turret and battlefield control","hp":95,"damage":8,"skills":["Deploy Sentry","Shock Mine","Overdrive Beacon"]},
 {"id":"shade_ally","name":"Shade Ally","role":"Flanking assassin","hp":88,"damage":15,"skills":["Vanish","Marked Execution","Phantom Pursuit"]}
]
const BOSSES := [
 {"id":"iron_warden","name":"Iron Warden","hp":900,"damage":22,"arena":"Foundry","phases":["Armoured strikes","Overload"]},
 {"id":"volt_tyrant","name":"Volt Tyrant","hp":820,"damage":25,"arena":"Power Plant","phases":["Lightning bolts","Storm field"]},
 {"id":"void_reaper","name":"Void Reaper","hp":780,"damage":28,"arena":"Rift Chapel","phases":["Shadow scythe","Void collapse"]},
 {"id":"frost_colossus","name":"Frost Colossus","hp":1100,"damage":24,"arena":"Frozen Pass","phases":["Ice projectiles","Glacial stomp"]},
 {"id":"ashen_overlord","name":"Ashen Overlord","hp":1050,"damage":27,"arena":"Ash Citadel","phases":["Flame waves","Meteor rain"]},
 {"id":"storm_empress","name":"Storm Empress","hp":880,"damage":29,"arena":"Sky Temple","phases":["Wind blades","Thunderstorm"]},
 {"id":"dreadmaw","name":"Dreadmaw","hp":1250,"damage":30,"arena":"Sunken Depths","phases":["Burrow ambush","Rending charge","Abyssal roar"]},
 {"id":"blood_duchess","name":"Blood Duchess","hp":980,"damage":32,"arena":"Crimson Ballroom","phases":["Blood lance","Sanguine clones","Crimson eclipse"]},
 {"id":"clockwork_behemoth","name":"Clockwork Behemoth","hp":1450,"damage":28,"arena":"Gearheart Foundry","phases":["Siege cannons","Gearstorm","Core meltdown"]},
 {"id":"abyssal_dragon","name":"Abyssal Dragon","hp":1800,"damage":36,"arena":"The Rift Throne","phases":["Void breath","Wing tempest","Worldbreaker"]}

 {"id":"bone_matriarch","name":"Bone Matriarch","hp":1320,"damage":33,"arena":"Catacomb Throne","phases":["Bone spear volleys","Raise the Fallen","Graveyard collapse"]},
 {"id":"sand_devourer","name":"Sand Devourer","hp":1380,"damage":31,"arena":"Buried Sun","phases":["Quicksand pull","Burrow eruption","Dune cyclone"]},
 {"id":"infernal_general","name":"Infernal General","hp":1520,"damage":35,"arena":"Obsidian Warfront","phases":["Hellblade assault","Commanding inferno","Siegebreaker"]},
 {"id":"mirror_revenant","name":"Mirror Revenant","hp":1480,"damage":37,"arena":"Hall of Reflections","phases":["Mirror doubles","Counterfeit assault","Shattered reality"]},
 {"id":"chaos_emperor","name":"Chaos Emperor","hp":2400,"damage":42,"arena":"Throne Beyond Time","phases":["Crown of Ruin","World distortion","Final Annihilation"]}
]
static func fighter_by_id(id: String) -> Dictionary:
 for entry in FIGHTERS:
  if entry.id == id: return entry
 return {}
static func ally_by_id(id: String) -> Dictionary:
 for entry in ALLIES:
  if entry.id == id: return entry
 return {}
static func boss_by_id(id: String) -> Dictionary:
 for entry in BOSSES:
  if entry.id == id: return entry
 return {}
