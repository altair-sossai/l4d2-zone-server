#if defined _l4d2_early_victory_included_
    #endinput
#endif
#define _l4d2_early_victory_included_

/**
 * Called when a match is decided before its last map ends, right before the server changes to
 * another campaign.
 *
 * @param surrendered    True when a team gave up, false when the score could not change anymore
 */
forward void L4D2EarlyVictory_OnMatchDecided(bool surrendered);
