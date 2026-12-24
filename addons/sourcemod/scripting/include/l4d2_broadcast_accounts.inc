#if defined _l4d2_broadcast_accounts_included_
	#endinput
#endif
#define _l4d2_broadcast_accounts_included_

/**
 * Returns whether the client is the Steam account that broadcasts the matches of this server,
 * as chosen on L4D2 PlayStats Hub. A plugin that counts or moves players leaves it out.
 * It is false until Steam confirms the account of the client.
 *
 * @param client	Client index
 * @return			True if the client is a broadcast account
 */
native bool L4D2Broadcast_IsBroadcastAccount(int client);

public SharedPlugin __pl_l4d2_broadcast_accounts =
{
	name = "l4d2_broadcast_accounts",
	file = "l4d2_broadcast_accounts.smx",
#if defined REQUIRE_PLUGIN
	required = 1,
#else
	required = 0,
#endif
};

#if !defined REQUIRE_PLUGIN
public void __pl_l4d2_broadcast_accounts_SetNTVOptional()
{
	MarkNativeAsOptional("L4D2Broadcast_IsBroadcastAccount");
}
#endif
