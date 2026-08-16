--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class CInventory : SHInventory
local m = iAm('inventory')

---@type CUI
local ui = Modules.Get('ui')

if not DEV then
    return
end

function TestAddItem(target)
    m.SendUiMessage('addItem', { sectionName = target and 'target' or 'personal', item = {
        name = 'bandage',
        category = 'medic',
        label = 'Bandage',
        icon = 'bandage',
        amount = 2,
        canRemove = true,
        weight = 0.1,
    } })
end

function TestRemove(target)
    m.SendUiMessage('removeItem', { sectionName = target and 'target' or 'personal', itemUid = 'bandage' })
end

function TestRename(target)
    m.SendUiMessage('renameItem', { sectionName = target and 'target' or 'personal', itemUid = 'bandage', itemLabel = ('Bandage %s'):format(Utils.String.GetRandom(4)) })
end

function TestAmount(target)
    m.SendUiMessage('updateItemAmount', { sectionName = target and 'target' or 'personal', itemUid = 'bandage', itemAmount = math.random(5, 10) })
end

function TestInit()
    ui.SendMessage('setInfos', { infos = {
        workingFivem = true,
        personal = {
            name = 'Jhon Doe'
        }
    } })
end

function TestPersonalCustom()
    m.OpenInventory({
        personal = {
            id = 'veh_trunk',
            name = 'Coffre de voiture',
            maxWeight = 10.0,
            items = {
                {
                    name = 'water',
                    category = 'food',
                    label = 'Bouteille eau',
                    icon = 'water',
                    amount = 2,
                    canRemove = true,
                    weight = 0.1,
                    uniqueId = 'water.1',
                    extra = {
                        thirst = 10
                    },
                    actions= {
                        {
                            id= "use",
                            label= "Utiliser",
                            icon= "",
                        },
                        {
                            id= "give",
                            label= "Donner",
                        },
                        {
                            id= "drop",
                            label= "Jeter",
                        },
                    },
                },
                {
                    name = 'wood',
                    category = 'other',
                    label = 'Bois',
                    icon = 'wood',
                    amount = 15,
                    canRemove = true,
                    weight = 0.4
                }
            }
        },
        target = {
            id = 'destruct_furnace',
            name = ('Four de destruction - %s'):format('LSPD'),
            maxWeight = 10.0,
            items = {
                {
                    name = 'wood',
                    category = 'other',
                    label = 'Bois',
                    icon = 'wood',
                    amount = 15,
                    canRemove = true,
                    weight = 0.4
                }
            }
        },
        hooks = {
            ['removeTargetItem'] = function(data, cb)
                print('removeTargetItem', data.name, data.amount, data.uniqueId)
                cb()
            end,
            ['addTargetItem'] = function(data, cb)
                print('addTargetItem', data.name, data.amount, data.uniqueId)
                cb()
            end,
            ['closed'] = function()
            end
        }
    })
end

function TestInventoryInit()
    ui.SendMessage('setInfos', { infos = {
        personal = {
            maxWeight = 12.0,
            items = {
                {
                    name = 'water',
                    category = 'food',
                    label = 'Bouteille eau',
                    icon = 'water',
                    amount = 2,
                    canRemove = true,
                    weight = 0.1,
                    uniqueId = 'water.1',
                    extra = {
                        thirst = 10
                    },
                    actions= {
                        {
                            id= "use",
                            label= "Utiliser",
                            icon= "",
                        },
                        {
                            id= "give",
                            label= "Donner",
                        },
                        {
                            id= "drop",
                            label= "Jeter",
                        },
                    },
                },
                {
                    name = 'wood',
                    category = 'other',
                    label = 'Bois',
                    icon = 'wood',
                    amount = 15,
                    canRemove = true,
                    weight = 0.4
                }
            }
        },
        target = {
            maxWeight = 12.0,
            items = {
                {
                    name = 'water',
                    category = 'food',
                    label = 'Bouteille eau',
                    icon = 'water',
                    amount = 5,
                    canRemove = true,
                    weight = 0.1,
                    uniqueId = 'water.1',
                    extra = {
                        thirst = 10
                    }
                },
                {
                    name = 'wood',
                    category = 'other',
                    label = 'Bois',
                    icon = 'wood',
                    amount = 25,
                    canRemove = true,
                    weight = 0.4
                }
            }
        },
        --hotbar = hotbar
    } })
end