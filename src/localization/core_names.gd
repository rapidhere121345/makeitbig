extends RefCounted
## Save records retain the catalog name, ID, and protocol. Only the name
## shown on expedition receipts and in the Proxy Bay is shortened.
const TITLES := {
	"near_enemy_horizon":"Near Sight",
	"marking_prism":"Mark Prism",
	"direct_gait":"Advance Boots",
	"distance_keeping_gait":"Backstep Boots",
	"single_key_execution":"Bow Trigger",
	"short_trace_memory":"Target Memory",
}

const EFFECT := {
	"near_enemy_horizon":"Aims at the nearest foe.",
	"marking_prism":"Favors elites and Ember Mages.",
	"direct_gait":"Closes in and holds ground.",
	"distance_keeping_gait":"Steps back if foes get close.",
	"single_key_execution":"Fires Piercing Arrow when ready.",
	"short_trace_memory":"Keeps the target and last action.",
}
