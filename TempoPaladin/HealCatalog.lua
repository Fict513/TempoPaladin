local _, ns = ...

-- Forever 1.60.1 cast-time heals. Include common NPC variants alongside
-- class spells so a public ID alone can identify the cast.
local spells = {
    ["Lesser Heal"] = {2050},
    ["Heal"] = {2054, 11642, 12039, 15586, 22883},
    ["Healing Wave"] = {331, 11986, 12491, 12492, 15982},
    ["Lesser Healing Wave"] = {8004},
    ["Holy Light"] = {635, 15493},
    ["Healing Touch"] = {5185},
    ["Flash Heal"] = {2061, 17843},
    ["Greater Heal"] = {2060},
    ["Flash of Light"] = {19750, 25514},
    ["Chain Heal"] = {1064, 14900, 15799, 16367},
    ["Prayer of Healing"] = {596, 13857, 15585},
    ["Regrowth"] = {8936, 20665},
    ["Dark Mending"] = {16588},
}

local ids = {}
for _, variants in pairs(spells) do
    for _, id in ipairs(variants) do ids[id] = true end
end

-- Only cache client-supplied labels for the fixed catalog. Replacing the
-- spellbook discards stale labels and allows previously missing data to load.
local function localizedNames(book)
    local names = {}
    book.healNames = names
    local query = C_Spell and C_Spell.GetSpellName
    if query and issecretvalue and canaccessvalue then
        for id in pairs(ids) do
            local ok, label = pcall(query, id)
            if ok and not issecretvalue(label) and canaccessvalue(label)
                and type(label) == "string" and label ~= "" then
                names[label] = true
            end
        end
    end
    return names
end

-- readCast supplies only public spell names and IDs. Exact names cover
-- unlisted ranks without catching spells such as Healing Reduction.
function ns.IsHealingCast(name, id)
    if ids[id] or spells[name] then return true end
    if not ns.book or type(name) ~= "string" or name == "" then return false end
    local names = ns.book.healNames or localizedNames(ns.book)
    return names[name] == true
end
