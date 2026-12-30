#if defined _l4d2_vote_kick_included_
    #endinput
#endif
#define _l4d2_vote_kick_included_

/**
 * Called when a vote to kick a player passes, right before the player is kicked. The player may
 * have already left the server during the vote.
 *
 * @param steamId    SteamID64 of the player
 */
forward void L4D2VoteKick_OnKicked(const char[] steamId);
