#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include <left4dhooks>

#define TEAM_SURVIVOR 2

#define KNOCKDOWN_NONE 0
#define KNOCKDOWN_LOCK_TIME 2.5
#define CYCLE_SYNC_TIMEOUT 0.5
#define MAX_CYCLE 0.99

enum struct GetupSnapshot
{
    bool hitByCharger;
    bool slammedIntoWall;
    bool slammedIntoGround;
    bool pounded;
    bool punchedByTank;
    bool pouncedOn;
    int sequence;
    float cycle;
    int knockdownReason;
    float knockdownTimestamp;
    float takenOn;

    void Take(int client)
    {
        PlayerAnimState animState = PlayerAnimState.FromPlayer(client);

        this.hitByCharger = animState.m_bIsHitByCharger;
        this.slammedIntoWall = animState.m_bIsSlammedIntoWall;
        this.slammedIntoGround = animState.m_bIsSlammedIntoGround;
        this.pounded = animState.m_bIsPounded;
        this.punchedByTank = animState.m_bIsPunchedByTank;
        this.pouncedOn = animState.m_bIsPouncedOn;
        this.sequence = GetEntProp(client, Prop_Send, "m_nSequence");
        this.cycle = GetEntPropFloat(client, Prop_Send, "m_flCycle");
        this.knockdownReason = GetEntProp(client, Prop_Send, "m_knockdownReason");
        this.knockdownTimestamp = GetEntPropFloat(client, Prop_Send, "m_knockdownTimer", 0);
        this.takenOn = GetGameTime();
    }

    bool IsGettingUp()
    {
        if (this.hitByCharger || this.slammedIntoWall || this.slammedIntoGround || this.pounded || this.punchedByTank || this.pouncedOn)
            return true;

        return this.knockdownReason != KNOCKDOWN_NONE && GetGameTime() - this.knockdownTimestamp < KNOCKDOWN_LOCK_TIME;
    }

    void ApplyAnimState(int client)
    {
        PlayerAnimState animState = PlayerAnimState.FromPlayer(client);

        animState.m_bIsHitByCharger = this.hitByCharger;
        animState.m_bIsSlammedIntoWall = this.slammedIntoWall;
        animState.m_bIsSlammedIntoGround = this.slammedIntoGround;
        animState.m_bIsPounded = this.pounded;
        animState.m_bIsPunchedByTank = this.punchedByTank;
        animState.m_bIsPouncedOn = this.pouncedOn;
    }

    void ApplyKnockdown(int client)
    {
        SetEntProp(client, Prop_Send, "m_knockdownReason", this.knockdownReason);
        SetEntPropFloat(client, Prop_Send, "m_knockdownTimer", this.knockdownTimestamp, 0);
    }
}

GetupSnapshot Snapshots[MAXPLAYERS + 1];
float CycleSyncDeadline[MAXPLAYERS + 1];

public Plugin myinfo =
{
    name = "L4D2 - No Skip Getup Animation",
    author = "Altair Sossai",
    description = "Keeps the getup animation when a survivor goes to the spectators and comes back",
    version = "2.1.0",
    url = "https://github.com/altair-sossai/l4d2-zone-server"
};

public void OnPluginStart()
{
    AddCommandListener(TeamChange_Listener, "sm_spectate");
    AddCommandListener(TeamChange_Listener, "sm_spec");
    AddCommandListener(TeamChange_Listener, "sm_s");
    AddCommandListener(TeamChange_Listener, "jointeam");

    HookEvent("player_bot_replace", PlayerBotReplace_Event);
    HookEvent("bot_player_replace", BotPlayerReplace_Event);
}

Action TeamChange_Listener(int client, const char[] command, int args)
{
    float now = GetGameTime();

    for (int survivor = 1; survivor <= MaxClients; survivor++)
    {
        if (CycleSyncDeadline[survivor] > now)
            continue;

        if (!IsClientInGame(survivor) || GetClientTeam(survivor) != TEAM_SURVIVOR || !IsPlayerAlive(survivor))
            continue;

        Snapshots[survivor].Take(survivor);
    }

    return Plugin_Continue;
}

void PlayerBotReplace_Event(Event event, const char[] name, bool dontBroadcast)
{
    int player = GetClientOfUserId(event.GetInt("player"));
    int bot = GetClientOfUserId(event.GetInt("bot"));

    TransferGetup(player, bot);
}

void BotPlayerReplace_Event(Event event, const char[] name, bool dontBroadcast)
{
    int bot = GetClientOfUserId(event.GetInt("bot"));
    int player = GetClientOfUserId(event.GetInt("player"));

    TransferGetup(bot, player);
}

void TransferGetup(int source, int target)
{
    if (source <= 0 || target <= 0 || !IsClientInGame(target))
        return;

    if (Snapshots[source].takenOn != GetGameTime() || !Snapshots[source].IsGettingUp())
        return;

    if (GetClientTeam(target) != TEAM_SURVIVOR || !IsPlayerAlive(target) || L4D_IsPlayerIncapacitated(target) || L4D2_GetInfectedAttacker(target) != -1)
        return;

    Snapshots[target] = Snapshots[source];
    CycleSyncDeadline[target] = GetGameTime() + CYCLE_SYNC_TIMEOUT;

    Snapshots[target].ApplyAnimState(target);
    Snapshots[target].ApplyKnockdown(target);

    SDKHook(target, SDKHook_PostThinkPost, PostThinkPost_Hook);
}

void PostThinkPost_Hook(int client)
{
    if (GetGameTime() > CycleSyncDeadline[client])
    {
        SDKUnhook(client, SDKHook_PostThinkPost, PostThinkPost_Hook);
        return;
    }

    if (GetEntProp(client, Prop_Send, "m_nSequence") != Snapshots[client].sequence)
        return;

    float cycle = Snapshots[client].cycle + GetEntPropFloat(client, Prop_Send, "m_flCycle");

    SetEntPropFloat(client, Prop_Send, "m_flCycle", cycle < MAX_CYCLE ? cycle : MAX_CYCLE);
    Snapshots[client].ApplyKnockdown(client);

    CycleSyncDeadline[client] = 0.0;
    SDKUnhook(client, SDKHook_PostThinkPost, PostThinkPost_Hook);
}
