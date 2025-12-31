addon.author    = 'Project Tako';
addon.name      = 'AutoWS';
addon.version   = '1.7';
addon.desc      = 'Automatically weapon skill.';
addon.link      = 'https://github.com/ProjectTako';

local common = require('common');
local imgui = require('imgui');
local settings = require('settings');

local options =
T{
    ['Enabled'] = true,
    ['WeaponSkill'] = 'SavageBlade',
    ['Target'] = '<t>',
    ['FilterList'] = false,
    ['MinimumTP'] = 999,
    ['MaximumDistance'] = 6.0,
    ['OnlyWSInCombat'] = true,
    ['Delay'] = 0,
    ['Log'] = false
};

local ui_vars =
{
    ['Open'] = { false },
    ['Enabled_Checkbox'] = { true },
    ['WeaponSkillList_Combo'] = { 0 },
    ['FilterWeaponskillList_Checkbox'] = { false },
    ['MinimumTP_InputInt'] = { 999 },
    ['MaximumDistance_InputFloat'] = { 5.0 },
    ['OnlyWSInCombat_Checkbox'] = { true },
    ['Delay_InputDouble'] = { 0 },
    ['Target_InputText'] = { '<t>' },
    ['Log_Checkbox'] = { false }
};

local last_action_check = os.clock();
local update_list = false;
local weapon_skill_list = T{ };

local function update_weapon_skill_list()
    local player = AshitaCore:GetMemoryManager():GetPlayer();
    local res = AshitaCore:GetResourceManager();

    weapon_skill_list = T{ };

    for x = 0x00, 0xFF do
        local weapon_skill = res:GetAbilityById(x);
        if (weapon_skill ~= nil and weapon_skill['Name'][1] ~= nil and weapon_skill['Name'][1] ~= '') then
            local has_ability = player:HasWeaponSkill(weapon_skill['Id']);
            if ((options['FilterList'] and has_ability) or not options['FilterList']) then
                -- Store weapon skill name with spaces removed
                local normalized_skill = weapon_skill['Name'][1]:gsub('%s+', '');
                table.insert(weapon_skill_list, normalized_skill);
            end
        end
    end
end

local function update_current_weapon_skill()
    for key, value in pairs(weapon_skill_list) do
        if (value == options['WeaponSkill']) then
            ui_vars['WeaponSkillList_Combo'][1] = key - 1;
        end
    end
end

-- Function to normalize weapon skill input (remove quotes and spaces)
local function normalize_weapon_skill(skill)
    if not skill then return nil end
    -- Remove surrounding quotes and all spaces
    skill = skill:gsub('^%s*["\']?(.-)["\']?%s*$', '%1'):gsub('%s+', '');
    return skill
end

-- Function to print messages conditionally based on Log setting
local function log_message(message)
    if options['Log'] then
        print('AutoWS: ' .. message)
    end
end

---------------------------------------------------------------------------------------------------
-- func: load
-- desc: First called when our addon is loaded.
---------------------------------------------------------------------------------------------------
ashita.events.register('load', string.format('%s_load_callback', addon.name), function()
    options = settings.load(options, 'default');

    ui_vars['Enabled_Checkbox'][1] = options['Enabled'];
    ui_vars['FilterWeaponskillList_Checkbox'][1] = options['FilterList'];
    ui_vars['MinimumTP_InputInt'][1] = options['MinimumTP'];
    ui_vars['MaximumDistance_InputFloat'][1] = options['MaximumDistance'];
    ui_vars['OnlyWSInCombat_Checkbox'][1] = options['OnlyWSInCombat'];
    ui_vars['Delay_InputDouble'][1] = options['Delay'];
    ui_vars['Target_InputText'][1] = options['Target'] or '<t>';
    ui_vars['Log_Checkbox'][1] = options['Log'];

    -- Normalize loaded weapon skill
    options['WeaponSkill'] = normalize_weapon_skill(options['WeaponSkill'])

    update_weapon_skill_list();

    if (options['WeaponSkill'] ~= nil) then
        for index, value in pairs(weapon_skill_list) do
            if (value == options['WeaponSkill']) then
                ui_vars['WeaponSkillList_Combo'][1] = index - 1;
            end
        end
    end

    imgui.SetNextWindowSize({ 375, 300 });
end);

-- Function to split command arguments
local function split_args(cmd)
    local t = {}
    for str in string.gmatch(tostring(cmd), "([^%s]+)") do
        table.insert(t, str)
    end
    return t
end

----------------------------------------------------------------------------------------------------
-- func: command
-- desc: Event called when the addon is processing a command.
----------------------------------------------------------------------------------------------------
ashita.events.register('command', 'command_cb', function(e)
    local args = split_args(tostring(e.command))
    if #args == 0 or args[1]:lower() ~= '/autows' then
        return false;
    end

    if (#args > 1) then
        local subcommand = args[2]:lower()
        if subcommand == 'tpmax' and tonumber(args[3]) then
            options['MinimumTP'] = tonumber(args[3])
            ui_vars['MinimumTP_InputInt'][1] = options['MinimumTP']
            settings.save('default')
            log_message('Minimum TP set to ' .. options['MinimumTP'])
            return true
        elseif subcommand == 'set' then
            if args[3] then
                options['WeaponSkill'] = normalize_weapon_skill(table.concat(args, ' ', 3))
                ui_vars['WeaponSkillList_Combo'][1] = 0
                update_current_weapon_skill()
                settings.save('default')
                log_message('Weapon Skill set to ' .. options['WeaponSkill'])
            else
                log_message('Invalid value for Weapon Skill: ' .. tostring(args[3]))
            end
            return true
        elseif subcommand == 'start' then
            options['Enabled'] = true
            ui_vars['Enabled_Checkbox'][1] = true
            settings.save('default')
            log_message('Enabled.')
            return true
        elseif subcommand == 'stop' then
            options['Enabled'] = false
            ui_vars['Enabled_Checkbox'][1] = false
            settings.save('default')
            log_message('Disabled.')
            return true
        elseif subcommand == 'ui' then
            ui_vars['Open'][1] = not ui_vars['Open'][1]
            log_message('UI ' .. (ui_vars['Open'][1] and 'opened' or 'closed'))
            return true
        elseif subcommand == 'target' then
            if args[3] then
                options['Target'] = table.concat(args, ' ', 3)
                ui_vars['Target_InputText'][1] = options['Target']
                settings.save('default')
                log_message('Target set to ' .. options['Target'])
            else
                log_message('Invalid target name.')
            end
            return true
        elseif subcommand == 'log' then
            if args[3] then
                local log_value = args[3]:lower()
                if log_value == 'true' or log_value == 'on' or log_value == 'yes' then
                    options['Log'] = true
                    ui_vars['Log_Checkbox'][1] = true
                    settings.save('default')
                    log_message('Log set to true')
                elseif log_value == 'false' or log_value == 'off' or log_value == 'no' then
                    options['Log'] = false
                    ui_vars['Log_Checkbox'][1] = false
                    settings.save('default')
                    log_message('Log set to false')
                else
                    log_message('Invalid log value: ' .. tostring(args[3]) .. '. Use true, false, on, off, yes, or no.')
                end
            else
                -- Toggle log setting
                options['Log'] = not options['Log']
                ui_vars['Log_Checkbox'][1] = options['Log']
                settings.save('default')
                log_message('Log set to ' .. tostring(options['Log']))
            end
            return true
        else
            log_message('Invalid subcommand: ' .. subcommand)
            return true
        end
    else
        log_message('No subcommand provided. Use tpmax, set, start, stop, ui, target, or log.')
        return true
    end

    return true;
end);

----------------------------------------------------------------------------------------------------
-- func: packet_in
-- desc: Event called when the addon is processing incoming packets.
----------------------------------------------------------------------------------------------------
ashita.events.register('packet_in', string.format('%s_packet_in_callback', addon.name), function(args)
    if (args.id == 0x0DF and options['Enabled'] and options['WeaponSkill'] ~= nil and options['WeaponSkill'] ~= 'None') then
        if (os.clock() >= last_action_check + options['Delay']) then
            local server_id = struct.unpack('I', args.data, 0x04 + 1);
            if (server_id == AshitaCore:GetMemoryManager():GetParty():GetMemberServerId(0)) then
                local player_tp = struct.unpack('I', args.data, 0x10 + 1);

                if (player_tp > options['MinimumTP'] or AshitaCore:GetMemoryManager():GetParty():GetMemberTP(0) > options['MinimumTP']) then
                    local player = GetPlayerEntity();
                    local target = GetEntity(AshitaCore:GetMemoryManager():GetTarget():GetTargetIndex(0));

                    if (player ~= nil and (target ~= nil or options['Target'] ~= '<t>')) then
                        if (options['Target'] == '<t>' and target ~= nil and math.sqrt(target['Distance']) <= options['MaximumDistance']) or options['Target'] ~= '<t>' then
                            if (player['Status'] == 1 or (player['Status'] == 0 and not options['OnlyWSInCombat'])) then
                                local ws_command = string.format('/ws %s %s', options['WeaponSkill'], options['Target'])
                                AshitaCore:GetChatManager():QueueCommand(1, ws_command);
                            end
                        end
                    end
                end
            end

            last_action_check = os.clock();
        end
    elseif (args.id == 0x050) then
        local equip_slot = struct.unpack('b', args.data, 0x05 + 1);
        if (equip_slot == 0) then
            last_skill_upfate = os.clock();
        end
    elseif (args.id == 0x0AC) then
        update_list = true;
    end
end);

----------------------------------------------------------------------------------------------------
-- func: plugin_event
-- desc: Event called when the addon is processing plugin events.
----------------------------------------------------------------------------------------------------
ashita.events.register('plugin_event', string.format('%s_plugin_event_callback', addon.name), function(args)
end);

----------------------------------------------------------------------------------------------------
-- func: d3d_present
-- desc: Event called when the Direct3D device is presenting a scene.
----------------------------------------------------------------------------------------------------
ashita.events.register('d3d_present', string.format('%s_d3d_present_callback', addon.name), function()
    if (not ui_vars['Open'][1]) then return; end

    if (imgui.Begin(string.format('%s | %s', addon['name'], addon['author']), ui_vars['Open'], ImGuiWindowFlags_NoCollapse)) then
        if (imgui.Checkbox('Enabled', ui_vars['Enabled_Checkbox'])) then
            options['Enabled'] = ui_vars['Enabled_Checkbox'][1];
            update_current_weapon_skill();
            settings.save('default')
        end

        if (options['Enabled']) then
            imgui.Text('Weapon Skill Info');
            imgui.Separator();
            imgui.Indent(5.0);

            if (update_list) then
                update_weapon_skill_list();
                update_list = false;
            end

            imgui.PushItemWidth(200);
            if (imgui.Comb('##label', ui_vars['WeaponSkillList_Combo'], weapon_skill_list:concat('\0') .. '\0')) then
                options['WeaponSkill'] = weapon_skill_list[ui_vars['WeaponSkillList_Combo'][1] + 1];
                settings.save('default')
            end
            imgui.PopItemWidth();
            imgui.SameLine();
            imgui.PushItemWidth(-1);
            if (imgui.Checkbox('Filter', ui_vars['FilterWeaponskillList_Checkbox'])) then
                options['FilterList'] = ui_vars['FilterWeaponskillList_Checkbox'][1];
                update_weapon_skill_list();
                update_current_weapon_skill();
                settings.save('default')
            end
            imgui.PopItemWidth();

            imgui.PushItemWidth(200);
            if (imgui.InputText('Target', ui_vars['Target_InputText'], 32)) then
                options['Target'] = ui_vars['Target_InputText'][1];
                settings.save('default')
            end
            imgui.PopItemWidth();

            imgui.Unindent(5.0);

            imgui.Text('Options');
            imgui.Separator();
            imgui.Indent(5.0);

            imgui.PushItemWidth(200);
            if (imgui.Checkbox('Only WS in Combat', ui_vars['OnlyWSInCombat_Checkbox'], 0.1, 1.0)) then
                options['OnlyWSInCombat'] = ui_vars['OnlyWSInCombat_Checkbox'][1];
                settings.save('default')
            end
            imgui.PopItemWidth();

            imgui.PushItemWidth(200);
            if (imgui.InputInt('Minimum TP', ui_vars['MinimumTP_InputInt'], 100, 500)) then
                options['MinimumTP'] = ui_vars['MinimumTP_InputInt'][1];
                settings.save('default')
            end
            imgui.PopItemWidth();

            imgui.PushItemWidth(200);
            if (imgui.InputFloat('Max Distance', ui_vars['MaximumDistance_InputFloat'], 0.1, 1.0)) then
                options['MaximumDistance'] = ui_vars['MaximumDistance_InputFloat'][1];
                settings.save('default')
            end
            imgui.PopItemWidth();

            imgui.PushItemWidth(200);
            if (imgui.InputDouble('Delay', ui_vars['Delay_InputDouble'], 0.1, 1.0)) then
                options['Delay'] = ui_vars['Delay_InputDouble'][1];
                settings.save('default')
            end
            imgui.PopItemWidth();

            imgui.PushItemWidth(200);
            if (imgui.Checkbox('Log Messages', ui_vars['Log_Checkbox'])) then
                options['Log'] = ui_vars['Log_Checkbox'][1];
                settings.save('default')
            end
            imgui.PopItemWidth();

            imgui.Unindent(5.0);
        end
    end

    imgui.End();
end);

----------------------------------------------------------------------------------------------------
-- func: unload
-- desc: Event called when the addon is being unloaded.
----------------------------------------------------------------------------------------------------
ashita.events.register('unload', string.format('%s_unload_callback', addon.name), function()
    settings.save('default');
end);
