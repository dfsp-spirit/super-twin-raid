class_name CampaignCatalog
extends RefCounted

## Campaigns only reference level ids; level content lives in LevelCatalog.

const DEFAULT_CAMPAIGN_ID := "classic"

const CAMPAIGNS := {
	"classic": {
		"id": "classic",
		"display_name": "Classic",
		"levels": ["green_hills", "yellow_desert", "seascape"],
	},
}


static func get_campaign(campaign_id: String = DEFAULT_CAMPAIGN_ID) -> Dictionary:
	if CAMPAIGNS.has(campaign_id):
		return CAMPAIGNS[campaign_id]
	return CAMPAIGNS[DEFAULT_CAMPAIGN_ID]


static func level_sequence(campaign_id: String = DEFAULT_CAMPAIGN_ID) -> Array:
	return (get_campaign(campaign_id).get("levels", []) as Array).duplicate()
