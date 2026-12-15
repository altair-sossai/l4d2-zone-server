#if defined _l4d2_early_victory_included
    #endinput
#endif
#define _l4d2_early_victory_included

#define EARLY_VICTORY_LIBRARY "l4d2_early_victory"

native bool EarlyVictory_IsEndingMatch();
native bool EarlyVictory_TakeQueuedMap(char[] map, int maxlength);

public SharedPlugin __pl_l4d2_early_victory =
{
    name = EARLY_VICTORY_LIBRARY,
    file = "l4d2_early_victory.smx",
#if defined REQUIRE_PLUGIN
    required = 1,
#else
    required = 0,
#endif
};

#if !defined REQUIRE_PLUGIN
public void __pl_l4d2_early_victory_SetNTVOptional()
{
    MarkNativeAsOptional("EarlyVictory_IsEndingMatch");
    MarkNativeAsOptional("EarlyVictory_TakeQueuedMap");
}
#endif
