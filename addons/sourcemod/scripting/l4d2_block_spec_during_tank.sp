#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <left4dhooks>
#include <pause>
#include <l4d2_boss_percents>
#include <colors>
#include <l4d2util_constants>
#undef REQUIRE_PLUGIN
#include <l4d_tank_control_eq>
#define REQUIRE_PLUGIN

ConVar g_cvSelectedLockPercent;
ConVar g_cvVersusBossBuffer;

bool g_bTankHasSpawned;

public Plugin myinfo =
{
    name = "L4D2 - Block Spec During Tank",
    author = "Altair Sossai",
    description = "Prevents survivors, the tank and the player selected to be the tank from changing team, unless the game is paused",
    version = "1.1.0",
    url = "https://github.com/altair-sossai/l4d2-zone-server"
};

public void OnPluginStart()
{
    LoadTranslations("l4d2_block_spec_during_tank.phrases");

    g_cvSelectedLockPercent = CreateConVar(
        "l4d2_block_spec_during_tank_selected_percent",
        "10",
        "How close to the tank spawn, in percent of the map, the player selected to be the tank can no longer change team",
        FCVAR_NOTIFY,
        true,
        0.0,
        true,
        100.0
    );

    g_cvVersusBossBuffer = FindConVar("versus_boss_buffer");

    HookEvent("round_start", RoundStart_Event, EventHookMode_PostNoCopy);
    HookEvent("tank_spawn", TankSpawn_Event, EventHookMode_PostNoCopy);

    AddCommandListener(Spectate_Callback, "sm_spectate");
    AddCommandListener(Spectate_Callback, "sm_spec");
    AddCommandListener(Spectate_Callback, "sm_s");
    AddCommandListener(JoinTeam_Callback, "jointeam");
}

void RoundStart_Event(Event event, const char[] name, bool dontBroadcast)
{
    g_bTankHasSpawned = false;
}

void TankSpawn_Event(Event event, const char[] name, bool dontBroadcast)
{
    g_bTankHasSpawned = true;
}

Action Spectate_Callback(int client, char[] command, int args)
{
    if (!CanChangeTeam(client))
        return Blocked(client);

    if (!IsTank(client))
        return Plugin_Continue;

    ChangeClientTeam(client, TEAM_SPECTATOR);

    return Plugin_Handled;
}

Action JoinTeam_Callback(int client, char[] command, int args)
{
    return CanChangeTeam(client) ? Plugin_Continue : Blocked(client);
}

Action Blocked(int client)
{
    if (GetClientTeam(client) == TEAM_SURVIVOR)
        CPrintToChat(client, "{orange}[%t] {default}%t", "Tag", "BlockedTankAlive");

    return Plugin_Handled;
}

bool CanChangeTeam(int client)
{
    if (client <= 0 || client > MaxClients || !IsClientInGame(client))
        return true;

    if (IsInPause())
        return true;

    int team = GetClientTeam(client);

    if (team == TEAM_SURVIVOR)
        return !IsTankInPlay();

    if (team == TEAM_ZOMBIE)
        return !IsTank(client) && !IsSelectedTankLocked(client);

    return true;
}

bool IsSelectedTankLocked(int client)
{
    if (GetFeatureStatus(FeatureType_Native, "GetTankSelection") != FeatureStatus_Available)
        return false;

    if (GetTankSelection() != client)
        return false;

    return IsTankInPlay() || IsTankAboutToSpawn();
}

bool IsTankAboutToSpawn()
{
    if (g_bTankHasSpawned)
        return false;

    int tankPercent = GetStoredTankPercent();
    if (tankPercent <= 0)
        return false;

    float progress = (L4D2_GetFurthestSurvivorFlow() + g_cvVersusBossBuffer.FloatValue) / L4D2Direct_GetMapMaxFlowDistance();
    int progressPercent = RoundToNearest(progress * 100.0);

    return tankPercent - progressPercent <= g_cvSelectedLockPercent.IntValue;
}

bool IsTankInPlay()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsTank(i))
            return true;
    }

    return false;
}

bool IsTank(int client)
{
    if (client <= 0 || client > MaxClients || !IsClientInGame(client))
        return false;

    if (GetClientTeam(client) != TEAM_ZOMBIE || !IsPlayerAlive(client))
        return false;

    return GetEntProp(client, Prop_Send, "m_zombieClass") == view_as<int>(L4D2ZombieClass_Tank);
}
