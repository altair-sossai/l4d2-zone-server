#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <left4dhooks>
#include <readyup>
#include <colors>
#undef REQUIRE_PLUGIN
#include <l4d2_broadcast_accounts>
#define REQUIRE_PLUGIN

#define CHAMPIONSHIP_GAME_CVAR "l4d2_championship_game"
#define BROADCAST_ACCOUNTS_LIBRARY "l4d2_broadcast_accounts"
#define AFK_LIBRARY "l4d2_afk_to_spec"
#define MIX_ADMIN_OVERRIDE "sm_mix_admin"
#define WARNING_SOUND "buttons/blip1.wav"
#define CHECK_INTERVAL 1.0
#define RETURN_HINT_DELAY 2.0
#define STEAM_ID_LENGTH 64
#define AFK_TAG "{orange}[%t] {default}%t", "AfkToSpec"

ConVar g_cvNewGameTimeout;
ConVar g_cvOngoingGameTimeout;
ConVar g_cvAbsentTimeout;
ConVar g_cvAbsentWarning;
ConVar g_cvAbsentMixWait;
ConVar g_cvAwayBeforeMap;
ConVar g_cvSurvivorLimit;
ConVar g_cvInfectedLimit;

GlobalForward g_hMovedForward;
GlobalForward g_hReturnedForward;

StringMap g_smAwayPlayers;

float g_fLastActivity[MAXPLAYERS + 1];
float g_fEnteredAt[MAXPLAYERS + 1];
int g_iLastMouse[MAXPLAYERS + 1][2];
bool g_bShownUp[MAXPLAYERS + 1];
bool g_bWarned[MAXPLAYERS + 1];
bool g_bAway[MAXPLAYERS + 1];
bool g_bMoved[MAXPLAYERS + 1];
bool g_bLeaving[MAXPLAYERS + 1];
bool g_bShouldCheckAfk;
bool g_bBroadcastAccountsIsAvailable;

public Plugin myinfo =
{
    name = "L4D2 - AFK to Spectator",
    author = "Altair Sossai",
    description = "Moves AFK players to spectators during ready-up when another player is waiting, except in championship games",
    version = "1.3.0",
    url = "https://github.com/altair-sossai/l4d2-zone-server"
};

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    CreateNative("L4D2Afk_IsAway", Native_IsAway);
    CreateNative("L4D2Afk_IsPresent", Native_IsPresent);
    RegPluginLibrary(AFK_LIBRARY);

    return APLRes_Success;
}

public void OnAllPluginsLoaded()
{
    g_bBroadcastAccountsIsAvailable = LibraryExists(BROADCAST_ACCOUNTS_LIBRARY);
}

public void OnLibraryAdded(const char[] name)
{
    if (StrEqual(name, BROADCAST_ACCOUNTS_LIBRARY))
        g_bBroadcastAccountsIsAvailable = true;
}

public void OnLibraryRemoved(const char[] name)
{
    if (StrEqual(name, BROADCAST_ACCOUNTS_LIBRARY))
        g_bBroadcastAccountsIsAvailable = false;
}

public void OnPluginStart()
{
    LoadTranslations("l4d2_afk_to_spec.phrases");

    g_cvNewGameTimeout = CreateConVar(
        "l4d2_afk_to_spec_new_game_timeout",
        "180",
        "Seconds a player may remain AFK during ready-up when the score is 0-0",
        FCVAR_NOTIFY,
        true,
        1.0
    );

    g_cvOngoingGameTimeout = CreateConVar(
        "l4d2_afk_to_spec_ongoing_game_timeout",
        "360",
        "Seconds a player may remain AFK during ready-up after the game has started",
        FCVAR_NOTIFY,
        true,
        1.0
    );

    g_cvAbsentTimeout = CreateConVar(
        "l4d2_afk_to_spec_absent_timeout",
        "60",
        "Seconds a player on a team may stay without any sign since entering the first map of a new game (0 = only the new game timeout is used)",
        FCVAR_NOTIFY,
        true,
        0.0
    );

    g_cvAbsentWarning = CreateConVar(
        "l4d2_afk_to_spec_absent_warning",
        "30",
        "Seconds without any sign since entering the first map after which the player is warned (0 = no warning)",
        FCVAR_NOTIFY,
        true,
        0.0
    );

    g_cvAbsentMixWait = CreateConVar(
        "l4d2_afk_to_spec_absent_mix_wait",
        "120",
        "Seconds since an absent player entered the first map during which a mix cannot start without them (0 = the mix never waits)",
        FCVAR_NOTIFY,
        true,
        0.0
    );

    g_cvAwayBeforeMap = CreateConVar(
        "l4d2_afk_to_spec_away_before_map",
        "600",
        "Seconds without any sign before the map changes for a player to start the next one as away, without taking a slot (0 = off)",
        FCVAR_NOTIFY,
        true,
        0.0
    );

    g_cvSurvivorLimit = FindConVar("survivor_limit");
    g_cvInfectedLimit = FindConVar("z_max_player_zombies");

    g_hMovedForward = new GlobalForward("L4D2Afk_OnMovedToSpectator", ET_Ignore, Param_Cell);
    g_hReturnedForward = new GlobalForward("L4D2Afk_OnReturned", ET_Ignore, Param_Cell);
    g_smAwayPlayers = new StringMap();

    HookEvent("player_team", PlayerTeam_Event, EventHookMode_Post);
    HookEvent("player_disconnect", PlayerDisconnect_Event, EventHookMode_Pre);

    AddCommandListener(Sign_Callback, "Vote");
    AddCommandListener(Sign_Callback, "menuselect");
    AddCommandListener(Mix_Callback, "sm_mix");
    AddCommandListener(Mix_Callback, "sm_rmix");

    CreateTimer(CHECK_INTERVAL, CheckAfk_Timer, _, TIMER_REPEAT);

    g_bShouldCheckAfk = IsInReady();

    for (int client = 1; client <= MaxClients; client++)
        EnterMap(client);
}

public void OnMapStart()
{
    PrecacheSound(WARNING_SOUND);
}

public void OnClientPutInServer(int client)
{
    g_bLeaving[client] = false;
    g_bAway[client] = WasAwayBeforeMap(client);

    if (g_bAway[client])
        LogMessage("%L was already away before the map changed", client);

    EnterMap(client);
}

public void OnReadyUpInitiate()
{
    g_bShouldCheckAfk = true;

    for (int client = 1; client <= MaxClients; client++)
        EnterMap(client);
}

public void OnRoundIsLive()
{
    g_bShouldCheckAfk = false;
}

public void OnMapEnd()
{
    g_bShouldCheckAfk = false;
}

// Also runs for everyone on a map change, when nobody is leaving
public void OnClientDisconnect(int client)
{
    if (!g_bLeaving[client])
        RememberIfAway(client);

    g_fLastActivity[client] = 0.0;
    g_iLastMouse[client][0] = 0;
    g_iLastMouse[client][1] = 0;
    g_bAway[client] = false;
    g_bLeaving[client] = false;
}

void PlayerDisconnect_Event(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0)
        g_bLeaving[client] = true;
}

void PlayerTeam_Event(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (!IsHumanClient(client))
        return;

    if (g_bShouldCheckAfk)
        ResetActivity(client);

    int team = event.GetInt("team");

    if (g_bShownUp[client] || (team != L4D_TEAM_SURVIVOR && team != L4D_TEAM_INFECTED))
        return;

    g_fEnteredAt[client] = GetEngineTime();
    g_bWarned[client] = false;
}

public void OnPlayerRunCmdPost(int client, int buttons, int impulse, const float vel[3], const float angles[3], int weapon, int subtype, int cmdnum, int tickcount, int seed, const int mouse[2])
{
    if (!IsHumanClient(client))
        return;

    if (mouse[0] != g_iLastMouse[client][0] || mouse[1] != g_iLastMouse[client][1])
    {
        g_iLastMouse[client][0] = mouse[0];
        g_iLastMouse[client][1] = mouse[1];
        RegisterSign(client);
    }
    else if (buttons || impulse)
    {
        RegisterSign(client);
    }
}

public Action OnClientSayCommand(int client, const char[] command, const char[] args)
{
    if (IsHumanClient(client))
        RegisterSign(client);

    return Plugin_Continue;
}

Action Sign_Callback(int client, const char[] command, int args)
{
    if (IsHumanClient(client))
        RegisterSign(client);

    return Plugin_Continue;
}

Action Mix_Callback(int client, const char[] command, int args)
{
    if (!IsHumanClient(client) || !IsNewMapReadyUp() || CheckCommandAccess(client, MIX_ADMIN_OVERRIDE, ADMFLAG_CHANGEMAP, true))
        return Plugin_Continue;

    int absent = 0;
    int longest = 0;

    for (int player = 1; player <= MaxClients; player++)
    {
        int remaining = SecondsMixWaitsFor(player);
        if (remaining <= longest)
            continue;

        longest = remaining;
        absent = player;
    }

    if (absent == 0)
        return Plugin_Continue;

    LogMessage("%L asked for a mix, which waits %d seconds for %L", client, longest, absent);
    CPrintToChat(client, AFK_TAG, "MixWaiting", absent, longest);

    return Plugin_Stop;
}

Action CheckAfk_Timer(Handle timer)
{
    if (!g_bShouldCheckAfk || IsChampionshipGame())
        return Plugin_Continue;

    bool newMap = IsNewMapReadyUp();

    if (newMap)
        WarnAbsentPlayers();

    if (!TeamsAreFull())
        return Plugin_Continue;

    int waiting = CountWaitingSpectators();
    if (waiting == 0)
        return Plugin_Continue;

    float timeout = IsNewGame()
        ? g_cvNewGameTimeout.FloatValue
        : g_cvOngoingGameTimeout.FloatValue;

    MoveAfkPlayersToSpectator(timeout, newMap, waiting);

    return Plugin_Continue;
}

void WarnAbsentPlayers()
{
    float warning = g_cvAbsentWarning.FloatValue;
    float timeout = g_cvAbsentTimeout.FloatValue;

    if (warning <= 0.0 || timeout <= 0.0)
        return;

    float now = GetEngineTime();

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsHumanClient(client) || !IsPlaying(client) || g_bShownUp[client] || g_bWarned[client])
            continue;

        if (now - g_fEnteredAt[client] < warning)
            continue;

        g_bWarned[client] = true;
        LogMessage("%L gave no sign for %.0f seconds and was warned", client, now - g_fEnteredAt[client]);

        EmitSoundToClient(client, WARNING_SOUND);
        PrintHintText(client, "%t", "AbsentHint");
        CPrintToChat(client, AFK_TAG, "AbsentWarning");
    }
}

// Never moves more players than the spectators who can take their slots
void MoveAfkPlayersToSpectator(float timeout, bool newMap, int waiting)
{
    float now = GetEngineTime();

    for (int client = 1; client <= MaxClients && waiting > 0; client++)
    {
        if (!IsHumanClient(client) || !IsPlaying(client))
            continue;

        bool absent = newMap && HasGivenNoSign(client);
        float afkTime = now - g_fLastActivity[client];

        if (!absent && afkTime < timeout)
            continue;

        waiting--;
        g_bAway[client] = true;
        g_bMoved[client] = true;

        LogMessage("%L was moved to the spectators: %s for %.0f seconds", client, absent ? "no sign since entering" : "away", absent ? now - g_fEnteredAt[client] : afkTime);
        ChangeClientTeam(client, L4D_TEAM_SPECTATOR);

        if (absent)
            CPrintToChatAll(AFK_TAG, "AbsentMovedToSpectator", client, RoundToFloor(now - g_fEnteredAt[client]));
        else
            CPrintToChatAll(AFK_TAG, "MovedToSpectator", client, RoundToFloor(afkTime));

        Call_StartForward(g_hMovedForward);
        Call_PushCell(client);
        Call_Finish();
    }
}

void EnterMap(int client)
{
    ResetActivity(client);

    g_fEnteredAt[client] = GetEngineTime();
    g_bShownUp[client] = false;
    g_bWarned[client] = false;
    g_bMoved[client] = false;
}

void RegisterSign(int client)
{
    ResetActivity(client);
    g_bShownUp[client] = true;

    if (!g_bAway[client])
        return;

    bool newMap = IsNewMapReadyUp();

    g_bAway[client] = false;
    LogMessage("%L is back", client);

    if (!newMap)
        return;

    CreateTimer(RETURN_HINT_DELAY, ReturnHint_Timer, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);

    Call_StartForward(g_hReturnedForward);
    Call_PushCell(client);
    Call_Finish();
}

Action ReturnHint_Timer(Handle timer, any userId)
{
    int client = GetClientOfUserId(userId);

    if (IsHumanClient(client) && GetClientTeam(client) == L4D_TEAM_SPECTATOR && IsNewMapReadyUp())
        CPrintToChat(client, AFK_TAG, "ReturnHint");

    return Plugin_Stop;
}

void RememberIfAway(int client)
{
    char steamId[STEAM_ID_LENGTH];
    float limit = g_cvAwayBeforeMap.FloatValue;

    if (limit <= 0.0 || !IsHumanClient(client) || !GetClientAuthId(client, AuthId_SteamID64, steamId, sizeof(steamId)))
        return;

    if (g_bAway[client] || GetEngineTime() - g_fLastActivity[client] >= limit)
        g_smAwayPlayers.SetValue(steamId, true);
}

bool WasAwayBeforeMap(int client)
{
    char steamId[STEAM_ID_LENGTH];

    return !IsFakeClient(client)
        && GetClientAuthId(client, AuthId_SteamID64, steamId, sizeof(steamId), false)
        && g_smAwayPlayers.Remove(steamId);
}

bool HasGivenNoSign(int client)
{
    float timeout = g_cvAbsentTimeout.FloatValue;

    return timeout > 0.0
        && !g_bShownUp[client]
        && GetEngineTime() - g_fEnteredAt[client] >= timeout;
}

int SecondsMixWaitsFor(int client)
{
    if (!IsHumanClient(client) || IsBroadcastAccount(client))
        return 0;

    bool movedAway = g_bMoved[client] && g_bAway[client];
    bool absentOnTeam = IsPlaying(client) && !g_bShownUp[client];

    if (!movedAway && !absentOnTeam)
        return 0;

    return RoundToCeil(g_fEnteredAt[client] + g_cvAbsentMixWait.FloatValue - GetEngineTime());
}

bool IsAway(int client)
{
    return IsHumanClient(client)
        && IsNewMapReadyUp()
        && (g_bAway[client] || HasGivenNoSign(client));
}

int Native_IsAway(Handle plugin, int numParams)
{
    return IsAway(GetNativeCell(1));
}

bool IsPresent(int client)
{
    return IsHumanClient(client) && g_bShownUp[client] && !g_bAway[client];
}

int Native_IsPresent(Handle plugin, int numParams)
{
    return IsPresent(GetNativeCell(1));
}

bool TeamsAreFull()
{
    if (g_cvSurvivorLimit == null || g_cvInfectedLimit == null)
        return false;

    return CountHumanPlayers(L4D_TEAM_SURVIVOR) >= g_cvSurvivorLimit.IntValue
        && CountHumanPlayers(L4D_TEAM_INFECTED) >= g_cvInfectedLimit.IntValue;
}

int CountWaitingSpectators()
{
    int count = 0;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsHumanClient(client) || GetClientTeam(client) != L4D_TEAM_SPECTATOR)
            continue;

        if (!IsBroadcastAccount(client) && IsPresent(client))
            count++;
    }

    return count;
}

bool IsBroadcastAccount(int client)
{
    return g_bBroadcastAccountsIsAvailable && L4D2Broadcast_IsBroadcastAccount(client);
}

int CountHumanPlayers(int team)
{
    int count = 0;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsHumanClient(client) && GetClientTeam(client) == team)
            count++;
    }

    return count;
}

bool IsChampionshipGame()
{
    ConVar championshipGame = FindConVar(CHAMPIONSHIP_GAME_CVAR);

    return championshipGame != null && championshipGame.BoolValue;
}

bool IsNewGame()
{
    return L4D2Direct_GetVSCampaignScore(0) == 0
        && L4D2Direct_GetVSCampaignScore(1) == 0;
}

// The score is still 0-0 between the two halves of the first map, when the game is already running
bool IsNewMapReadyUp()
{
    return g_bShouldCheckAfk
        && !IsChampionshipGame()
        && IsNewGame()
        && !GameRules_GetProp("m_bInSecondHalfOfRound");
}

bool IsPlaying(int client)
{
    int team = GetClientTeam(client);
    return team == L4D_TEAM_SURVIVOR || team == L4D_TEAM_INFECTED;
}

bool IsHumanClient(int client)
{
    return client > 0
        && client <= MaxClients
        && IsClientInGame(client)
        && !IsFakeClient(client);
}

void ResetActivity(int client)
{
    g_fLastActivity[client] = GetEngineTime();
}
