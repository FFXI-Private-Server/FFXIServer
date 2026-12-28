//
// Hardcore mode: the parts Lua can't do. The rules are in custom/lua/server_events/hardcore.lua.
//
//   SetHardcoreTag(player)              shows [H] in front of the name above the player's head
//   GetKillerName(player)               who hit the player last, or "" if nobody did
//   ApplyHardcoreDeath(player)          main job to level 1, support job down one level
//   GetJobExp(player, job)              EXP a job has towards its next level
//
// The tag is only for show. When a client sends a tagged name back, as in "/tell <t>", the tag is
// removed again before the server looks the name up.
//

#include "map/entities/char_entity.h"
#include "map/job_points.h"
#include "map/lua/lua_base_entity.h"
#include "map/map_session.h"
#include "map/packets/basic.h"
#include "map/packets/char_status.h"
#include "map/packets/char_sync.h"
#include "map/packets/s2c/0x01b_job_info.h"
#include "map/packets/s2c/0x061_clistatus.h"
#include "map/packets/s2c/0x062_clistatus2.h"
#include "map/packets/s2c/0x0ac_command_data.h"
#include "map/packets/s2c/0x119_abil_recast.h"
#include "map/utils/blueutils.h"
#include "map/utils/charutils.h"
#include "map/utils/moduleutils.h"
#include "map/utils/zoneutils.h"
#include "packets/c2s/0x04d_pbx.h"
#include "packets/c2s/0x071_group_strike.h"
#include "packets/c2s/0x077_group_change2.h"
#include "packets/c2s/0x0b6_chat_name.h"

#include <algorithm>
#include <cstring>
#include <string>

namespace
{

const std::string tag = "[H]";

// What fits above a player's head.
constexpr std::size_t shownNameLength = 15;

// Removes the tag. Names of more than 12 letters are cut short when shown, so find who was meant.
void removeTag(uint8* name, const std::size_t size)
{
    std::string text(reinterpret_cast<const char*>(name), strnlen(reinterpret_cast<const char*>(name), size));
    if (!text.starts_with(tag))
    {
        return;
    }

    text.erase(0, tag.size());

    if (text.size() == shownNameLength - tag.size())
    {
        std::string full;
        zoneutils::ForEachZone(
            [&](CZone* PZone)
            {
                PZone->ForEachChar(
                    [&](CCharEntity* PChar)
                    {
                        if (PChar->isRenamed && PChar->getName().starts_with(text))
                        {
                            full = PChar->getName();
                        }
                    });
            });

        if (!full.empty())
        {
            text = full;
        }
    }

    std::memset(name, 0, size);
    std::memcpy(name, text.data(), std::min(text.size(), size));
}

auto toChar(CLuaBaseEntity* PLuaBaseEntity) -> CCharEntity*
{
    return PLuaBaseEntity ? dynamic_cast<CCharEntity*>(PLuaBaseEntity->GetBaseEntity()) : nullptr;
}

} // namespace

class HardcoreModule : public CPPModule
{
    void OnInit() override
    {
        lua.set_function(
            "SetHardcoreTag",
            [](CLuaBaseEntity* PLuaBaseEntity)
            {
                if (auto* PChar = toChar(PLuaBaseEntity))
                {
                    PChar->packetName = (tag + PChar->getName()).substr(0, shownNameLength);
                    PChar->isRenamed  = true;
                    PChar->updatemask |= UPDATE_NAME | UPDATE_HP;
                }
            });

        lua.set_function(
            "GetKillerName",
            [](CLuaBaseEntity* PLuaBaseEntity) -> std::string
            {
                auto* PChar   = toChar(PLuaBaseEntity);
                auto* PKiller = PChar ? PChar->lastAttackerId_.resolve() : nullptr;
                if (!PKiller || PKiller == PChar)
                {
                    return "";
                }

                std::string name = PKiller->objtype != TYPE_PC && !PKiller->packetName.empty() ? PKiller->packetName : PKiller->getName();
                std::ranges::replace(name, '_', ' ');
                return name;
            });

        // The player is dead here and has to stay dead, so this can't use setLevel, which heals.
        lua.set_function(
            "ApplyHardcoreDeath",
            [](CLuaBaseEntity* PLuaBaseEntity)
            {
                auto* PChar = toChar(PLuaBaseEntity);
                if (!PChar)
                {
                    return;
                }

                const auto mainJob = PChar->GetMJob();
                const auto subJob  = PChar->GetSJob();
                const auto mainId  = static_cast<uint8>(mainJob);
                const auto subId   = static_cast<uint8>(subJob);

                charutils::RemoveAllEquipMods(PChar);

                // The main job starts over.
                PChar->jobs.job[mainId] = 1;
                PChar->jobs.exp[mainId] = 0;

                // The support job loses one level and keeps its EXP, as far as the lower level can hold it.
                if (subId != 0 && subId != mainId && PChar->jobs.job[subId] > 1)
                {
                    const uint8 level      = PChar->jobs.job[subId] - 1;
                    PChar->jobs.job[subId] = level;
                    PChar->jobs.exp[subId] = std::min<uint32>(PChar->jobs.exp[subId], charutils::GetExpNEXTLevel(level) - 1);
                    charutils::SaveCharJob(PChar, subJob);
                    charutils::SaveCharExp(PChar, subJob);
                }

                PChar->SetMLevel(1);
                PChar->SetSLevel(PChar->jobs.job[subId]);
                charutils::ApplyAllEquipMods(PChar);

                charutils::SetStyleLock(PChar, false);
                blueutils::ValidateBlueSpells(PChar);
                charutils::CalculateStats(PChar);
                charutils::CheckValidEquipment(PChar);
                jobpointutils::RefreshGiftMods(PChar);
                charutils::BuildingCharSkillsTable(PChar);
                charutils::BuildingCharAbilityTable(PChar);
                charutils::BuildingCharWeaponSkills(PChar);
                charutils::BuildingCharTraitsTable(PChar);

                PChar->UpdateHealth();
                PChar->health.hp = 0;
                PChar->health.mp = 0;

                charutils::SaveCharStats(PChar);
                charutils::SaveCharJob(PChar, mainJob);
                charutils::SaveCharExp(PChar, mainJob);
                PChar->updatemask |= UPDATE_HP;

                PChar->pushPacket<GP_SERV_COMMAND_JOB_INFO>(PChar);
                PChar->pushPacket<GP_SERV_COMMAND_CLISTATUS>(PChar);
                PChar->pushPacket<GP_SERV_COMMAND_CLISTATUS2>(PChar);
                PChar->pushPacket<GP_SERV_COMMAND_ABIL_RECAST>(PChar);
                PChar->pushPacket<GP_SERV_COMMAND_COMMAND_DATA>(PChar);
                PChar->pushPacket<CCharStatusPacket>(PChar);
                PChar->pushPacket<CCharSyncPacket>(PChar);
            });

        lua.set_function(
            "GetJobExp",
            [](CLuaBaseEntity* PLuaBaseEntity, const uint8 jobId) -> uint16
            {
                auto* PChar = toChar(PLuaBaseEntity);
                return PChar && jobId < MAX_JOBTYPE ? PChar->jobs.exp[jobId] : 0;
            });
    }

    auto OnIncomingPacket(MapSession* PSession, CCharEntity* PChar, CBasicPacket& data) -> bool override
    {
        switch (static_cast<PacketC2S>(data.getType()))
        {
            case PacketC2S::GP_CLI_COMMAND_CHAT_NAME:
            {
                auto* packet = data.as<GP_CLI_COMMAND_CHAT_NAME>();
                removeTag(packet->sName, sizeof(packet->sName));
                break;
            }
            case PacketC2S::GP_CLI_COMMAND_GROUP_STRIKE:
            {
                auto* packet = data.as<GP_CLI_COMMAND_GROUP_STRIKE>();
                removeTag(packet->sName, sizeof(packet->sName));
                break;
            }
            case PacketC2S::GP_CLI_COMMAND_GROUP_CHANGE2:
            {
                auto* packet = data.as<GP_CLI_COMMAND_GROUP_CHANGE2>();
                removeTag(packet->sName, sizeof(packet->sName));
                break;
            }
            case PacketC2S::GP_CLI_COMMAND_PBX:
            {
                auto* packet = data.as<GP_CLI_COMMAND_PBX>();
                removeTag(packet->TargetName, sizeof(packet->TargetName));
                break;
            }
            default:
                break;
        }

        return false;
    }
};

REGISTER_CPP_MODULE(HardcoreModule);
