#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <left4dhooks>
#include <sdktools_sound>
#include <l4d2util_constants>
#include <builtinvotes>
#include <colors>
#include <ripext>

#define MAX_STR_LEN 30
#define ADMIN_OVERRIDE "sm_mix_admin"

#define COND_HAS_ALREADY_VOTED 0
#define COND_NEED_MORE_VOTES 1
#define COND_START_MIX 2
#define COND_START_MIX_ADMIN 3
#define COND_NO_PLAYERS 4

#define STATE_FIRST_CAPT 0
#define STATE_SECOND_CAPT 1
#define STATE_NO_MIX 2
#define STATE_PICK_TEAMS 3
#define STATE_RANKING 4

#define RANKING_MIX_PATH "/api/community/mix"
#define RANKING_URL_CVAR "playstats_url"
#define RANKING_TOKEN_CVAR "playstats_token"
#define RANKING_AUTHORIZATION_HEADER "Authorization"
#define RANKING_CONTENT_TYPE_HEADER "Content-Type"
#define RANKING_CONTENT_TYPE_LOWERCASE_HEADER "content-type"
#define RANKING_JSON_CONTENT_TYPE "json"
#define RANKING_PLAYERS_KEY "players"
#define RANKING_SURVIVORS_KEY "survivors"
#define RANKING_INFECTED_KEY "infected"
#define RANKING_URL_LENGTH 256
#define RANKING_TOKEN_LENGTH 256
#define RANKING_ENDPOINT_LENGTH 512
#define RANKING_CONTENT_TYPE_LENGTH 64
#define RANKING_LINE_LENGTH 512
#define RANKING_SHORT_NAME 12
#define RANKING_SHORT_NAME_BIG_TEAMS 9
#define RANKING_BIG_TEAM 5
#define RANKING_TEAM_NAMES_BYTES 180
#define RANKING_UNRANKED_NAMES_BYTES 110
#define RANKING_TEAM_SEPARATOR "\x01 | \x03"
#define RANKING_UNRANKED_SEPARATOR "\x01 | \x05"
#define RANKING_TIMEOUT 15
#define RANKING_ASSIGN_DELAY 0.5
#define RANKING_ASSIGN_INTERVAL 0.3
#define RANKING_FINISH_DELAY 1.0

ConVar g_cvStartVotes,
       g_cvAdditionalPlayersAfterMix,
       g_cvKickSpecsBlockTime,
       g_cvAbandonBanTime,
       g_cvAbandonWarningTime,
       g_cvAbandonUntilLive,
       g_cvAbandonReturnTime,
       g_cvAbandonCountKicks,
       g_cvCaptainVoteDuration,
       g_cvPickTime;

Menu g_mMixMenu;

StringMap g_smVoteResults,
          g_smSwapWhitelist,
          g_smPlayers,
          g_smAbandoners,
          g_smDraftedPlayers,
          g_smPendingReturns,
          g_smRankingVoteResults;

ArrayList g_alRankingSurvivors,
          g_alRankingInfected;

int g_iCurrentState = STATE_NO_MIX,
    g_iMixCallsCount = 0,
    g_iRequiredStartVotes = 0,
    g_iMaxVoteCount = 0,
    g_iPickCount = 0,
    g_iSurvivorsPick = 0,
    g_iRankingCallsCount = 0,
    g_iRankingRequest = 0,
    g_iRankingAssigned = 0,
    g_iDraft = 0,
    g_iAbandonedDraft = 0;

bool g_bRankingRequestPending = false,
     g_bWaitingForLive = false;

float g_fMixEndedTime = 0.0,
      g_fPickStartedAt = 0.0;

char g_sCurrentMaxVotedCaptainAuthId[MAX_STR_LEN],
     g_sSurvivorCaptainAuthId[MAX_STR_LEN],
     g_sInfectedCaptainAuthId[MAX_STR_LEN];

bool g_bIsMixAllowed = false;

int g_iMixVoteEligible = 0;

bool g_bMixVoteResolved = true;

char g_sVoteSurvivorCaptainAuthId[MAX_STR_LEN],
     g_sVoteInfectedCaptainAuthId[MAX_STR_LEN];

Handle g_hMixStartedForward,
       g_hMixStoppedForward,
       g_hCaptainVoteTimer,
       g_hMixVote;

public Plugin myinfo =
{
    name = "L4D2 Mix Manager",
    author = "Luckylock (co-author: Altair Sossai)",
    description = "Provides ability to pick captains and teams through menus",
    version = "5.3.0",
    url = "https://github.com/LuckyServ/"
};

public void OnPluginStart()
{
    LoadTranslations("l4d2_mix.phrases");
    LoadTranslations("common.phrases");

    g_cvStartVotes = CreateConVar("l4d2_mix_start_votes", "2", "Number of votes required to start a mix", FCVAR_NOTIFY, true, 1.0, true, 8.0);
    g_cvAdditionalPlayersAfterMix = CreateConVar("l4d2_mix_additional_players_after_mix", "2", "Additional players required to vote after each mix starts before the game goes live (0 disables)", FCVAR_NOTIFY, true, 0.0);
    g_cvKickSpecsBlockTime = CreateConVar("l4d2_mix_kickspecs_block_time", "40", "Seconds after a mix ends during which sm_kickspecs stays blocked (0 disables)", FCVAR_NOTIFY, true, 0.0);
    g_cvAbandonBanTime = CreateConVar("l4d2_mix_abandon_ban_time", "30", "Minutes a player is banned when they abandon a mix for a second time (0 disables the ban)", FCVAR_NOTIFY, true, 0.0);
    g_cvAbandonWarningTime = CreateConVar("l4d2_mix_abandon_warning_time", "360", "Minutes the warning of the first abandoned mix stays valid; abandoning another mix within them gets the player banned", FCVAR_NOTIFY, true, 1.0);
    g_cvAbandonUntilLive = CreateConVar("l4d2_mix_abandon_until_live", "1", "Whether leaving after the teams are picked and before the game goes live counts as abandoning the mix (0 = only while the teams are being picked)", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvAbandonReturnTime = CreateConVar("l4d2_mix_abandon_return_time", "120", "Seconds a player who left after the teams were picked has to come back before it counts as abandoning the mix (0 = counts right away)", FCVAR_NOTIFY, true, 0.0);
    g_cvAbandonCountKicks = CreateConVar("l4d2_mix_abandon_count_kicks", "0", "Whether a player kicked from the server counts as abandoning the mix", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvCaptainVoteDuration = CreateConVar("l4d2_mix_captain_vote_duration", "20", "How many seconds the captain proposal vote stays open when a player starts a mix by name", FCVAR_NOTIFY, true, 5.0);
    g_cvPickTime = CreateConVar("l4d2_mix_pick_time", "60", "Seconds a captain has for each pick; after them one of the available players is drawn (0 = no limit)", FCVAR_NOTIFY, true, 0.0);
    g_iRequiredStartVotes = Clamp(g_cvStartVotes.IntValue, 1, Slots());

    RegConsoleCmd("sm_mix", Cmd_MixStart, "Mix command");
    RegConsoleCmd("sm_rmix", Cmd_RankingMixStart, "Starts a mix with teams balanced by the community ranking");
    RegAdminCmd("sm_stopmix", Cmd_MixStop, ADMFLAG_CHANGEMAP, "Mix command");

    AddCommandListener(PlayerJoinTeam_CallBack, "jointeam");
    AddCommandListener(PlayerSpectate_CallBack, "sm_spectate");
    AddCommandListener(PlayerSpectate_CallBack, "sm_spec");
    AddCommandListener(PlayerSpectate_CallBack, "sm_s");
    AddCommandListener(KickSpecs_CallBack, "sm_kickspecs");

    HookEvent("player_team", Event_PlayerTeam);
    HookEvent("player_disconnect", Event_PlayerDisconnect, EventHookMode_Pre);

    g_smVoteResults = new StringMap();
    g_smSwapWhitelist = new StringMap();
    g_smPlayers = new StringMap();
    g_smAbandoners = new StringMap();
    g_smDraftedPlayers = new StringMap();
    g_smPendingReturns = new StringMap();
    g_smRankingVoteResults = new StringMap();
    g_alRankingSurvivors = new ArrayList(ByteCountToCells(MAX_STR_LEN));
    g_alRankingInfected = new ArrayList(ByteCountToCells(MAX_STR_LEN));
    g_hMixStartedForward = CreateGlobalForward("OnMixStarted", ET_Event);
    g_hMixStoppedForward = CreateGlobalForward("OnMixStopped", ET_Event);
    
    PrecacheSound("buttons/blip1.wav");
}

/* =============================================================================
 * SourceMod lifecycle callbacks
 * ========================================================================== */

public void OnMapStart()
{
    g_bIsMixAllowed = true;
    g_bWaitingForLive = false;
    CancelRankingRequest();
    ResetMixVoteProgress();
    StopMix();
}

public void OnRoundIsLive()
{
    g_bIsMixAllowed = false;
    g_bWaitingForLive = false;
    CancelRankingRequest();
    ResetMixVoteProgress();
    StopMix();
}

public void OnClientAuthorized(int client, const char[] auth)
{
    char authId[MAX_STR_LEN];

    if (!IsFakeClient(client) && GetClientAuthId(client, AuthId_SteamID64, authId, MAX_STR_LEN))
        g_smPendingReturns.Remove(authId);
}

public void OnClientPutInServer(int client)
{
    char authId[MAX_STR_LEN];

    if (g_iCurrentState != STATE_NO_MIX && IsHuman(client))
    {
        GetClientAuthId(client, AuthId_SteamID64, authId, MAX_STR_LEN);
        ChangeClientTeamEx(client, L4D2Team_Spectator);
    }
}

// OnClientDisconnect also runs for everyone on a map change, when nobody is leaving
void Event_PlayerDisconnect(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));

    if (client < 1)
        return;

    if (g_iCurrentState != STATE_NO_MIX && IsClientInPlayers(client))
    {
        HandleMixAbandon(client);
        StopMix();
    }
    else if (g_bWaitingForLive)
        HandleLeftBeforeLive(client);
}

/* =============================================================================
 * Commands (sm_mix / sm_stopmix)
 * ========================================================================== */

bool IsMixAdmin(int client)
{
    return CheckCommandAccess(client, ADMIN_OVERRIDE, ADMFLAG_CHANGEMAP, true);
}

Action Cmd_MixStart(int client, int args)
{
    if (TeamSize() == 1)
    {
        CPrintToChat(client, "%t %t", "MixTag", "UnavailableOneVsOne");
        return Plugin_Handled;
    }

    if (g_iCurrentState != STATE_NO_MIX)
    {
        CPrintToChat(client, "%t %t", "MixTag", "AlreadyStarted");
        return Plugin_Handled;
    } 
    if (g_bRankingRequestPending)
    {
        CPrintToChat(client, "%t %t", "MixTag", "RankingRequestInProgress");
        return Plugin_Handled;
    }
    
    if (!g_bIsMixAllowed || !IsNewGame())
    {
        CPrintToChat(client, "%t %t", "MixTag", "NotAllowedLive");
        return Plugin_Handled;
    }

    if (g_hMixVote != null)
    {
        CPrintToChat(client, "%t %t", "MixTag", "MixVoteInProgress");
        return Plugin_Handled;
    }

    if (args >= 1 && IsMixAdmin(client))
    {
        char survivorAuthId[MAX_STR_LEN];
        char infectedAuthId[MAX_STR_LEN];

        if (args >= 2)
        {
            if (!ValidateCaptainPair(client, survivorAuthId, infectedAuthId, MAX_STR_LEN))
                return Plugin_Handled;

            CPrintToChatAll("%t %t", "MixTag", "StartedByAdmin", client);
            StartMixWithCaptains(survivorAuthId, infectedAuthId);

            return Plugin_Handled;
        }

        if (!ResolveCaptainByName(client, 1, survivorAuthId, MAX_STR_LEN))
            return Plugin_Handled;

        if (!SavePlayers())
        {
            CPrintToChat(client, "%t %t", "MixTag", "JoinTeams");
            return Plugin_Handled;
        }

        CPrintToChatAll("%t %t", "MixTag", "StartedByAdmin", client);

        BeginMix();

        if (AssignFirstCaptain(survivorAuthId, 0))
            StartCaptainVote();

        return Plugin_Handled;
    }

    if (GetClientTeam(client) == L4D2Team_Spectator && !IsMixAdmin(client))
    {
        CPrintToChat(client, "%t %t", "MixTag", "SpectatorCannotStart");
        return Plugin_Handled;
    }

    if (args >= 2)
    {
        char survivorAuthId[MAX_STR_LEN];
        char infectedAuthId[MAX_STR_LEN];

        if (!ValidateCaptainPair(client, survivorAuthId, infectedAuthId, MAX_STR_LEN))
            return Plugin_Handled;

        StartCaptainProposalVote(client, survivorAuthId, infectedAuthId);
        return Plugin_Handled;
    }

    int mixConditions = GetMixConditionsAfterVote(client);

    if (mixConditions == COND_START_MIX || mixConditions == COND_START_MIX_ADMIN)
    {
        if (mixConditions == COND_START_MIX_ADMIN)
            CPrintToChatAll("%t %t", "MixTag", "StartedByAdmin", client);
        else
        {
            CPrintToChatAll("%t %t", "MixTag", "VoteCast", client);
            CPrintToChatAll("%t %t", "MixTag", "StartedByVote");
        }

        BeginMix();
        StartCaptainVote();
    }
    else if (mixConditions == COND_NEED_MORE_VOTES)
        CPrintToChatAll("%t %t", "MixTag", "VoteProgress", client, g_iRequiredStartVotes - g_iMixCallsCount);
    else if (mixConditions == COND_HAS_ALREADY_VOTED)
        CPrintToChat(client, "%t %t", "MixTag", "AlreadyVoted");
    else if (mixConditions == COND_NO_PLAYERS)
        CPrintToChat(client, "%t %t", "MixTag", "JoinTeams");

    return Plugin_Handled;
}

Action Cmd_MixStop(int client, int args)
{
    if (g_iCurrentState != STATE_NO_MIX)
    {
        StopMix();
        CPrintToChatAll("%t %t", "MixTag", "StoppedByAdmin", client);
    }
    else
        CPrintToChat(client, "%t %t", "MixTag", "NotStarted");
    return Plugin_Handled;
}

bool ValidateCaptainPair(int client, char[] survivorAuthId, char[] infectedAuthId, int maxlen)
{
    if (!ResolveCaptainByName(client, 1, survivorAuthId, maxlen))
        return false;

    if (!ResolveCaptainByName(client, 2, infectedAuthId, maxlen))
        return false;

    if (StrEqual(survivorAuthId, infectedAuthId))
    {
        CPrintToChat(client, "%t %t", "MixTag", "SameCaptainTwice");
        return false;
    }

    if (!SavePlayers())
    {
        CPrintToChat(client, "%t %t", "MixTag", "JoinTeams");
        return false;
    }

    return true;
}

bool ResolveCaptainByName(int client, int argIndex, char[] authId, int maxlen)
{
    char name[MAX_STR_LEN];
    GetCmdArg(argIndex, name, sizeof(name));

    int target = FindTargetByExactName(name);

    if (target == -1)
        target = FindTargetByNamePrefix(name);

    if (target == -1)
        target = FindTarget(client, name, true, false);

    if (target <= 0)
        return false;

    if (!IsSurvivor(target) && !IsInfected(target))
    {
        CPrintToChat(client, "%t %t", "MixTag", "CaptainNotPlaying", target);
        return false;
    }

    GetClientAuthId(target, AuthId_SteamID64, authId, maxlen);

    return true;
}

int FindTargetByExactName(const char[] name)
{
    int target = -1;
    char clientName[MAX_NAME_LENGTH];

    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i) || IsFakeClient(i))
            continue;

        GetClientName(i, clientName, sizeof(clientName));

        if (!StrEqual(clientName, name, false))
            continue;

        if (target != -1)
            return -1;

        target = i;
    }

    return target;
}

int FindTargetByNamePrefix(const char[] name)
{
    int target = -1;
    char clientName[MAX_NAME_LENGTH];

    for (int i = 1; i <= MaxClients; i++)
    {
        if (!IsClientInGame(i) || IsFakeClient(i))
            continue;

        GetClientName(i, clientName, sizeof(clientName));

        if (StrContains(clientName, name, false) != 0)
            continue;

        if (target != -1)
            return -1;

        target = i;
    }

    return target;
}

/* =============================================================================
 * Mix start / stop
 * ========================================================================== */

void BeginMix()
{
    g_iCurrentState = STATE_FIRST_CAPT;
    StartMix();

    g_smSwapWhitelist.Clear();
    SwapAllPlayersToSpec();

    g_iMixCallsCount = 0;
    g_smVoteResults.Clear();
    ResetRankingVotes();
    g_iMaxVoteCount = 0;
    strcopy(g_sCurrentMaxVotedCaptainAuthId, MAX_STR_LEN, " ");
    g_iPickCount = 0;
}

void StartCaptainVote()
{
    if (Menu_Initialise())
    {
        Menu_AddAllSpectators();
        Menu_DisplayToAllSpecs();
    }

    g_hCaptainVoteTimer = CreateTimer(11.0, Menu_StateHandler, _, TIMER_REPEAT);
}

void StartMixWithCaptains(const char[] survivorAuthId, const char[] infectedAuthId)
{
    BeginMix();

    if (AssignFirstCaptain(survivorAuthId, 0))
        AssignSecondCaptain(infectedAuthId, 0);
}

void StartCaptainProposalVote(int client, const char[] survivorAuthId, const char[] infectedAuthId)
{
    int[] players = new int[MaxClients];
    g_iMixVoteEligible = 0;

    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsSurvivor(i) || IsInfected(i))
            players[g_iMixVoteEligible++] = i;
    }

    g_hMixVote = CreateBuiltinVote(MixVoteActionHandler, BuiltinVoteType_Custom_YesNo, BuiltinVoteAction_Cancel | BuiltinVoteAction_VoteEnd | BuiltinVoteAction_End);

    if (g_hMixVote == null)
        return;

    int survivor = GetClientFromAuthId(survivorAuthId);
    int infected = GetClientFromAuthId(infectedAuthId);

    char survivorName[MAX_NAME_LENGTH];
    char infectedName[MAX_NAME_LENGTH];
    GetClientName(survivor, survivorName, sizeof(survivorName));
    GetClientName(infected, infectedName, sizeof(infectedName));

    char title[128];
    FormatEx(title, sizeof(title), "%T", "CaptainVoteTitle", LANG_SERVER, survivorName, infectedName);
    SetBuiltinVoteArgument(g_hMixVote, title);
    SetBuiltinVoteInitiator(g_hMixVote, BUILTINVOTES_SERVER_INDEX);
    SetBuiltinVoteResultCallback(g_hMixVote, MixVoteResultHandler);

    strcopy(g_sVoteSurvivorCaptainAuthId, MAX_STR_LEN, survivorAuthId);
    strcopy(g_sVoteInfectedCaptainAuthId, MAX_STR_LEN, infectedAuthId);
    g_bMixVoteResolved = false;

    if (!DisplayBuiltinVote(g_hMixVote, players, g_iMixVoteEligible, g_cvCaptainVoteDuration.IntValue))
    {
        CloseHandle(g_hMixVote);
        g_hMixVote = null;
        ResetMixVote();
        return;
    }

    CPrintToChatAll("%t %t", "MixTag", "CaptainVoteProposed", client, survivor, infected);
}

void MixVoteActionHandler(Handle vote, BuiltinVoteAction action, int param1, int param2)
{
    switch (action)
    {
        case BuiltinVoteAction_End:
        {
            if (vote == g_hMixVote)
                g_hMixVote = null;

            CloseHandle(vote);
        }

        case BuiltinVoteAction_Cancel:
        {
            if (!g_bMixVoteResolved)
            {
                g_bMixVoteResolved = true;
                DisplayBuiltinVoteFail(vote, BuiltinVoteFail_Generic);
            }
        }
    }
}

bool AreCaptainsAndTeamsReady(const char[] survivorAuthId, const char[] infectedAuthId)
{
    int survivor = GetClientFromAuthId(survivorAuthId);
    int infected = GetClientFromAuthId(infectedAuthId);

    if (survivor <= 0 || infected <= 0)
        return false;

    if (!IsSurvivor(survivor) && !IsInfected(survivor))
        return false;

    if (!IsSurvivor(infected) && !IsInfected(infected))
        return false;

    return SavePlayers();
}

void MixVoteResultHandler(Handle vote, int num_votes, int num_clients, const int[][] client_info, int num_items, const int[][] item_info)
{
    if (g_bMixVoteResolved)
        return;

    g_bMixVoteResolved = true;

    int yesVotes = 0;

    for (int i = 0; i < num_items; i++)
    {
        if (item_info[i][BUILTINVOTEINFO_ITEM_INDEX] == BUILTINVOTES_VOTE_YES)
        {
            yesVotes = item_info[i][BUILTINVOTEINFO_ITEM_VOTES];
            break;
        }
    }

    if (yesVotes * 2 <= g_iMixVoteEligible)
    {
        DisplayBuiltinVoteFail(vote, BuiltinVoteFail_Loses);
        CPrintToChatAll("%t %t", "MixTag", "CaptainVoteFailed");
        return;
    }

    char survivorAuthId[MAX_STR_LEN];
    char infectedAuthId[MAX_STR_LEN];
    strcopy(survivorAuthId, MAX_STR_LEN, g_sVoteSurvivorCaptainAuthId);
    strcopy(infectedAuthId, MAX_STR_LEN, g_sVoteInfectedCaptainAuthId);

    if (!AreCaptainsAndTeamsReady(survivorAuthId, infectedAuthId))
    {
        DisplayBuiltinVoteFail(vote, BuiltinVoteFail_Generic);
        CPrintToChatAll("%t %t", "MixTag", "CaptainVotePlayerLeft");
        return;
    }

    char message[128];
    FormatEx(message, sizeof(message), "%T", "CaptainVotePass", LANG_SERVER);
    DisplayBuiltinVotePass(vote, message);

    CPrintToChatAll("%t %t", "MixTag", "StartedByVote");
    StartMixWithCaptains(survivorAuthId, infectedAuthId);
}

void StartMix()
{
    g_bWaitingForLive = false;

    FakeClientCommandAll("sm_hide");
    Call_StartForward(g_hMixStartedForward);
    Call_Finish();
    EmitSoundToAll("buttons/blip1.wav"); 
}

void StopMix()
{
    if (g_iCurrentState != STATE_NO_MIX)
        g_fMixEndedTime = GetEngineTime();

    g_iCurrentState = STATE_NO_MIX;
    FakeClientCommandAll("sm_show");
    Call_StartForward(g_hMixStoppedForward);
    Call_Finish();

    Handle captainVoteTimer = g_hCaptainVoteTimer;

    g_hCaptainVoteTimer = null;

    if (captainVoteTimer != null)
        KillTimer(captainVoteTimer);

    g_iMixCallsCount = 0;

    if (g_smVoteResults != null)
        g_smVoteResults.Clear();

    if (g_smSwapWhitelist != null)
        g_smSwapWhitelist.Clear();

    ResetMixVote();
}

void ResetMixVote()
{
    g_bMixVoteResolved = true;

    if (g_hMixVote != null)
    {
        g_hMixVote = null;

        if (IsBuiltinVoteInProgress())
            CancelBuiltinVote();
    }

    g_iMixVoteEligible = 0;
    strcopy(g_sVoteSurvivorCaptainAuthId, MAX_STR_LEN, "");
    strcopy(g_sVoteInfectedCaptainAuthId, MAX_STR_LEN, "");
}

void ResetMixVoteProgress()
{
    g_iMixCallsCount = 0;
    g_iRequiredStartVotes = Clamp(g_cvStartVotes.IntValue, 1, Slots());

    if (g_smVoteResults != null)
        g_smVoteResults.Clear();

    ResetRankingVotes();
}

void IncreaseRequiredStartVotes()
{
    g_iRequiredStartVotes = Clamp(g_iRequiredStartVotes + g_cvAdditionalPlayersAfterMix.IntValue, 1, Slots());
}

void HandleMixAbandon(int client)
{
    char authId[MAX_STR_LEN];
    char ip[64];
    int banTime = g_cvAbandonBanTime.IntValue;

    if (banTime <= 0 || IsIgnoredKick(client) || !GetClientAuthId(client, AuthId_SteamID64, authId, MAX_STR_LEN))
    {
        CPrintToChatAll("%t %t", "MixTag", "PlayerLeft", client);
        return;
    }

    if (!HasAbandonWarning(authId))
    {
        g_smAbandoners.SetValue(authId, GetTime());
        CPrintToChatAll("%t %t", "MixTag", "PlayerLeftWarning", client, banTime);
        return;
    }

    g_smAbandoners.Remove(authId);

    bool hasIp = GetClientIP(client, ip, sizeof(ip));

    BanClient(client, banTime, BANFLAG_AUTHID, "Abandoned the mix", "Abandoned the mix", "l4d2_mix");

    if (hasIp)
        BanIdentity(ip, banTime, BANFLAG_IP, "Abandoned the mix", "l4d2_mix");

    CPrintToChatAll("%t %t", "MixTag", "PlayerLeftBan", client, banTime);
}

bool IsIgnoredKick(int client)
{
    return IsClientInKickQueue(client) && !g_cvAbandonCountKicks.BoolValue;
}

bool HasAbandonWarning(const char[] authId)
{
    int warnedAt;

    return g_smAbandoners.GetValue(authId, warnedAt)
        && GetTime() - warnedAt < g_cvAbandonWarningTime.IntValue * 60;
}

void StartWaitingForLive()
{
    if (!g_cvAbandonUntilLive.BoolValue || g_cvAbandonBanTime.IntValue <= 0)
        return;

    delete g_smDraftedPlayers;
    g_smDraftedPlayers = g_smSwapWhitelist.Clone();
    g_iDraft++;
    g_bWaitingForLive = true;
}

void HandleLeftBeforeLive(int client)
{
    char authId[MAX_STR_LEN];

    if (IsFakeClient(client) || IsIgnoredKick(client)
        || !GetClientAuthId(client, AuthId_SteamID64, authId, MAX_STR_LEN)
        || !g_smDraftedPlayers.ContainsKey(authId))
        return;

    char steamId[MAX_STR_LEN];
    char ip[64];
    char name[MAX_NAME_LENGTH];
    int userId = GetClientUserId(client);
    int returnTime = g_cvAbandonReturnTime.IntValue;

    GetClientAuthId(client, AuthId_Steam2, steamId, sizeof(steamId));
    GetClientIP(client, ip, sizeof(ip));
    GetClientName(client, name, sizeof(name));

    // The user id tells this departure from a later one of the same player
    g_smPendingReturns.SetValue(authId, userId);

    DataPack pack;
    CreateDataTimer(float(returnTime), Timer_ReturnExpired, pack);
    pack.WriteCell(g_iDraft);
    pack.WriteCell(userId);
    pack.WriteCell(GetTime());
    pack.WriteString(authId);
    pack.WriteString(steamId);
    pack.WriteString(ip);
    pack.WriteString(name);

    if (returnTime > 0)
        CPrintToChatAll("%t %t", "MixTag", "PlayerLeftBeforeLive", client, returnTime);
}

Action Timer_ReturnExpired(Handle timer, DataPack pack)
{
    char authId[MAX_STR_LEN];
    char steamId[MAX_STR_LEN];
    char ip[64];
    char name[MAX_NAME_LENGTH];

    pack.Reset();
    int draft = pack.ReadCell();
    int userId = pack.ReadCell();
    int leftAt = pack.ReadCell();
    pack.ReadString(authId, sizeof(authId));
    pack.ReadString(steamId, sizeof(steamId));
    pack.ReadString(ip, sizeof(ip));
    pack.ReadString(name, sizeof(name));

    int pendingUserId;

    if (!g_smPendingReturns.GetValue(authId, pendingUserId) || pendingUserId != userId)
        return Plugin_Stop;

    g_smPendingReturns.Remove(authId);

    int banTime = g_cvAbandonBanTime.IntValue;

    // Only the first player to abandon counts: the others leave because the mix fell apart
    if (banTime <= 0 || draft == g_iAbandonedDraft)
        return Plugin_Stop;

    g_iAbandonedDraft = draft;

    if (draft == g_iDraft)
        g_bWaitingForLive = false;

    if (!HasAbandonWarning(authId))
    {
        g_smAbandoners.SetValue(authId, leftAt);
        CPrintToChatAll("%t %t", "MixTag", "PlayerAbandonedWarning", name, banTime);
        return Plugin_Stop;
    }

    g_smAbandoners.Remove(authId);

    BanIdentity(steamId, banTime, BANFLAG_AUTHID, "Abandoned the mix", "l4d2_mix");

    if (ip[0] != '\0')
        BanIdentity(ip, banTime, BANFLAG_IP, "Abandoned the mix", "l4d2_mix");

    CPrintToChatAll("%t %t", "MixTag", "PlayerAbandonedBan", name, banTime);

    return Plugin_Stop;
}

Action Cmd_RankingMixStart(int client, int args)
{
    if (client == 0)
        return Plugin_Handled;

    if (TeamSize() == 1)
    {
        CPrintToChat(client, "%t %t", "MixTag", "UnavailableOneVsOne");
        return Plugin_Handled;
    }

    if (g_iCurrentState != STATE_NO_MIX)
    {
        CPrintToChat(client, "%t %t", "MixTag", "AlreadyStarted");
        return Plugin_Handled;
    }

    if (g_bRankingRequestPending)
    {
        CPrintToChat(client, "%t %t", "MixTag", "RankingRequestInProgress");
        return Plugin_Handled;
    }

    if (!g_bIsMixAllowed || !IsNewGame())
    {
        CPrintToChat(client, "%t %t", "MixTag", "NotAllowedLive");
        return Plugin_Handled;
    }

    if (g_hMixVote != null)
    {
        CPrintToChat(client, "%t %t", "MixTag", "MixVoteInProgress");
        return Plugin_Handled;
    }

    if (GetClientTeam(client) == L4D2Team_Spectator && !IsMixAdmin(client))
    {
        CPrintToChat(client, "%t %t", "MixTag", "SpectatorCannotStart");
        return Plugin_Handled;
    }

    int mixConditions = GetRankingMixConditionsAfterVote(client);

    if (mixConditions == COND_START_MIX_ADMIN)
    {
        CPrintToChatAll("%t %t", "MixTag", "StartedByAdmin", client);
        RequestRankingMix();
    }
    else if (mixConditions == COND_START_MIX)
    {
        CPrintToChatAll("%t %t", "MixTag", "RankingVoteCast", client);
        RequestRankingMix();
    }
    else if (mixConditions == COND_NEED_MORE_VOTES)
        CPrintToChatAll("%t %t", "MixTag", "RankingVoteProgress", client, g_iRequiredStartVotes - g_iRankingCallsCount);
    else if (mixConditions == COND_HAS_ALREADY_VOTED)
        CPrintToChat(client, "%t %t", "MixTag", "RankingAlreadyVoted");
    else if (mixConditions == COND_NO_PLAYERS)
        CPrintToChat(client, "%t %t", "MixTag", "JoinTeams");

    return Plugin_Handled;
}

int GetRankingMixConditionsAfterVote(int client)
{
    bool dummy = false;
    char clientAuthId[MAX_STR_LEN];
    GetClientAuthId(client, AuthId_SteamID64, clientAuthId, MAX_STR_LEN);
    bool hasVoted = g_smRankingVoteResults.GetValue(clientAuthId, dummy);

    if (!SavePlayers())
        return COND_NO_PLAYERS;

    if (IsMixAdmin(client))
        return COND_START_MIX_ADMIN;

    if (hasVoted)
        return COND_HAS_ALREADY_VOTED;

    g_iRankingCallsCount++;

    if (g_iRankingCallsCount >= g_iRequiredStartVotes)
        return COND_START_MIX;

    g_smRankingVoteResults.SetValue(clientAuthId, true);
    return COND_NEED_MORE_VOTES;
}

void ResetRankingVotes()
{
    g_iRankingCallsCount = 0;

    if (g_smRankingVoteResults != null)
        g_smRankingVoteResults.Clear();
}

void CancelRankingRequest()
{
    g_bRankingRequestPending = false;
    g_iRankingRequest++;
}

void RequestRankingMix()
{
    ResetRankingVotes();

    char url[RANKING_URL_LENGTH];
    char token[RANKING_TOKEN_LENGTH];

    if (!ReadRankingSettings(url, sizeof(url), token, sizeof(token)))
    {
        CPrintToChatAll("%t %t", "MixTag", "RankingUnavailable");
        return;
    }

    char endpoint[RANKING_ENDPOINT_LENGTH];
    FormatEx(endpoint, sizeof(endpoint), "%s%s", url, RANKING_MIX_PATH);

    JSONArray players = new JSONArray();
    StringMapSnapshot snapshot = g_smPlayers.Snapshot();
    char authId[MAX_STR_LEN];

    for (int i = 0; i < snapshot.Length; i++)
    {
        snapshot.GetKey(i, authId, sizeof(authId));
        players.PushString(authId);
    }

    delete snapshot;

    JSONObject body = new JSONObject();
    body.Set(RANKING_PLAYERS_KEY, players);
    delete players;

    HTTPRequest request = new HTTPRequest(endpoint);
    request.SetHeader(RANKING_AUTHORIZATION_HEADER, "%s", token);
    request.Timeout = RANKING_TIMEOUT;

    g_iRankingRequest++;
    g_bRankingRequestPending = true;

    CPrintToChatAll("%t %t", "MixTag", "RankingStarting");
    request.Post(body, OnRankingMixResponse, g_iRankingRequest);

    delete body;
}

bool ReadRankingSettings(char[] url, int urlLength, char[] token, int tokenLength)
{
    ConVar urlCvar = FindConVar(RANKING_URL_CVAR);
    ConVar tokenCvar = FindConVar(RANKING_TOKEN_CVAR);

    if (urlCvar == null || tokenCvar == null)
        return false;

    urlCvar.GetString(url, urlLength);
    tokenCvar.GetString(token, tokenLength);
    TrimString(url);
    TrimString(token);

    int length = strlen(url);

    while (length > 0 && url[length - 1] == '/')
    {
        length--;
        url[length] = '\0';
    }

    return length > 0 && token[0] != '\0';
}

void OnRankingMixResponse(HTTPResponse response, any request, const char[] error)
{
    if (request != g_iRankingRequest || !g_bRankingRequestPending)
        return;

    g_bRankingRequestPending = false;

    if (g_iCurrentState != STATE_NO_MIX || !g_bIsMixAllowed || !IsNewGame() || g_hMixVote != null)
    {
        CPrintToChatAll("%t %t", "MixTag", "RankingCancelled");
        return;
    }

    if (error[0] != '\0' || !RankingHasJson(response))
    {
        LogError("Ranking mix request failed (status %d): %s", response.Status, error);
        CPrintToChatAll("%t %t", "MixTag", "RankingUnavailable");
        return;
    }

    JSONObject data = view_as<JSONObject>(response.Data);

    if (response.Status == HTTPStatus_Conflict)
    {
        ShowUnrankedPlayers(data);
        return;
    }

    if (response.Status != HTTPStatus_OK)
    {
        LogError("Ranking mix request failed with status %d", response.Status);
        CPrintToChatAll("%t %t", "MixTag", "RankingUnavailable");
        return;
    }

    g_alRankingSurvivors.Clear();
    g_alRankingInfected.Clear();

    if (!SavePlayers()
        || !ReadRankingTeam(data, RANKING_SURVIVORS_KEY, g_alRankingSurvivors)
        || !ReadRankingTeam(data, RANKING_INFECTED_KEY, g_alRankingInfected))
    {
        CPrintToChatAll("%t %t", "MixTag", "RankingCancelled");
        return;
    }

    StartRankingMix();
}

bool RankingHasJson(HTTPResponse response)
{
    char contentType[RANKING_CONTENT_TYPE_LENGTH];

    bool found = response.GetHeader(RANKING_CONTENT_TYPE_HEADER, contentType, sizeof(contentType))
        || response.GetHeader(RANKING_CONTENT_TYPE_LOWERCASE_HEADER, contentType, sizeof(contentType));

    return found && StrContains(contentType, RANKING_JSON_CONTENT_TYPE, false) != -1;
}

bool ReadRankingTeam(JSONObject data, const char[] key, ArrayList team)
{
    if (data == null || !data.HasKey(key))
        return false;

    JSONArray ids = view_as<JSONArray>(data.Get(key));

    if (ids == null)
        return false;

    char authId[MAX_STR_LEN];
    bool dummy;
    bool valid = ids.Length == TeamSize();

    for (int i = 0; valid && i < ids.Length; i++)
    {
        ids.GetString(i, authId, sizeof(authId));
        valid = g_smPlayers.GetValue(authId, dummy) && team.FindString(authId) == -1;
        team.PushString(authId);
    }

    delete ids;

    return valid;
}

void ShowUnrankedPlayers(JSONObject data)
{
    char names[RANKING_LINE_LENGTH];

    if (data != null && data.HasKey(RANKING_PLAYERS_KEY))
    {
        JSONArray ids = view_as<JSONArray>(data.Get(RANKING_PLAYERS_KEY));
        char authId[MAX_STR_LEN];
        char name[MAX_NAME_LENGTH];
        int maxBytes = NameByteLimit(RANKING_UNRANKED_NAMES_BYTES, ids.Length, RANKING_UNRANKED_SEPARATOR);

        for (int i = 0; i < ids.Length; i++)
        {
            ids.GetString(i, authId, sizeof(authId));

            int client = GetClientFromAuthId(authId);

            if (client <= 0)
                continue;

            ShortClientName(client, RANKING_SHORT_NAME, maxBytes, name, sizeof(name));
            AppendName(names, sizeof(names), name, RANKING_UNRANKED_SEPARATOR);
        }

        delete ids;
    }

    CPrintToChatAll("%t %t", "MixTag", "RankingUnranked", names);
}

void StartRankingMix()
{
    g_iCurrentState = STATE_RANKING;
    StartMix();

    g_smSwapWhitelist.Clear();
    g_iMixCallsCount = 0;
    g_smVoteResults.Clear();
    ResetRankingVotes();
    g_iRankingAssigned = 0;

    SwapAllPlayersToSpec();

    CreateTimer(RANKING_ASSIGN_DELAY, Timer_AssignRankingPlayer, g_iRankingRequest);
}

Action Timer_AssignRankingPlayer(Handle timer, any request)
{
    if (request != g_iRankingRequest || g_iCurrentState != STATE_RANKING)
        return Plugin_Stop;

    int survivors = g_alRankingSurvivors.Length;
    int total = survivors + g_alRankingInfected.Length;

    if (g_iRankingAssigned >= total)
    {
        CreateTimer(RANKING_FINISH_DELAY, Timer_FinishRankingMix, request);
        return Plugin_Stop;
    }

    char authId[MAX_STR_LEN];
    bool survivor = g_iRankingAssigned < survivors;

    if (survivor)
        g_alRankingSurvivors.GetString(g_iRankingAssigned, authId, sizeof(authId));
    else
        g_alRankingInfected.GetString(g_iRankingAssigned - survivors, authId, sizeof(authId));

    if (!SwapPlayerToTeam(authId, survivor ? L4D2Team_Survivor : L4D2Team_Infected, 0))
    {
        CPrintToChatAll("%t %t", "MixTag", "RankingSwapFailed");
        StopMix();
        return Plugin_Stop;
    }

    g_iRankingAssigned++;
    CreateTimer(RANKING_ASSIGN_INTERVAL, Timer_AssignRankingPlayer, request);

    return Plugin_Stop;
}

Action Timer_FinishRankingMix(Handle timer, any request)
{
    if (request != g_iRankingRequest || g_iCurrentState != STATE_RANKING)
        return Plugin_Stop;

    if (!IsRankingTeamInPlace(g_alRankingSurvivors, L4D2Team_Survivor) || !IsRankingTeamInPlace(g_alRankingInfected, L4D2Team_Infected))
    {
        CPrintToChatAll("%t %t", "MixTag", "RankingSwapFailed");
        StopMix();
        return Plugin_Stop;
    }

    char survivors[RANKING_LINE_LENGTH];
    char infected[RANKING_LINE_LENGTH];
    RankingTeamNames(g_alRankingSurvivors, survivors, sizeof(survivors));
    RankingTeamNames(g_alRankingInfected, infected, sizeof(infected));

    CPrintToChatAll("%t %t", "MixTag", "RankingSurvivors", survivors);
    CPrintToChatAll("%t %t", "MixTag", "RankingInfected", infected);

    IncreaseRequiredStartVotes();
    StartWaitingForLive();
    StopMix();

    return Plugin_Stop;
}

bool IsRankingTeamInPlace(ArrayList team, int expectedTeam)
{
    char authId[MAX_STR_LEN];

    for (int i = 0; i < team.Length; i++)
    {
        team.GetString(i, authId, sizeof(authId));

        int client = GetClientFromAuthId(authId);

        if (client <= 0)
            return false;

        if (GetClientTeam(client) != expectedTeam && (!ChangeClientTeamEx(client, expectedTeam) || GetClientTeam(client) != expectedTeam))
            return false;
    }

    return true;
}

void RankingTeamNames(ArrayList team, char[] names, int maxlength)
{
    char authId[MAX_STR_LEN];
    char name[MAX_NAME_LENGTH];
    int maxChars = TeamSize() >= RANKING_BIG_TEAM ? RANKING_SHORT_NAME_BIG_TEAMS : RANKING_SHORT_NAME;
    int maxBytes = NameByteLimit(RANKING_TEAM_NAMES_BYTES, team.Length, RANKING_TEAM_SEPARATOR);

    names[0] = '\0';

    for (int i = 0; i < team.Length; i++)
    {
        team.GetString(i, authId, sizeof(authId));

        int client = GetClientFromAuthId(authId);

        if (client <= 0)
            continue;

        ShortClientName(client, maxChars, maxBytes, name, sizeof(name));
        AppendName(names, maxlength, name, RANKING_TEAM_SEPARATOR);
    }
}

// Bytes each name may take so that every name and separator fit in the budget
// of the line, whatever the characters of the names.
int NameByteLimit(int budget, int count, const char[] separator)
{
    if (count <= 1)
        return budget;

    return (budget - strlen(separator) * (count - 1)) / count;
}

void AppendName(char[] names, int maxlength, const char[] name, const char[] separator)
{
    if (names[0] != '\0')
        StrCat(names, maxlength, separator);

    StrCat(names, maxlength, name);
}

// Cuts the name after maxChars characters (not bytes, so accents and symbols
// count once) and never past maxBytes, without breaking a UTF-8 character
// and without adding anything at the end.
void ShortClientName(int client, int maxChars, int maxBytes, char[] name, int maxlength)
{
    GetClientName(client, name, maxlength);
    ReplaceString(name, maxlength, "{", "(");
    ReplaceString(name, maxlength, "}", ")");

    int length = strlen(name);
    int cut = length;
    int chars = 0;

    for (int i = 0; i < length; i++)
    {
        if ((name[i] & 0xC0) == 0x80)
            continue;

        if (chars == maxChars)
        {
            cut = i;
            break;
        }

        chars++;
    }

    if (cut > maxBytes)
    {
        cut = maxBytes;

        while (cut > 0 && (name[cut] & 0xC0) == 0x80)
            cut--;
    }

    while (cut > 1 && name[cut - 1] == ' ')
        cut--;

    name[cut] = '\0';
}

/* =============================================================================
 * Start vote counting
 * ========================================================================== */

int GetMixConditionsAfterVote(int client)
{
    bool dummy = false;
    char clientAuthId[MAX_STR_LEN];
    GetClientAuthId(client, AuthId_SteamID64, clientAuthId, MAX_STR_LEN);
    bool hasVoted = g_smVoteResults.GetValue(clientAuthId, dummy);

    if (!SavePlayers())
        return COND_NO_PLAYERS;

    if (IsMixAdmin(client))
        return COND_START_MIX_ADMIN;
    else if (hasVoted)
        return COND_HAS_ALREADY_VOTED;
    else if (++g_iMixCallsCount >= g_iRequiredStartVotes)
        return COND_START_MIX; 
    else
    {
        g_smVoteResults.SetValue(clientAuthId, true);
        return COND_NEED_MORE_VOTES;
    }
}

bool SavePlayers()
{
    char clientAuthId[MAX_STR_LEN];

    g_smPlayers.Clear();

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsSurvivor(client))
            GetClientAuthId(client, AuthId_SteamID64, clientAuthId, MAX_STR_LEN);
        else if (IsInfected(client))
            GetClientAuthId(client, AuthId_SteamID64, clientAuthId, MAX_STR_LEN);

        if (IsSurvivor(client) || IsInfected(client))
            g_smPlayers.SetValue(clientAuthId, true);
    }

    return g_smPlayers.Size == Slots();
}

/* =============================================================================
 * Captain & team picking (state machine)
 * ========================================================================== */

bool AssignFirstCaptain(const char[] authId, int numVotes)
{
    if (SwapPlayerToTeam(authId, L4D2Team_Survivor, numVotes))
    {
        strcopy(g_sSurvivorCaptainAuthId, MAX_STR_LEN, authId);
        g_iCurrentState = STATE_SECOND_CAPT;
        return true;
    }

    CPrintToChatAll("%t %t", "MixTag", "FirstCaptainNotFound");
    StopMix();
    return false;
}

bool AssignSecondCaptain(const char[] authId, int numVotes)
{
    if (SwapPlayerToTeam(authId, L4D2Team_Infected, numVotes))
    {
        strcopy(g_sInfectedCaptainAuthId, MAX_STR_LEN, authId);
        g_iCurrentState = STATE_PICK_TEAMS;
        CreateTimer(0.5, Menu_StateHandler);
        return true;
    }

    CPrintToChatAll("%t %t", "MixTag", "SecondCaptainNotFound");
    StopMix();
    return false;
}

Action Menu_StateHandler(Handle timer, any data)
{
    switch(g_iCurrentState)
    {
        case STATE_FIRST_CAPT:
        {
            int numVotes = 0;
            g_smVoteResults.GetValue(g_sCurrentMaxVotedCaptainAuthId, numVotes);
            g_smVoteResults.Clear();

            if (AssignFirstCaptain(g_sCurrentMaxVotedCaptainAuthId, numVotes))
            {
                g_iMaxVoteCount = 0;

                if (Menu_Initialise())
                {
                    Menu_AddAllSpectators();
                    Menu_DisplayToAllSpecs();
                }
            }

            strcopy(g_sCurrentMaxVotedCaptainAuthId, MAX_STR_LEN, " ");
        }

        case STATE_SECOND_CAPT:
        {
            int numVotes = 0;
            g_smVoteResults.GetValue(g_sCurrentMaxVotedCaptainAuthId, numVotes);
            g_smVoteResults.Clear();

            AssignSecondCaptain(g_sCurrentMaxVotedCaptainAuthId, numVotes);

            strcopy(g_sCurrentMaxVotedCaptainAuthId, MAX_STR_LEN, " ");
        }

        case STATE_PICK_TEAMS:
        {
            g_iSurvivorsPick = GetURandomInt() & 1;
            g_fPickStartedAt = GetEngineTime();
            CreateTimer(1.0, Menu_TeamPickHandler, _, TIMER_REPEAT);
        }
    }

    if (g_iCurrentState == STATE_NO_MIX || g_iCurrentState == STATE_PICK_TEAMS)
    {
        if (timer == g_hCaptainVoteTimer)
            g_hCaptainVoteTimer = null;

        return Plugin_Stop; 
    }
    else
        return Plugin_Handled;
}

Action Menu_TeamPickHandler(Handle timer)
{
    if (g_iCurrentState == STATE_PICK_TEAMS)
    {

        if (Menu_Initialise())
        {
            Menu_AddAllSpectators();
            int captain;

            if (g_iSurvivorsPick == 1)
               captain = GetClientFromAuthId(g_sSurvivorCaptainAuthId);
            else
               captain = GetClientFromAuthId(g_sInfectedCaptainAuthId);

            if (captain > 0)
            {
                if (GetSpectatorsCount() > 0)
                {
                    if (g_mMixMenu.ItemCount == 1)
                    {
                        char lastAuthId[MAX_STR_LEN];
                        g_mMixMenu.GetItem(0, lastAuthId, MAX_STR_LEN);
                        ProcessTeamPick(captain, lastAuthId, false);
                    }
                    else if (g_mMixMenu.ItemCount > 1 && IsPickTimeOver())
                    {
                        char drawnAuthId[MAX_STR_LEN];
                        g_mMixMenu.GetItem(GetRandomInt(0, g_mMixMenu.ItemCount - 1), drawnAuthId, MAX_STR_LEN);
                        ProcessTeamPick(captain, drawnAuthId, true);
                    }
                    else
                        g_mMixMenu.Display(captain, 1);
                }
                else
                {
                    CPrintToChatAll("%t %t", "MixTag", "NoSpectators");
                    StopMix();
                    return Plugin_Stop;
                }
            }
            else
            {
                CPrintToChatAll("%t %t", "MixTag", "CaptainNotFound");
                StopMix();
                return Plugin_Stop;
            }

            return Plugin_Continue;
        }
    }
    return Plugin_Stop;
}

bool IsPickTimeOver()
{
    return g_cvPickTime.FloatValue > 0.0 && SecondsToPick() <= 0;
}

int SecondsToPick()
{
    return RoundToCeil(g_fPickStartedAt + g_cvPickTime.FloatValue - GetEngineTime());
}

void ProcessTeamPick(int captain, const char[] authId, bool drawn)
{
    int team = GetClientTeamEx(captain);

    if (team == L4D2Team_Spectator || (team == L4D2Team_Infected && g_iSurvivorsPick == 1) || (team == L4D2Team_Survivor && g_iSurvivorsPick == 0))
    {
        CPrintToChatAll("%t %t", "MixTag", "CaptainWrongTeam", captain);
        StopMix();
        return;
    }

    if (SwapPlayerToTeam(authId, team, 0))
    {
        AnnouncePick(captain, GetClientFromAuthId(authId), drawn);
        g_fPickStartedAt = GetEngineTime();

        int requiredPicks = Slots() - 2;
        g_iPickCount++;
        if (g_iPickCount >= requiredPicks)
        {
            CPrintToChatAll("%t %t", "MixTag", "TeamsPicked");
            IncreaseRequiredStartVotes();
            StartWaitingForLive();
            StopMix();
        }
        else if (g_iPickCount != requiredPicks - 2)
            g_iSurvivorsPick = g_iSurvivorsPick == 1 ? 0 : 1;
    }
    else
    {
        CPrintToChatAll("%t %t", "MixTag", "PickedMemberNotFound");
        StopMix();
    }
}

void AnnouncePick(int captain, int player, bool drawn)
{
    if (drawn)
    {
        LogMessage("%L did not pick in %d seconds: %L was drawn", captain, g_cvPickTime.IntValue, player);
        CPrintToChatAll("%t %t", "MixTag", "PickDrawn", captain, player);
    }
    else if (g_iSurvivorsPick == 1)
        CPrintToChatAll("%t %t", "MixTag", "PickedSurvivors", player);
    else
        CPrintToChatAll("%t %t", "MixTag", "PickedInfected", player);
}

int Menu_MixHandler(Menu menu, MenuAction action, int param1, int param2)
{
    if (action == MenuAction_Display)
    {
        char title[128];

        switch (g_iCurrentState)
        {
            case STATE_FIRST_CAPT:
                FormatEx(title, sizeof(title), "%T", "MenuPickFirstCaptain", param1);

            case STATE_SECOND_CAPT:
                FormatEx(title, sizeof(title), "%T", "MenuPickSecondCaptain", param1);

            case STATE_PICK_TEAMS:
            {
                if (g_cvPickTime.FloatValue > 0.0)
                    FormatEx(title, sizeof(title), "%T", "MenuPickTeamMembersInTime", param1, SecondsToPick());
                else
                    FormatEx(title, sizeof(title), "%T", "MenuPickTeamMembers", param1);
            }
        }

        Panel panel = view_as<Panel>(param2);
        panel.SetTitle(title);
    }
    else if (action == MenuAction_Select)
    {
        if (g_iCurrentState == STATE_FIRST_CAPT || g_iCurrentState == STATE_SECOND_CAPT)
        {
            char authId[MAX_STR_LEN];
            menu.GetItem(param2, authId, MAX_STR_LEN);

            int candidate = GetClientFromAuthId(authId);

            if (candidate > 0)
                CPrintToChatAll("%t %t", "MixTag", "CaptainVoteCast", param1, candidate);

            int voteCount = 0;

            if (!g_smVoteResults.GetValue(authId, voteCount))
                voteCount = 0;

            g_smVoteResults.SetValue(authId, ++voteCount, true);

            if (voteCount > g_iMaxVoteCount)
            {
                strcopy(g_sCurrentMaxVotedCaptainAuthId, MAX_STR_LEN, authId);
                g_iMaxVoteCount = voteCount;
            }
        }
        else if (g_iCurrentState == STATE_PICK_TEAMS)
        {
            char authId[MAX_STR_LEN];
            menu.GetItem(param2, authId, MAX_STR_LEN);
            ProcessTeamPick(param1, authId, false);
        }
    }

    return 0;
}

/* =============================================================================
 * Menu building
 * ========================================================================== */

bool Menu_Initialise()
{
    if (g_iCurrentState == STATE_NO_MIX) return false;

    delete g_mMixMenu;

    g_mMixMenu = new Menu(Menu_MixHandler, MENU_ACTIONS_ALL);
    g_mMixMenu.ExitButton = false;

    switch(g_iCurrentState)
    {
        case STATE_FIRST_CAPT:
        {
            g_mMixMenu.SetTitle("%T", "MenuPickFirstCaptain", LANG_SERVER);
            return true;
        }

        case STATE_SECOND_CAPT:
        {
            g_mMixMenu.SetTitle("%T", "MenuPickSecondCaptain", LANG_SERVER);
            return true;
        }

        case STATE_PICK_TEAMS:
        {
            g_mMixMenu.SetTitle("%T", "MenuPickTeamMembers", LANG_SERVER);
            return true;
        }
    }

    delete g_mMixMenu;
    return false;
}

void Menu_AddAllSpectators()
{
    char clientName[MAX_STR_LEN];
    char clientId[MAX_STR_LEN];

    g_mMixMenu.RemoveAllItems();

    for (int client = 1; client <= MaxClients; ++client)
    {
        if (IsClientSpec(client) && IsClientInPlayers(client))
        {
            GetClientAuthId(client, AuthId_SteamID64, clientId, MAX_STR_LEN);
            GetClientName(client, clientName, MAX_STR_LEN);
            g_mMixMenu.AddItem(clientId, clientName);
        }  
    }
}

void Menu_DisplayToAllSpecs()
{
    for (int client = 1; client <= MaxClients; ++client)
    {
        if (IsClientSpec(client) && IsClientInPlayers(client))
            g_mMixMenu.Display(client, 10);
    }
}

/* =============================================================================
 * Team-change enforcement
 * ========================================================================== */

Action PlayerJoinTeam_CallBack(int client, const char[] command, int argc)
{
    if (g_iCurrentState == STATE_NO_MIX || argc < 1 || !IsHuman(client))
        return Plugin_Continue;

    char cmdArgBuffer[MAX_STR_LEN];
    GetCmdArg(1, cmdArgBuffer, MAX_STR_LEN);
    int newTeam = StringToInt(cmdArgBuffer);

    if (newTeam != GetExpectedTeam(client))
    {
        if (newTeam != L4D2Team_Spectator)
            CPrintToChat(client, "%t %t", "MixTag", "JoinWithoutPick");

        return Plugin_Stop;
    }

    return Plugin_Continue;
}

Action PlayerSpectate_CallBack(int client, const char[] command, int argc)
{
    if (g_iCurrentState == STATE_NO_MIX || !IsHuman(client))
        return Plugin_Continue;

    if (GetExpectedTeam(client) != L4D2Team_Spectator)
        return Plugin_Stop;

    return Plugin_Continue;
}

Action KickSpecs_CallBack(int client, const char[] command, int argc)
{
    if (client == 0 || !IsHuman(client))
        return Plugin_Continue;

    if (g_iCurrentState != STATE_NO_MIX)
    {
        CPrintToChat(client, "%t %t", "MixTag", "KickSpecsDuringMix");
        return Plugin_Handled;
    }

    float blockTime = g_cvKickSpecsBlockTime.FloatValue;

    if (blockTime <= 0.0 || g_fMixEndedTime <= 0.0)
        return Plugin_Continue;

    float elapsed = GetEngineTime() - g_fMixEndedTime;

    if (elapsed < blockTime)
    {
        CPrintToChat(client, "%t %t", "MixTag", "KickSpecsCooldown", RoundToCeil(blockTime - elapsed));
        return Plugin_Handled;
    }

    return Plugin_Continue;
}

void Event_PlayerTeam(Event event, const char[] name, bool dontBroadcast)
{
    if (g_iCurrentState == STATE_NO_MIX || GetEventBool(event, "disconnect"))
        return;

    int client = GetClientOfUserId(GetEventInt(event, "userid"));

    if (client < 1 || !IsHuman(client))
        return;

    if (GetEventInt(event, "team") != GetExpectedTeam(client))
        RequestFrame(Frame_EnforceTeam, GetEventInt(event, "userid"));
}

void Frame_EnforceTeam(any userId)
{
    if (g_iCurrentState == STATE_NO_MIX)
        return;

    int client = GetClientOfUserId(userId);

    if (client < 1 || !IsHuman(client))
        return;

    int expectedTeam = GetExpectedTeam(client);

    if (GetClientTeam(client) != expectedTeam)
        ChangeClientTeamEx(client, expectedTeam);
}

int GetExpectedTeam(int client)
{
    char authId[MAX_STR_LEN];
    int assignedTeam;

    GetClientAuthId(client, AuthId_SteamID64, authId, MAX_STR_LEN);

    if (g_smSwapWhitelist.GetValue(authId, assignedTeam))
        return assignedTeam;

    return L4D2Team_Spectator;
}

/* =============================================================================
 * Team / player manipulation
 * ========================================================================== */

void SwapAllPlayersToSpec()
{
    for (int client = 1; client <= MaxClients; ++client)
    {
        if (IsClientInGame(client) && !IsFakeClient(client))
            ChangeClientTeamEx(client, L4D2Team_Spectator);
    }
}

bool SwapPlayerToTeam(const char[] authId, int team, int numVotes)
{
    int client = GetClientFromAuthId(authId);

    if (client <= 0)
        return false;

    g_smSwapWhitelist.SetValue(authId, team);

    if (!ChangeClientTeamEx(client, team))
    {
        g_smSwapWhitelist.Remove(authId);
        return false;
    }

    switch(g_iCurrentState)
    {
        case STATE_FIRST_CAPT:
        {
            if (numVotes > 0)
                CPrintToChatAll("%t %t", "MixTag", "FirstCaptain", client, numVotes);
            else
                CPrintToChatAll("%t %t", "MixTag", "FirstCaptainNoVotes", client);
        }

        case STATE_SECOND_CAPT:
        {
            if (numVotes > 0)
                CPrintToChatAll("%t %t", "MixTag", "SecondCaptain", client, numVotes);
            else
                CPrintToChatAll("%t %t", "MixTag", "SecondCaptainNoVotes", client);
        }
    }

    return true;
}

bool ChangeClientTeamEx(int client, int team)
{
    if (GetClientTeamEx(client) == team)
        return true;

    if (team != L4D2Team_Survivor)
    {
        ChangeClientTeam(client, team);
        return true;
    }
    else
    {
        int bot = FindSurvivorBot();

        if (bot > 0)
        {
            int flags = GetCommandFlags("sb_takecontrol");
            SetCommandFlags("sb_takecontrol", flags & ~FCVAR_CHEAT);
            FakeClientCommand(client, "sb_takecontrol");
            SetCommandFlags("sb_takecontrol", flags);
            return true;
        }
    }
    return false;
}

int FindSurvivorBot()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if(IsClientInGame(client) && IsFakeClient(client) && GetClientTeamEx(client) == L4D2Team_Survivor)
            return client;
    }
    return -1;
}

int GetClientFromAuthId(const char[] authId)
{
    char clientAuthId[MAX_STR_LEN];
    int client = 0;
    int i = 0;
    
    while (client == 0 && i < MaxClients)
    {
        ++i;

        if (IsClientInGame(i) && !IsFakeClient(i))
        {
            GetClientAuthId(i, AuthId_SteamID64, clientAuthId, MAX_STR_LEN); 

            if (StrEqual(authId, clientAuthId))
                client = i;
        }
    }

    return client;
}

/* =============================================================================
 * Helpers / predicates
 * ========================================================================== */

void FakeClientCommandAll(const char[] command)
{
    for (int client = 1; client <= MaxClients; ++client)
    {
        if (IsClientInGame(client) && !IsFakeClient(client))
            FakeClientCommand(client, command);
    }
}

bool IsClientInPlayers(int client)
{
    bool dummy;
    char clientAuthId[MAX_STR_LEN];
    GetClientAuthId(client, AuthId_SteamID64, clientAuthId, MAX_STR_LEN);
    return g_smPlayers.GetValue(clientAuthId, dummy);
}

bool IsClientSpec(int client)
{
    return IsClientInGame(client) && !IsFakeClient(client) && GetClientTeam(client) == 1;
}

int GetSpectatorsCount()
{
    int count = 0;

    for (int client = 1; client <= MaxClients; ++client)
    {
        if (IsClientSpec(client))
            ++count;
    }

    return count;
}

int GetClientTeamEx(int client)
{
    return GetClientTeam(client);
}

int Clamp(int value, int minimum, int maximum)
{
    if (value < minimum)
        return minimum;

    if (value > maximum)
        return maximum;

    return value;
}

int Slots()
{
    return TeamSize() * 2;
}

int TeamSize()
{
    return GetConVarInt(FindConVar("survivor_limit"));
}

bool IsSurvivor(int client)
{                                                                               
    return IsHuman(client)
        && GetClientTeam(client) == 2; 
}

bool IsInfected(int client)
{                                                                               
    return IsHuman(client)
        && GetClientTeam(client) == 3; 
}

bool IsHuman(int client)
{
    return IsClientInGame(client) && !IsFakeClient(client);
}

bool IsNewGame()
{
    return L4D2Direct_GetVSCampaignScore(0) == 0
        && L4D2Direct_GetVSCampaignScore(1) == 0;
}