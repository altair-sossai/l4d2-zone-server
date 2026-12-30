#if defined _l4d2_afk_to_spec_included_
	#endinput
#endif
#define _l4d2_afk_to_spec_included_

/**
 * Returns whether the player is away from the computer in the ready-up of a new game: moved to
 * spectators for being AFK, away since the previous map, or without any sign since entering the map.
 * It is false again at the first sign of the player: mouse, key, chat, vote or menu.
 *
 * @param client	Client index
 * @return			True if the player is away
 */
native bool L4D2Afk_IsAway(int client);

/**
 * Returns whether the player has given a sign in the current ready-up and was not moved to
 * spectators for being AFK since then, so is ready to take a slot.
 *
 * @param client	Client index
 * @return			True if the player is present
 */
native bool L4D2Afk_IsPresent(int client);

/**
 * Called after a player is moved to spectators for being AFK.
 *
 * @param client	Client index
 */
forward void L4D2Afk_OnMovedToSpectator(int client);

/**
 * Called when a player who was away gives a sign again.
 *
 * @param client	Client index
 */
forward void L4D2Afk_OnReturned(int client);

public SharedPlugin __pl_l4d2_afk_to_spec =
{
	name = "l4d2_afk_to_spec",
	file = "l4d2_afk_to_spec.smx",
#if defined REQUIRE_PLUGIN
	required = 1,
#else
	required = 0,
#endif
};

#if !defined REQUIRE_PLUGIN
public void __pl_l4d2_afk_to_spec_SetNTVOptional()
{
	MarkNativeAsOptional("L4D2Afk_IsAway");
	MarkNativeAsOptional("L4D2Afk_IsPresent");
}
#endif
