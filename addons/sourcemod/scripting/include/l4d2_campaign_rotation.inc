#if defined _l4d2_campaign_rotation_included
    #endinput
#endif
#define _l4d2_campaign_rotation_included

#define CAMPAIGN_ROTATION_LIBRARY "l4d2_campaign_rotation"

native bool CampaignRotation_IsAvailable();
native bool CampaignRotation_StartVote(int winnerCampaignTeam);
native bool CampaignRotation_IsRestricted(const char[] campaign);
native void CampaignRotation_RecordCompleted();

public SharedPlugin __pl_l4d2_campaign_rotation =
{
    name = CAMPAIGN_ROTATION_LIBRARY,
    file = "l4d2_campaign_rotation.smx",
#if defined REQUIRE_PLUGIN
    required = 1,
#else
    required = 0,
#endif
};

#if !defined REQUIRE_PLUGIN
public void __pl_l4d2_campaign_rotation_SetNTVOptional()
{
    MarkNativeAsOptional("CampaignRotation_IsAvailable");
    MarkNativeAsOptional("CampaignRotation_StartVote");
    MarkNativeAsOptional("CampaignRotation_IsRestricted");
    MarkNativeAsOptional("CampaignRotation_RecordCompleted");
}
#endif
