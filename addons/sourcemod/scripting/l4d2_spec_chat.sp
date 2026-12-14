#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <left4dhooks>
#include <colors>

#undef REQUIRE_PLUGIN
#include <pause>
#include <readyup>
#define REQUIRE_PLUGIN

#define CHAT_LENGTH 512
#define CHAMPIONSHIP_GAME_CVAR "l4d2_championship_game"

#define MODE_OFF 0
#define MODE_CHAMPIONSHIP 1

ConVar g_cvMode;

bool g_bReadyUpIsAvailable;
bool g_bPauseIsAvailable;
bool g_bTold[MAXPLAYERS + 1];

public Plugin myinfo =
{
    name = "L4D2 - Spectator Chat",
    author = "Altair Sossai",
    description = "Sends the public chat of the spectators only to the spectators while the game is live",
    version = "1.0.0",
    url = "https://github.com/altair-sossai/l4d2-zone-server"
};

public void OnPluginStart()
{
    LoadTranslations("l4d2_spec_chat.phrases");

    g_cvMode = CreateConVar(
        "l4d2_spec_chat_mode",
        "1",
        "Send the public chat of the spectators only to the spectators outside the ready-up and the pause: 0 = never, 1 = only during a championship game, 2 = in every game",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        2.0
    );

    AddCommandListener(Say_Callback, "say");
}

public void OnAllPluginsLoaded()
{
    g_bReadyUpIsAvailable = LibraryExists("readyup");
    g_bPauseIsAvailable = LibraryExists("pause");
}

public void OnLibraryAdded(const char[] name)
{
    SetLibrary(name, true);
}

public void OnLibraryRemoved(const char[] name)
{
    SetLibrary(name, false);
}

void SetLibrary(const char[] name, bool available)
{
    if (StrEqual(name, "readyup"))
        g_bReadyUpIsAvailable = available;
    else if (StrEqual(name, "pause"))
        g_bPauseIsAvailable = available;
}

public void OnClientPutInServer(int client)
{
    g_bTold[client] = false;
}

public void OnRoundIsLive()
{
    for (int client = 1; client <= MaxClients; client++)
        g_bTold[client] = false;
}

Action Say_Callback(int client, const char[] command, int args)
{
    if (args == 0 || !IsSpectator(client) || !IsClosed())
        return Plugin_Continue;

    char message[CHAT_LENGTH];
    GetCmdArgString(message, sizeof(message));
    StripQuotes(message);

    if (IsCommand(message) || IsAdminMessage(client, message))
        return Plugin_Continue;

    FakeClientCommand(client, "say_team \"%s\"", message);

    if (!g_bTold[client])
    {
        g_bTold[client] = true;
        CPrintToChat(client, "%t", "OnlySpectators");
    }

    return Plugin_Stop;
}

bool IsCommand(const char[] message)
{
    return message[0] == '!' || message[0] == '/';
}

bool IsSpectator(int client)
{
    return client > 0 && IsClientInGame(client) && !IsFakeClient(client) && GetClientTeam(client) == L4D_TEAM_SPECTATOR;
}

bool IsClosed()
{
    if (!g_bReadyUpIsAvailable || IsInReady())
        return false;

    if (g_bPauseIsAvailable && IsInPause())
        return false;

    int mode = g_cvMode.IntValue;

    return mode == MODE_CHAMPIONSHIP ? IsChampionshipGame() : mode != MODE_OFF;
}

bool IsChampionshipGame()
{
    ConVar championshipGame = FindConVar(CHAMPIONSHIP_GAME_CVAR);

    return championshipGame != null && championshipGame.BoolValue;
}

bool IsAdminMessage(int client, const char[] message)
{
    return message[0] == '@' && CheckCommandAccess(client, "sm_say", ADMFLAG_CHAT);
}
