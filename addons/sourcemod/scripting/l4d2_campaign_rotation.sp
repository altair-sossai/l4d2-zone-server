#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <left4dhooks>
#include <colors>
#undef REQUIRE_PLUGIN
#include <l4d2_early_victory>
#define REQUIRE_PLUGIN

#define TRANSLATION_FILE "l4d2_campaign_rotation.phrases"
#define HISTORY_FILE "data/l4d2_campaign_rotation.txt"
#define CHAMPIONSHIP_GAME_CVAR "l4d2_championship_game"
#define FINALE_END_DELAY 2.0
#define NAME_LENGTH 64

enum struct Campaign
{
    char name[NAME_LENGTH];
    char title[128];
    char firstMap[NAME_LENGTH];
}

char g_OfficialCampaigns[][2][] =
{
    { "L4D2C1",  "Dead Center" },
    { "L4D2C2",  "Dark Carnival" },
    { "L4D2C3",  "Swamp Fever" },
    { "L4D2C4",  "Hard Rain" },
    { "L4D2C5",  "The Parish" },
    { "L4D2C6",  "The Passing" },
    { "L4D2C7",  "The Sacrifice" },
    { "L4D2C8",  "No Mercy" },
    { "L4D2C9",  "Crash Course" },
    { "L4D2C10", "Death Toll" },
    { "L4D2C11", "Dead Air" },
    { "L4D2C12", "Blood Harvest" },
    { "L4D2C13", "Cold Stream" },
    { "L4D2C14", "The Last Stand" }
};

ConVar g_cvEnabled,
       g_cvVoteDuration,
       g_cvChangeDelay,
       g_cvHistorySize;

ArrayList g_Campaigns = null,
          g_Pool = null,
          g_History = null,
          g_Candidates = null,
          g_Votes = null;

StringMap g_MapCampaigns = null;

bool g_bCacheLoaded = false,
     g_bVoting = false,
     g_bChanging = false;

bool g_bVoted[MAXPLAYERS + 1];

int g_iVoterUserId[MAXPLAYERS + 1],
    g_iVoters = 0,
    g_iVotesCast = 0,
    g_iCountdown = 0;

char g_sNextMap[NAME_LENGTH];

Menu g_mVoteMenu = null;

Handle g_hVoteTimer = null,
       g_hChangeTimer = null,
       g_hFinaleTimer = null;

public Plugin myinfo =
{
    name        = "L4D2 Campaign Rotation",
    author      = "Joao Pedro",
    description = "Lets the winning team vote the next campaign, leaving out the most recently completed ones",
    version     = "1.0.0",
    url         = "https://github.com/altair-sossai/l4d2-zone-server"
};

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
    RegPluginLibrary("l4d2_campaign_rotation");

    CreateNative("CampaignRotation_IsAvailable", Native_IsAvailable);
    CreateNative("CampaignRotation_StartVote", Native_StartVote);
    CreateNative("CampaignRotation_IsRestricted", Native_IsRestricted);
    CreateNative("CampaignRotation_RecordCompleted", Native_RecordCompleted);

    return APLRes_Success;
}

public void OnPluginStart()
{
    LoadTranslations(TRANSLATION_FILE);

    g_Campaigns = new ArrayList(sizeof(Campaign));
    g_Pool = new ArrayList(ByteCountToCells(NAME_LENGTH));
    g_History = new ArrayList(ByteCountToCells(NAME_LENGTH));
    g_Candidates = new ArrayList();
    g_Votes = new ArrayList();
    g_MapCampaigns = new StringMap();

    g_cvEnabled = CreateConVar("l4d2_campaign_rotation_enabled", "1", "Enable/disable the next campaign vote of the winning team", FCVAR_NOTIFY, true, 0.0, true, 1.0);
    g_cvVoteDuration = CreateConVar("l4d2_campaign_rotation_vote_duration", "10", "How many seconds the winning team has to vote the next campaign", FCVAR_NOTIFY, true, 5.0);
    g_cvChangeDelay = CreateConVar("l4d2_campaign_rotation_change_delay", "2.0", "How many seconds after the vote before changing to the chosen campaign; minimum gives PlayStats time to write the last round", FCVAR_NOTIFY, true, 2.0);
    g_cvHistorySize = CreateConVar("l4d2_campaign_rotation_history", "2", "How many of the last completed campaigns are left out of the vote and blocked in campaign change votes", FCVAR_NOTIFY, true, 0.0, true, 10.0);

    RegServerCmd("l4d2_campaign_rotation_pool", Pool_Cmd, "Adds a campaign to the vote pool by its mission Name (e.g. l4d2_campaign_rotation_pool \"L4D2C5\"). Use one command per line in your config");

    RegAdminCmd("sm_campaign_rotation", Status_Cmd, ADMFLAG_CHANGEMAP, "Shows the vote pool, the last completed campaigns and the campaigns that can be voted now");

    AddCommandListener(CallVote_Listener, "callvote");

    LoadHistory();
}

public void OnMapStart()
{
    g_bVoting = false;
    g_bChanging = false;
}

public void OnMapEnd()
{
    delete g_hVoteTimer;
    delete g_hChangeTimer;
    delete g_hFinaleTimer;
    delete g_mVoteMenu;

    g_bVoting = false;
    g_bChanging = false;
}

any Native_IsAvailable(Handle plugin, int numParams)
{
    return IsRotationAvailable();
}

any Native_StartVote(Handle plugin, int numParams)
{
    if (!IsRotationAvailable())
        return false;

    RecordCurrentCampaign();

    return StartRotation(GetNativeCell(1));
}

any Native_IsRestricted(Handle plugin, int numParams)
{
    char name[NAME_LENGTH];
    GetNativeString(1, name, sizeof(name));

    return IsRotationActive() && IsRestricted(name);
}

any Native_RecordCompleted(Handle plugin, int numParams)
{
    if (IsRotationActive())
        RecordCurrentCampaign();

    return 0;
}

Action Pool_Cmd(int args)
{
    if (args < 1)
    {
        LogError("[Campaign Rotation] Usage: l4d2_campaign_rotation_pool <mission name>");
        return Plugin_Handled;
    }

    char name[NAME_LENGTH];
    GetCmdArg(1, name, sizeof(name));
    TrimString(name);

    if (name[0] == '\0' || FindInList(g_Pool, name) != -1)
        return Plugin_Handled;

    g_Pool.PushString(name);

    return Plugin_Handled;
}

Action Status_Cmd(int client, int args)
{
    char name[NAME_LENGTH];
    char list[512];

    JoinList(g_Pool, list, sizeof(list));
    ReplyToCommand(client, "Pool: %s", list);

    JoinList(g_History, list, sizeof(list));
    ReplyToCommand(client, "Last completed (%d blocked): %s", g_cvHistorySize.IntValue, list);

    if (GetCurrentCampaign(name, sizeof(name)))
        ReplyToCommand(client, "Current: %s", name);
    else
        ReplyToCommand(client, "Current: -");

    ArrayList candidates = new ArrayList();
    BuildCandidates(candidates);

    list[0] = '\0';
    Campaign campaign;

    for (int i = 0; i < candidates.Length; i++)
    {
        g_Campaigns.GetArray(candidates.Get(i), campaign);

        if (i > 0)
            StrCat(list, sizeof(list), ", ");

        StrCat(list, sizeof(list), campaign.title);
    }

    delete candidates;

    ReplyToCommand(client, "Can be voted now: %s", list[0] == '\0' ? "-" : list);
    ReplyToCommand(client, "Active: %d", IsRotationActive());

    return Plugin_Handled;
}

Action CallVote_Listener(int client, const char[] command, int argc)
{
    if (client <= 0 || !IsClientInGame(client) || IsFakeClient(client) || argc < 1 || !IsRotationActive())
        return Plugin_Continue;

    char voteType[32];
    GetCmdArg(1, voteType, sizeof(voteType));

    bool changeMission = StrEqual(voteType, "ChangeMission", false);

    if (g_bVoting || g_bChanging)
    {
        if (!changeMission && !StrEqual(voteType, "ChangeChapter", false))
            return Plugin_Continue;

        CPrintToChat(client, "{orange}[%t]{default} %t", "Tag", "VoteInProgress");
        return Plugin_Handled;
    }

    if (!changeMission || argc < 2)
        return Plugin_Continue;

    char name[NAME_LENGTH];
    GetCmdArg(2, name, sizeof(name));

    if (!IsRestricted(name))
        return Plugin_Continue;

    char title[128];
    GetCampaignTitle(name, title, sizeof(title));

    CPrintToChat(client, "{orange}[%t]{default} %t", "Tag", "RestrictedCampaign", title, g_cvHistorySize.IntValue);

    return Plugin_Handled;
}

public void L4D2_OnEndVersusModeRound_Post()
{
    if (g_hFinaleTimer != null || !IsRotationAvailable())
        return;

    if (!InSecondHalfOfRound() || !L4D_IsMissionFinalMap() || IsEarlyVictoryEndingMatch())
        return;

    g_hFinaleTimer = CreateTimer(FINALE_END_DELAY, FinaleEnd_Timer, _, TIMER_FLAG_NO_MAPCHANGE);
}

Action FinaleEnd_Timer(Handle timer)
{
    g_hFinaleTimer = null;

    if (!IsRotationAvailable() || IsEarlyVictoryEndingMatch())
        return Plugin_Stop;

    RecordCurrentCampaign();

    if (TakeAdminCampaign())
        return Plugin_Stop;

    int scoreA = L4D2Direct_GetVSCampaignScore(0);
    int scoreB = L4D2Direct_GetVSCampaignScore(1);

    if (scoreA != scoreB)
        StartRotation(scoreA > scoreB ? 0 : 1);

    return Plugin_Stop;
}

bool TakeAdminCampaign()
{
    if (!LibraryExists(EARLY_VICTORY_LIBRARY) || !EarlyVictory_TakeQueuedMap(g_sNextMap, sizeof(g_sNextMap)))
        return false;

    char title[128];
    GetMapCampaignTitle(g_sNextMap, title, sizeof(title));

    CPrintToChatAll("{orange}[%t]{default} %t", "Tag", "AdminCampaign", title);
    ScheduleChange();

    return true;
}

bool StartRotation(int winnerCampaignTeam)
{
    if (!EnsureCampaignCache())
        return false;

    BuildCandidates(g_Candidates);

    if (g_Candidates.Length == 0)
    {
        LogError("[Campaign Rotation] No campaign of the pool can be voted now. Check l4d2_campaign_rotation_pool.");
        return false;
    }

    g_bVoting = true;
    g_iVoters = 0;
    g_iVotesCast = 0;

    g_Votes.Clear();
    for (int i = 0; i < g_Candidates.Length; i++)
        g_Votes.Push(0);

    for (int i = 1; i <= MaxClients; i++)
    {
        g_bVoted[i] = false;
        g_iVoterUserId[i] = 0;

        if (!IsWinner(i, winnerCampaignTeam))
            continue;

        g_iVoterUserId[i] = GetClientUserId(i);
        g_iVoters++;
    }

    if (g_iVoters == 0 || g_Candidates.Length == 1)
    {
        FinishVote();
        return true;
    }

    BuildVoteMenu();

    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsVoter(i))
            g_mVoteMenu.Display(i, g_cvVoteDuration.IntValue);
    }

    CPrintToChatAll("{orange}[%t]{default} %t", "Tag", "VoteStarted");

    g_iCountdown = g_cvVoteDuration.IntValue;
    PrintVoteCountdown();
    g_hVoteTimer = CreateTimer(1.0, VoteCountdown_Timer, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);

    return true;
}

void BuildVoteMenu()
{
    delete g_mVoteMenu;

    g_mVoteMenu = new Menu(VoteMenu_Handler, MENU_ACTIONS_DEFAULT | MenuAction_Display);
    g_mVoteMenu.SetTitle("%T", "VoteMenuTitle", LANG_SERVER);
    g_mVoteMenu.ExitButton = false;

    char info[8];
    Campaign campaign;

    for (int i = 0; i < g_Candidates.Length; i++)
    {
        g_Campaigns.GetArray(g_Candidates.Get(i), campaign);

        IntToString(i, info, sizeof(info));
        g_mVoteMenu.AddItem(info, campaign.title);
    }
}

int VoteMenu_Handler(Menu menu, MenuAction action, int param1, int param2)
{
    if (action == MenuAction_Display)
    {
        char title[128];
        FormatEx(title, sizeof(title), "%T", "VoteMenuTitle", param1);

        Panel panel = view_as<Panel>(param2);
        panel.SetTitle(title);
    }
    else if (action == MenuAction_Select)
    {
        char info[8];
        menu.GetItem(param2, info, sizeof(info));

        CastVote(param1, StringToInt(info));
    }

    return 0;
}

void CastVote(int client, int candidate)
{
    if (!g_bVoting || !IsVoter(client) || g_bVoted[client] || candidate < 0 || candidate >= g_Candidates.Length)
        return;

    g_bVoted[client] = true;
    g_iVotesCast++;
    g_Votes.Set(candidate, g_Votes.Get(candidate) + 1);

    Campaign campaign;
    g_Campaigns.GetArray(g_Candidates.Get(candidate), campaign);

    CPrintToChatAll("{orange}[%t]{default} %t", "Tag", "VoteCast", client, campaign.title);

    if (g_iVotesCast >= g_iVoters)
        RequestFrame(FinishVote_Frame);
}

void FinishVote_Frame(any data)
{
    if (g_bVoting)
        FinishVote();
}

Action VoteCountdown_Timer(Handle timer)
{
    g_iCountdown--;

    if (g_iCountdown > 0)
    {
        PrintVoteCountdown();
        return Plugin_Continue;
    }

    g_hVoteTimer = null;
    FinishVote();

    return Plugin_Stop;
}

void PrintVoteCountdown()
{
    PrintHintTextToAll("%t", "VoteCountdown", g_iCountdown);
}

void FinishVote()
{
    delete g_hVoteTimer;
    delete g_mVoteMenu;

    g_bVoting = false;

    int mostVotes = 0;
    ArrayList tied = new ArrayList();

    for (int i = 0; i < g_Votes.Length; i++)
    {
        int votes = g_Votes.Get(i);

        if (votes > mostVotes)
        {
            mostVotes = votes;
            tied.Clear();
        }

        if (votes == mostVotes)
            tied.Push(i);
    }

    int candidate = tied.Get(GetRandomInt(0, tied.Length - 1));
    bool tie = tied.Length > 1;

    delete tied;

    Campaign campaign;
    g_Campaigns.GetArray(g_Candidates.Get(candidate), campaign);
    strcopy(g_sNextMap, sizeof(g_sNextMap), campaign.firstMap);

    if (g_Candidates.Length == 1)
        CPrintToChatAll("{orange}[%t]{default} %t", "Tag", "OnlyCampaign", campaign.title);
    else if (mostVotes == 0)
        CPrintToChatAll("{orange}[%t]{default} %t", "Tag", "RandomCampaign", campaign.title);
    else if (tie)
        CPrintToChatAll("{orange}[%t]{default} %t", "Tag", "TieCampaign", campaign.title, mostVotes);
    else
        CPrintToChatAll("{orange}[%t]{default} %t", "Tag", "CampaignChosen", campaign.title, mostVotes);

    ScheduleChange();
}

void ScheduleChange()
{
    g_bChanging = true;

    delete g_hChangeTimer;
    g_hChangeTimer = CreateTimer(g_cvChangeDelay.FloatValue, ChangeLevel_Timer, _, TIMER_FLAG_NO_MAPCHANGE);
}

Action ChangeLevel_Timer(Handle timer)
{
    g_hChangeTimer = null;

    ServerCommand("changelevel %s", g_sNextMap);

    return Plugin_Stop;
}

void BuildCandidates(ArrayList candidates)
{
    candidates.Clear();

    if (!EnsureCampaignCache())
        return;

    char name[NAME_LENGTH];
    Campaign campaign;

    for (int i = 0; i < g_Pool.Length; i++)
    {
        g_Pool.GetString(i, name, sizeof(name));

        int index = FindCampaign(name);
        if (index == -1)
        {
            LogError("[Campaign Rotation] Campaign \"%s\" of the pool is not installed.", name);
            continue;
        }

        if (IsRestricted(name) || candidates.FindValue(index) != -1)
            continue;

        g_Campaigns.GetArray(index, campaign);

        if (IsMapValid(campaign.firstMap))
            candidates.Push(index);
    }
}

bool IsRotationActive()
{
    return g_cvEnabled.BoolValue && !IsChampionshipGame();
}

bool IsRotationAvailable()
{
    return IsRotationActive() && !g_bVoting && !g_bChanging;
}

bool IsChampionshipGame()
{
    ConVar championshipGame = FindConVar(CHAMPIONSHIP_GAME_CVAR);

    return championshipGame != null && championshipGame.BoolValue;
}

bool IsEarlyVictoryEndingMatch()
{
    return LibraryExists(EARLY_VICTORY_LIBRARY) && EarlyVictory_IsEndingMatch();
}

bool IsRestricted(const char[] name)
{
    int size = g_cvHistorySize.IntValue;

    for (int i = 0; i < g_History.Length && i < size; i++)
    {
        char completed[NAME_LENGTH];
        g_History.GetString(i, completed, sizeof(completed));

        if (StrEqual(completed, name, false))
            return true;
    }

    return false;
}

void RecordCurrentCampaign()
{
    char name[NAME_LENGTH];
    if (!GetCurrentCampaign(name, sizeof(name)))
        return;

    int index = FindInList(g_History, name);
    if (index != -1)
        g_History.Erase(index);

    if (g_History.Length == 0)
    {
        g_History.PushString(name);
    }
    else
    {
        g_History.ShiftUp(0);
        g_History.SetString(0, name);
    }

    int size = g_cvHistorySize.IntValue;
    while (g_History.Length > size)
        g_History.Erase(g_History.Length - 1);

    SaveHistory();
}

void LoadHistory()
{
    g_History.Clear();

    char path[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, path, sizeof(path), HISTORY_FILE);

    File file = OpenFile(path, "r");
    if (file == null)
        return;

    char line[NAME_LENGTH];

    while (!file.EndOfFile() && file.ReadLine(line, sizeof(line)))
    {
        TrimString(line);

        if (line[0] != '\0' && FindInList(g_History, line) == -1)
            g_History.PushString(line);
    }

    delete file;
}

void SaveHistory()
{
    char path[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, path, sizeof(path), HISTORY_FILE);

    File file = OpenFile(path, "w");
    if (file == null)
    {
        LogError("[Campaign Rotation] Could not write \"%s\".", path);
        return;
    }

    char name[NAME_LENGTH];

    for (int i = 0; i < g_History.Length; i++)
    {
        g_History.GetString(i, name, sizeof(name));
        file.WriteLine(name);
    }

    delete file;
}

bool GetCurrentCampaign(char[] name, int maxlen)
{
    char map[NAME_LENGTH];
    GetCurrentMap(map, sizeof(map));

    return GetMapCampaign(map, name, maxlen);
}

bool GetMapCampaign(const char[] map, char[] name, int maxlen)
{
    if (!EnsureCampaignCache())
        return false;

    char key[NAME_LENGTH];
    strcopy(key, sizeof(key), map);
    LowerString(key);

    int index;
    if (!g_MapCampaigns.GetValue(key, index))
        return false;

    Campaign campaign;
    g_Campaigns.GetArray(index, campaign);
    strcopy(name, maxlen, campaign.name);

    return true;
}

void GetCampaignTitle(const char[] name, char[] title, int maxlen)
{
    int index = EnsureCampaignCache() ? FindCampaign(name) : -1;

    if (index == -1)
    {
        strcopy(title, maxlen, name);
        return;
    }

    Campaign campaign;
    g_Campaigns.GetArray(index, campaign);
    strcopy(title, maxlen, campaign.title);
}

void GetMapCampaignTitle(const char[] map, char[] title, int maxlen)
{
    char name[NAME_LENGTH];

    if (GetMapCampaign(map, name, sizeof(name)))
        GetCampaignTitle(name, title, maxlen);
    else
        strcopy(title, maxlen, map);
}

int FindCampaign(const char[] name)
{
    Campaign campaign;

    for (int i = 0; i < g_Campaigns.Length; i++)
    {
        g_Campaigns.GetArray(i, campaign);

        if (StrEqual(campaign.name, name, false))
            return i;
    }

    return -1;
}

bool EnsureCampaignCache()
{
    if (g_bCacheLoaded)
        return g_Campaigns.Length > 0;

    DirectoryListing dir = OpenDirectory("missions", true, NULL_STRING);
    if (dir == null)
        return false;

    g_bCacheLoaded = true;

    char fileName[PLATFORM_MAX_PATH];
    FileType type;

    while (dir.GetNext(fileName, sizeof(fileName), type))
    {
        if (type != FileType_File)
            continue;

        int len = strlen(fileName);
        if (len < 4 || strcmp(fileName[len - 4], ".txt", false) != 0)
            continue;

        char path[PLATFORM_MAX_PATH];
        FormatEx(path, sizeof(path), "missions/%s", fileName);

        ReadMission(path);
    }

    delete dir;

    return g_Campaigns.Length > 0;
}

void ReadMission(const char[] path)
{
    KeyValues kv = new KeyValues("Mission");
    if (!kv.ImportFromFile(path))
    {
        delete kv;
        return;
    }

    Campaign campaign;
    kv.GetString("Name", campaign.name, sizeof(campaign.name), "");

    char displayTitle[128];
    kv.GetString("DisplayTitle", displayTitle, sizeof(displayTitle), "");

    if (campaign.name[0] == '\0' || FindCampaign(campaign.name) != -1
        || !kv.JumpToKey("modes") || !kv.JumpToKey("versus") || !kv.GotoFirstSubKey())
    {
        delete kv;
        return;
    }

    int index = g_Campaigns.Length;
    char section[8];
    char map[NAME_LENGTH];

    do
    {
        kv.GetSectionName(section, sizeof(section));
        kv.GetString("Map", map, sizeof(map), "");

        if (map[0] != '\0')
        {
            LowerString(map);
            g_MapCampaigns.SetValue(map, index);

            if (campaign.firstMap[0] == '\0' || StrEqual(section, "1"))
                strcopy(campaign.firstMap, sizeof(campaign.firstMap), map);
        }
    }
    while (kv.GotoNextKey());

    delete kv;

    if (campaign.firstMap[0] == '\0')
        return;

    ResolveTitle(campaign.name, displayTitle, campaign.title, sizeof(campaign.title));
    g_Campaigns.PushArray(campaign);
}

void ResolveTitle(const char[] name, const char[] displayTitle, char[] title, int maxlen)
{
    for (int i = 0; i < sizeof(g_OfficialCampaigns); i++)
    {
        if (StrEqual(name, g_OfficialCampaigns[i][0], false))
        {
            strcopy(title, maxlen, g_OfficialCampaigns[i][1]);
            return;
        }
    }

    if (displayTitle[0] == '\0' || displayTitle[0] == '#' || displayTitle[0] == '$')
        strcopy(title, maxlen, name);
    else
        strcopy(title, maxlen, displayTitle);
}

bool IsWinner(int client, int winnerCampaignTeam)
{
    if (!IsClientInGame(client) || IsFakeClient(client))
        return false;

    int team = GetClientTeam(client);
    if (team != L4D_TEAM_SURVIVOR && team != L4D_TEAM_INFECTED)
        return false;

    int survivorCampaignTeam = AreTeamsFlipped() ? 1 : 0;
    int campaignTeam = team == L4D_TEAM_SURVIVOR ? survivorCampaignTeam : 1 - survivorCampaignTeam;

    return campaignTeam == winnerCampaignTeam;
}

bool IsVoter(int client)
{
    return client > 0 && client <= MaxClients && g_iVoterUserId[client] != 0
        && IsClientInGame(client) && GetClientUserId(client) == g_iVoterUserId[client];
}

bool AreTeamsFlipped()
{
    return GameRules_GetProp("m_bAreTeamsFlipped") != 0;
}

bool InSecondHalfOfRound()
{
    return GameRules_GetProp("m_bInSecondHalfOfRound") != 0;
}

int FindInList(ArrayList list, const char[] value)
{
    char item[NAME_LENGTH];

    for (int i = 0; i < list.Length; i++)
    {
        list.GetString(i, item, sizeof(item));

        if (StrEqual(item, value, false))
            return i;
    }

    return -1;
}

void JoinList(ArrayList list, char[] buffer, int maxlen)
{
    buffer[0] = '\0';

    char item[NAME_LENGTH];

    for (int i = 0; i < list.Length; i++)
    {
        list.GetString(i, item, sizeof(item));

        if (i > 0)
            StrCat(buffer, maxlen, ", ");

        StrCat(buffer, maxlen, item);
    }

    if (buffer[0] == '\0')
        strcopy(buffer, maxlen, "-");
}

void LowerString(char[] value)
{
    for (int i = 0; value[i] != '\0'; i++)
        value[i] = CharToLower(value[i]);
}
