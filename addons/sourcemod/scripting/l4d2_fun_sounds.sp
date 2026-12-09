#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <left4dhooks>
#include <colors>

#define CONFIG_FILE "configs/l4d2_fun_sounds.cfg"

#define EVENT_COUNT 1
#define EVENT_TANK_NO_DAMAGE 0

char g_sEventNames[EVENT_COUNT][] =
{
    "tank_no_damage"
};

char g_sEventDescriptions[EVENT_COUNT][] =
{
    "a tank dies without damaging any survivor"
};

ConVar g_cvEventEnabled[EVENT_COUNT];
ConVar g_cvVolume;
ConVar g_cvMaxDuration;

ArrayList g_hEventSounds[EVENT_COUNT];
int g_iLastSound[EVENT_COUNT];

bool g_bIsTank[MAXPLAYERS + 1];
bool g_bTankHurtSurvivor[MAXPLAYERS + 1];

public Plugin myinfo =
{
    name = "L4D2 - Fun Sounds",
    author = "Altair Sossai",
    description = "Plays a random sound from a configurable list to everyone when certain events happen",
    version = "1.1.1",
    url = "https://github.com/altair-sossai/l4d2-zone-server"
};

public void OnPluginStart()
{
    LoadTranslations("common.phrases");
    LoadTranslations("l4d2_fun_sounds.phrases");

    for (int i = 0; i < EVENT_COUNT; i++)
    {
        char name[64];
        char description[192];

        Format(name, sizeof(name), "l4d2_fun_sounds_%s", g_sEventNames[i]);
        Format(description, sizeof(description), "Play a random sound when %s", g_sEventDescriptions[i]);
        g_cvEventEnabled[i] = CreateConVar(name, "1", description, FCVAR_NONE, true, 0.0, true, 1.0);

        g_hEventSounds[i] = new ArrayList(ByteCountToCells(PLATFORM_MAX_PATH));
        g_iLastSound[i] = -1;
    }

    g_cvVolume = CreateConVar("l4d2_fun_sounds_volume", "1.0", "Volume of the fun sounds", FCVAR_NONE, true, 0.0, true, 1.0);
    g_cvMaxDuration = CreateConVar("l4d2_fun_sounds_max_duration", "5.0", "Seconds after which a fun sound is cut off (0 = never)", FCVAR_NONE, true, 0.0);

    RegAdminCmd("sm_funsound", FunSound_Command, ADMFLAG_GENERIC, "sm_funsound <event> [number] | <file> - Plays an event sound or a file only to you; without arguments lists the events and their sounds");
    RegAdminCmd("sm_funsound_reload", FunSoundReload_Command, ADMFLAG_CONFIG, "Reads the fun sounds config again");

    HookEvent("round_start", RoundStart_Event, EventHookMode_PostNoCopy);
    HookEvent("tank_spawn", TankSpawn_Event);
    HookEvent("player_hurt", PlayerHurt_Event);
    HookEvent("player_death", PlayerDeath_Event);
    HookEvent("player_bot_replace", PlayerBotReplace_Event);
    HookEvent("bot_player_replace", BotPlayerReplace_Event);
}

public void OnMapStart()
{
    ResetTanks();
    LoadSounds();
}

public void OnClientConnected(int client)
{
    g_bIsTank[client] = false;
    g_bTankHurtSurvivor[client] = false;
}

void RoundStart_Event(Event event, const char[] name, bool dontBroadcast)
{
    ResetTanks();
}

void TankSpawn_Event(Event event, const char[] name, bool dontBroadcast)
{
    int tank = GetClientOfUserId(event.GetInt("userid"));
    if (tank <= 0 || g_bIsTank[tank])
    {
        return;
    }

    g_bIsTank[tank] = true;
    g_bTankHurtSurvivor[tank] = false;
}

public void L4D_OnReplaceTank(int tank, int newtank)
{
    MoveTank(tank, newtank);
}

void PlayerBotReplace_Event(Event event, const char[] name, bool dontBroadcast)
{
    MoveTank(GetClientOfUserId(event.GetInt("player")), GetClientOfUserId(event.GetInt("bot")));
}

void BotPlayerReplace_Event(Event event, const char[] name, bool dontBroadcast)
{
    MoveTank(GetClientOfUserId(event.GetInt("bot")), GetClientOfUserId(event.GetInt("player")));
}

void PlayerHurt_Event(Event event, const char[] name, bool dontBroadcast)
{
    int attacker = GetClientOfUserId(event.GetInt("attacker"));
    if (attacker <= 0 || !g_bIsTank[attacker])
    {
        return;
    }

    int victim = GetClientOfUserId(event.GetInt("userid"));
    if (victim <= 0 || !IsClientInGame(victim) || GetClientTeam(victim) != L4D_TEAM_SURVIVOR)
    {
        return;
    }

    g_bTankHurtSurvivor[attacker] = true;
}

void PlayerDeath_Event(Event event, const char[] name, bool dontBroadcast)
{
    int victim = GetClientOfUserId(event.GetInt("userid"));
    if (victim <= 0 || !g_bIsTank[victim])
    {
        return;
    }

    bool hurtSurvivor = g_bTankHurtSurvivor[victim];

    g_bIsTank[victim] = false;
    g_bTankHurtSurvivor[victim] = false;

    if (hurtSurvivor)
    {
        return;
    }

    PlayEventSound(EVENT_TANK_NO_DAMAGE);
}

Action FunSound_Command(int client, int args)
{
    if (args < 1)
    {
        ListEvents(client);
        return Plugin_Handled;
    }

    if (client <= 0)
    {
        ReplyToCommand(client, "%t", "Command is in-game only");
        return Plugin_Handled;
    }

    char arg[PLATFORM_MAX_PATH];
    GetCmdArg(1, arg, sizeof(arg));

    char file[PLATFORM_MAX_PATH];
    strcopy(file, sizeof(file), arg);

    int index = FindEvent(arg);
    if (index >= 0 && !GetTestSound(client, index, args, file, sizeof(file)))
    {
        return Plugin_Handled;
    }

    if (index < 0 && !PrepareSound(file))
    {
        CReplyToCommand(client, "%t", "FunSoundMissing", file);
    }

    int clients[1];
    clients[0] = client;
    PlaySound(clients, 1, file);

    CReplyToCommand(client, "%t", "FunSoundPlaying", file);

    return Plugin_Handled;
}

Action FunSoundReload_Command(int client, int args)
{
    LoadSounds();

    int total = 0;
    for (int i = 0; i < EVENT_COUNT; i++)
    {
        total += g_hEventSounds[i].Length;
    }

    CReplyToCommand(client, "%t", "FunSoundReloaded", total);

    return Plugin_Handled;
}

bool GetTestSound(int client, int index, int args, char[] file, int maxlength)
{
    int count = g_hEventSounds[index].Length;
    if (count == 0)
    {
        CReplyToCommand(client, "%t", "FunSoundNoSounds", g_sEventNames[index]);
        return false;
    }

    if (args < 2)
    {
        PickSound(index, file, maxlength);
        return true;
    }

    int number = GetCmdArgInt(2);
    if (number < 1 || number > count)
    {
        CReplyToCommand(client, "%t", "FunSoundInvalidNumber", g_sEventNames[index], count);
        return false;
    }

    g_hEventSounds[index].GetString(number - 1, file, maxlength);

    return true;
}

void ListEvents(int client)
{
    CReplyToCommand(client, "%t", "FunSoundUsage");

    for (int i = 0; i < EVENT_COUNT; i++)
    {
        char state[32];
        Format(state, sizeof(state), "%T", g_cvEventEnabled[i].BoolValue ? "FunSoundEnabled" : "FunSoundDisabled", client);

        CReplyToCommand(client, "%t", "FunSoundEventLine", g_sEventNames[i], state);

        int count = g_hEventSounds[i].Length;
        if (count == 0)
        {
            CReplyToCommand(client, "%t", "FunSoundNoSounds", g_sEventNames[i]);
            continue;
        }

        for (int j = 0; j < count; j++)
        {
            char file[PLATFORM_MAX_PATH];
            g_hEventSounds[i].GetString(j, file, sizeof(file));

            CReplyToCommand(client, "%t", "FunSoundSoundLine", j + 1, file);
        }
    }
}

void PlayEventSound(int index)
{
    if (!g_cvEventEnabled[index].BoolValue)
    {
        return;
    }

    char file[PLATFORM_MAX_PATH];
    if (!PickSound(index, file, sizeof(file)))
    {
        return;
    }

    int[] clients = new int[MaxClients];
    int count = 0;

    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && !IsFakeClient(i))
        {
            clients[count++] = i;
        }
    }

    PlaySound(clients, count, file);
}

bool PickSound(int index, char[] file, int maxlength)
{
    int count = g_hEventSounds[index].Length;
    if (count == 0)
    {
        return false;
    }

    int choice = GetRandomInt(0, count - 1);
    if (count > 1 && choice == g_iLastSound[index])
    {
        choice = (choice + GetRandomInt(1, count - 1)) % count;
    }

    g_iLastSound[index] = choice;
    g_hEventSounds[index].GetString(choice, file, maxlength);

    return true;
}

void PlaySound(const int[] clients, int count, const char[] file)
{
    if (count == 0)
    {
        return;
    }

    EmitSound(clients, count, file, SOUND_FROM_PLAYER, SNDCHAN_STATIC, SNDLEVEL_NORMAL, SND_NOFLAGS, g_cvVolume.FloatValue);

    float maxDuration = g_cvMaxDuration.FloatValue;
    if (maxDuration <= 0.0)
    {
        return;
    }

    DataPack pack;
    CreateDataTimer(maxDuration, StopSound_Timer, pack, TIMER_FLAG_NO_MAPCHANGE);
    pack.WriteString(file);
    pack.WriteCell(count);

    for (int i = 0; i < count; i++)
    {
        pack.WriteCell(GetClientUserId(clients[i]));
    }
}

Action StopSound_Timer(Handle timer, DataPack pack)
{
    pack.Reset();

    char file[PLATFORM_MAX_PATH];
    pack.ReadString(file, sizeof(file));

    int count = pack.ReadCell();

    for (int i = 0; i < count; i++)
    {
        int client = GetClientOfUserId(pack.ReadCell());
        if (client > 0 && IsClientInGame(client))
        {
            StopSound(client, SNDCHAN_STATIC, file);
        }
    }

    return Plugin_Stop;
}

void LoadSounds()
{
    for (int i = 0; i < EVENT_COUNT; i++)
    {
        g_hEventSounds[i].Clear();
        g_iLastSound[i] = -1;
    }

    char path[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, path, sizeof(path), CONFIG_FILE);

    KeyValues kv = new KeyValues("FunSounds");
    if (!kv.ImportFromFile(path))
    {
        LogError("Could not read %s", path);
        delete kv;
        return;
    }

    for (int i = 0; i < EVENT_COUNT; i++)
    {
        if (!kv.JumpToKey(g_sEventNames[i]))
        {
            continue;
        }

        LoadEventSounds(kv, i);

        kv.Rewind();
    }

    delete kv;
}

void LoadEventSounds(KeyValues kv, int index)
{
    if (!kv.GotoFirstSubKey(false))
    {
        return;
    }

    do
    {
        char file[PLATFORM_MAX_PATH];
        kv.GetString(NULL_STRING, file, sizeof(file));

        if (file[0] == '\0')
        {
            continue;
        }

        g_hEventSounds[index].PushString(file);

        if (!PrepareSound(file))
        {
            LogMessage("Sound %s of %s is not on the server; players only hear it if their game already has it", file, g_sEventNames[index]);
        }
    }
    while (kv.GotoNextKey(false));
}

bool PrepareSound(const char[] file)
{
    PrecacheSound(file, true);

    char path[PLATFORM_MAX_PATH];
    Format(path, sizeof(path), "sound/%s", file);

    if (!FileExists(path, true))
    {
        return false;
    }

    AddFileToDownloadsTable(path);

    return true;
}

int FindEvent(const char[] name)
{
    for (int i = 0; i < EVENT_COUNT; i++)
    {
        if (StrEqual(name, g_sEventNames[i], false))
        {
            return i;
        }
    }

    return -1;
}

void MoveTank(int from, int to)
{
    if (from <= 0 || to <= 0 || from == to || !g_bIsTank[from])
    {
        return;
    }

    g_bIsTank[to] = true;
    g_bTankHurtSurvivor[to] = g_bTankHurtSurvivor[from];

    g_bIsTank[from] = false;
    g_bTankHurtSurvivor[from] = false;
}

void ResetTanks()
{
    for (int i = 0; i <= MaxClients; i++)
    {
        g_bIsTank[i] = false;
        g_bTankHurtSurvivor[i] = false;
    }
}
