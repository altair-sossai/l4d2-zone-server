#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <left4dhooks>
#include <builtinvotes>
#include <colors>
#include <l4d2_vote_kick>

#define CHAMPIONSHIP_GAME_CVAR "l4d2_championship_game"
#define KICK_ALLOWED_CVAR "sv_vote_issue_kick_allowed"
#define STEAM_ID_LENGTH 32
#define KICK_TAG "{orange}[%t]{default} %t", "Tag"

ConVar g_cvPercentage;
ConVar g_cvCountTarget;
ConVar g_cvVoteDuration;
ConVar g_cvBlockMinutes;
ConVar g_cvCooldown;
ConVar g_cvKickAllowed;
ConVar g_cvSurvivorLimit;

GlobalForward g_hKickedForward;

StringMap g_hBlockedUntil;

// Who could vote, and on which team, when the vote started: leaving or changing teams is not a yes
int g_iVoterTeam[MAXPLAYERS + 1];
int g_iVoters[L4D_TEAM_INFECTED + 1];
int g_iNextVote[MAXPLAYERS + 1];

char g_sTargetSteamId[STEAM_ID_LENGTH];
char g_sTargetName[MAX_NAME_LENGTH];

public Plugin myinfo =
{
    name = "L4D2 - Vote Kick",
    author = "Altair Sossai",
    description = "Replaces the vote kick of the game with one that needs the majority of each team and keeps the player out for a few minutes",
    version = "1.0.0",
    url = "https://github.com/altair-sossai/l4d2-zone-server"
};

public void OnPluginStart()
{
    LoadTranslations("common.phrases");
    LoadTranslations("l4d2_vote_kick.phrases");

    g_hBlockedUntil = new StringMap();
    g_cvKickAllowed = FindConVar(KICK_ALLOWED_CVAR);
    g_cvSurvivorLimit = FindConVar("survivor_limit");
    g_hKickedForward = new GlobalForward("L4D2VoteKick_OnKicked", ET_Ignore, Param_String);

    g_cvPercentage = CreateConVar(
        "l4d2_vote_kick_percentage",
        "50",
        "The yes votes of each team must be more than this percentage of its players; who does not vote is not a yes",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        99.0
    );

    g_cvCountTarget = CreateConVar(
        "l4d2_vote_kick_count_target",
        "1",
        "1 = the player to be kicked votes and counts as one of the players of the team, 0 = is left out of the vote",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1.0
    );

    g_cvVoteDuration = CreateConVar(
        "l4d2_vote_kick_duration",
        "20",
        "Duration of the vote, in seconds",
        FCVAR_NOTIFY,
        true,
        5.0,
        true,
        60.0
    );

    g_cvBlockMinutes = CreateConVar(
        "l4d2_vote_kick_block_minutes",
        "5",
        "Minutes the kicked player cannot connect to this server (0 = can come back at once)",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        1440.0
    );

    g_cvCooldown = CreateConVar(
        "l4d2_vote_kick_cooldown",
        "180",
        "Seconds a player waits after starting a vote before starting another (0 = no wait)",
        FCVAR_NOTIFY,
        true,
        0.0
    );

    RegConsoleCmd("sm_kickvote", KickVoteCmd, "Votes to kick a player: sm_kickvote [player]");
    RegConsoleCmd("sm_expulsar", KickVoteCmd, "Votes to kick a player: sm_expulsar [player]");

    AddCommandListener(CallVote_Listener, "callvote");
}

// The game only offers its vote kick with this ConVar on. It belongs to this plugin, which never
// lets that vote start, so that the vote of the game stays off wherever the plugin is not loaded
public void OnConfigsExecuted()
{
    g_cvKickAllowed.BoolValue = true;
}

public void OnPluginEnd()
{
    g_cvKickAllowed.BoolValue = false;
}

public void OnClientConnected(int client)
{
    g_iNextVote[client] = 0;
}

public void OnClientDisconnect(int client)
{
    g_iVoterTeam[client] = 0;
}

public void OnClientAuthorized(int client, const char[] auth)
{
    if (IsFakeClient(client))
        return;

    char steamId[STEAM_ID_LENGTH];
    int blockedUntil;

    if (!GetClientAuthId(client, AuthId_SteamID64, steamId, sizeof(steamId)) || !g_hBlockedUntil.GetValue(steamId, blockedUntil))
        return;

    int remaining = blockedUntil - GetTime();

    if (remaining <= 0)
    {
        g_hBlockedUntil.Remove(steamId);
        return;
    }

    LogMessage("%L was kicked by vote and tried to come back %d seconds too early", client, remaining);
    KickClient(client, "%T", "StillBlocked", client, RoundToCeil(remaining / 60.0));
}

/* =============================================================================
 * Who asks for the vote
 * ========================================================================== */

// Plugin_Stop, and not Plugin_Handled, so that no other plugin answers a vote that is not of the game
Action CallVote_Listener(int client, const char[] command, int args)
{
    char type[32];
    GetCmdArg(1, type, sizeof(type));

    if (!StrEqual(type, "Kick", false))
        return Plugin_Continue;

    if (client == 0 || !IsClientInGame(client))
        return Plugin_Stop;

    // "<userid> <text>"
    char target[MAX_NAME_LENGTH];
    GetCmdArg(2, target, sizeof(target));

    // Other plugins still check in this frame whether the game can open a vote
    DataPack pack = new DataPack();
    pack.WriteCell(GetClientUserId(client));
    pack.WriteCell(StringToInt(target));
    RequestFrame(StartVote_Frame, pack);

    return Plugin_Stop;
}

void StartVote_Frame(DataPack pack)
{
    pack.Reset();
    int client = GetClientOfUserId(pack.ReadCell());
    int target = GetClientOfUserId(pack.ReadCell());
    delete pack;

    if (client > 0 && IsClientInGame(client))
        StartVote(client, target);
}

Action KickVoteCmd(int client, int args)
{
    if (client == 0)
        return Plugin_Handled;

    if (args == 0)
    {
        ShowPlayers(client);
        return Plugin_Handled;
    }

    char name[MAX_NAME_LENGTH];
    GetCmdArgString(name, sizeof(name));
    StripQuotes(name);

    int target = FindTarget(client, name, true, false);

    if (target > 0)
        StartVote(client, target);

    return Plugin_Handled;
}

void ShowPlayers(int client)
{
    if (!CanStartVote(client))
        return;

    Menu menu = new Menu(Players_MenuHandler);
    menu.SetTitle("%T", "ChoosePlayer", client);

    char userId[16];
    char name[MAX_NAME_LENGTH];

    for (int target = 1; target <= MaxClients; target++)
    {
        if (target == client || !IsPlaying(target))
            continue;

        IntToString(GetClientUserId(target), userId, sizeof(userId));
        GetClientName(target, name, sizeof(name));
        menu.AddItem(userId, name);
    }

    menu.Display(client, 20);
}

int Players_MenuHandler(Menu menu, MenuAction action, int param1, int param2)
{
    if (action == MenuAction_End)
    {
        delete menu;
    }
    else if (action == MenuAction_Select)
    {
        char userId[16];
        menu.GetItem(param2, userId, sizeof(userId));
        StartVote(param1, GetClientOfUserId(StringToInt(userId)));
    }

    return 0;
}

/* =============================================================================
 * The vote
 * ========================================================================== */

bool CanStartVote(int client)
{
    if (!IsPlaying(client))
    {
        CPrintToChat(client, KICK_TAG, "OnlyPlayers");
        return false;
    }

    if (IsChampionshipGame())
    {
        CPrintToChat(client, KICK_TAG, "ChampionshipGame");
        return false;
    }

    int teamSize = g_cvSurvivorLimit.IntValue;

    if (CountPlayers(L4D_TEAM_SURVIVOR) < teamSize || CountPlayers(L4D_TEAM_INFECTED) < teamSize)
    {
        CPrintToChat(client, KICK_TAG, "TeamsNotFull");
        return false;
    }

    int wait = g_iNextVote[client] - GetTime();

    if (IsNewBuiltinVoteAllowed() && wait <= 0)
        return true;

    if (IsBuiltinVoteInProgress())
    {
        CPrintToChat(client, KICK_TAG, "VoteInProgress");
        return false;
    }

    int delay = CheckBuiltinVoteDelay();

    CPrintToChat(client, KICK_TAG, "WaitToVote", wait > delay ? wait : delay);
    return false;
}

void StartVote(int client, int target)
{
    if (!CanStartVote(client))
        return;

    if (target == client || !IsPlaying(target))
    {
        CPrintToChat(client, KICK_TAG, "InvalidPlayer");
        return;
    }

    if (!GetClientAuthId(target, AuthId_SteamID64, g_sTargetSteamId, sizeof(g_sTargetSteamId)))
    {
        CPrintToChat(client, KICK_TAG, "InvalidPlayer");
        return;
    }

    GetClientName(target, g_sTargetName, sizeof(g_sTargetName));

    int[] voters = new int[MaxClients];
    int total = 0;

    g_iVoters[L4D_TEAM_SURVIVOR] = 0;
    g_iVoters[L4D_TEAM_INFECTED] = 0;

    for (int voter = 1; voter <= MaxClients; voter++)
    {
        g_iVoterTeam[voter] = 0;

        if (!IsPlaying(voter) || (voter == target && !g_cvCountTarget.BoolValue))
            continue;

        g_iVoterTeam[voter] = GetClientTeam(voter);
        g_iVoters[g_iVoterTeam[voter]]++;
        voters[total++] = voter;
    }

    Handle vote = CreateBuiltinVote(Vote_ActionHandler, BuiltinVoteType_Custom_YesNo, BuiltinVoteAction_Cancel | BuiltinVoteAction_VoteEnd | BuiltinVoteAction_End);

    if (vote == null)
        return;

    char title[128];
    FormatEx(title, sizeof(title), "%T", "VoteTitle", LANG_SERVER, g_sTargetName);

    SetBuiltinVoteArgument(vote, title);
    SetBuiltinVoteInitiator(vote, client);
    SetBuiltinVoteResultCallback(vote, Vote_ResultHandler);

    if (!DisplayBuiltinVote(vote, voters, total, g_cvVoteDuration.IntValue))
    {
        delete vote;
        return;
    }

    g_iNextVote[client] = GetTime() + g_cvCooldown.IntValue;

    LogAction(client, target, "\"%L\" started a vote to kick \"%L\"", client, target);
    CPrintToChatAll(KICK_TAG, "VoteStarted", client, g_sTargetName, NeededVotes(L4D_TEAM_SURVIVOR), NeededVotes(L4D_TEAM_INFECTED));

    FakeClientCommand(client, "Vote Yes");
}

void Vote_ActionHandler(Handle vote, BuiltinVoteAction action, int param1, int param2)
{
    switch (action)
    {
        case BuiltinVoteAction_End:
        {
            delete vote;
        }
        case BuiltinVoteAction_Cancel:
        {
            DisplayBuiltinVoteFail(vote, BuiltinVoteFail_Generic);
        }
    }
}

void Vote_ResultHandler(Handle vote, int num_votes, int num_clients, const int[][] client_info, int num_items, const int[][] item_info)
{
    int yes[L4D_TEAM_INFECTED + 1];

    for (int i = 0; i < num_clients; i++)
    {
        if (client_info[i][BUILTINVOTEINFO_CLIENT_ITEM] == BUILTINVOTES_VOTE_YES)
            yes[g_iVoterTeam[client_info[i][BUILTINVOTEINFO_CLIENT_INDEX]]]++;
    }

    int survivors = yes[L4D_TEAM_SURVIVOR];
    int infected = yes[L4D_TEAM_INFECTED];
    bool passed = survivors >= NeededVotes(L4D_TEAM_SURVIVOR) && infected >= NeededVotes(L4D_TEAM_INFECTED);

    LogMessage("Vote to kick %s (%s): %s, survivors %d of %d, infected %d of %d", g_sTargetName, g_sTargetSteamId, passed ? "passed" : "refused", survivors, g_iVoters[L4D_TEAM_SURVIVOR], infected, g_iVoters[L4D_TEAM_INFECTED]);

    if (!passed)
    {
        DisplayBuiltinVoteFail(vote, BuiltinVoteFail_Loses);
        CPrintToChatAll(KICK_TAG, "VoteRefused", g_sTargetName, survivors, g_iVoters[L4D_TEAM_SURVIVOR], infected, g_iVoters[L4D_TEAM_INFECTED]);
        return;
    }

    char message[128];
    FormatEx(message, sizeof(message), "%T", "VotePassedTitle", LANG_SERVER, g_sTargetName);
    DisplayBuiltinVotePass(vote, message);

    int minutes = g_cvBlockMinutes.IntValue;

    if (minutes > 0)
    {
        g_hBlockedUntil.SetValue(g_sTargetSteamId, GetTime() + minutes * 60);
        CPrintToChatAll(KICK_TAG, "VotePassed", g_sTargetName, minutes);
    }
    else
        CPrintToChatAll(KICK_TAG, "VotePassedWithoutBlock", g_sTargetName);

    Call_StartForward(g_hKickedForward);
    Call_PushString(g_sTargetSteamId);
    Call_Finish();

    KickTarget(minutes);
}

// Who left during the vote is already out, and only finds the server closed
void KickTarget(int minutes)
{
    char steamId[STEAM_ID_LENGTH];

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientConnected(client) || IsFakeClient(client) || !GetClientAuthId(client, AuthId_SteamID64, steamId, sizeof(steamId)) || !StrEqual(steamId, g_sTargetSteamId))
            continue;

        if (minutes > 0)
            KickClient(client, "%T", "Kicked", client, minutes);
        else
            KickClient(client, "%T", "KickedWithoutBlock", client);

        return;
    }
}

int NeededVotes(int team)
{
    return g_iVoters[team] * g_cvPercentage.IntValue / 100 + 1;
}

/* =============================================================================
 * Helpers
 * ========================================================================== */

bool IsPlaying(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
        return false;

    int team = GetClientTeam(client);

    return team == L4D_TEAM_SURVIVOR || team == L4D_TEAM_INFECTED;
}

int CountPlayers(int team)
{
    int count = 0;

    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client) && !IsFakeClient(client) && GetClientTeam(client) == team)
            count++;
    }

    return count;
}

bool IsChampionshipGame()
{
    ConVar championshipGame = FindConVar(CHAMPIONSHIP_GAME_CVAR);

    return championshipGame != null && championshipGame.BoolValue;
}
