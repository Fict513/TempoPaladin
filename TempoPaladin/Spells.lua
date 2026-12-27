local _,ns=...

-- Forever trainer order. A level is a training hint only, never proof of learning.
-- Both rank-one Righteousness IDs occur in the spell data.
ns.ranks={
    righteous={21084,20154,20287,20288,20289,20290,20291,20292,20293},
    command={20375,20915,20918,20919,20920},
    crusader={21082,20162,20305,20306,20307,20308},
    lightSeal={20165,20347,20348,20349},wisdomSeal={20166,20356,20357},
    justiceSeal={20164},furySeal={1311649,1311656,20163,20419,20421,20422,20423},
    judge={20271}, strike={679,678,1866,680,2495,5569,10332,10333},
    exorcism={879,5614,5615,10312,10313,10314},
    wrath={24275,24274,24239}, consecrate={26573,20116,20922,20923,20924},
    cleave={407632}, stun={853,5588,5589,10308},
    devotion={465,10290,643,10291,1032,10292,10293},
    retribution={7294,10298,10299,10300,10301},
    might={19740,19834,19835,19836,19837,19838,25291},
    wisdom={19742,19850,19852,19853,19854,25290},
    holy={635,639,647,1026,1042,3472,10328,10329,25292},
    flash={19750,19939,19940,19941,19942,19943},
    protection={498,5573}, shield={642,1020}, hands={633,2800,10310},
    holyShield={20925,20927,20928,1239570},purify={1152},cleanse={4987},
    holyShock={1311606,20473,20929,20930},holyWrath={2812,10318},crusaderStrike={35395},
    swift={1310994},bulwark={1311015},kings={20217},sanctity={20218},concentration={19746},
    resistance={19891,19899,19900},rf={25780},
}
ns.spells={"righteous","command","crusader","judge","strike","wrath","consecrate",
    "cleave","exorcism","stun","devotion","retribution","might","wisdom",
    "holy","flash","protection","shield","hands","lightSeal","wisdomSeal","justiceSeal","furySeal",
    "holyShield","purify","cleanse","holyShock","holyWrath","crusaderStrike","swift","bulwark","kings","sanctity","concentration","resistance","rf"}
ns.enemy={strike=true,judge=true,stun=true,wrath=true,exorcism=true,cleave=true,holyShock=true,crusaderStrike=true,swift=true}
ns.seals={"command","righteous","crusader","lightSeal","wisdomSeal","justiceSeal","furySeal"}

-- Base amounts in the 1.60.1 spell data. Never presented as effective healing.
ns.healBase={
    holy={42,81,150,279,440,629,873,1177,1495},
    flash={47,68,103,151,221,291},
}
ns.crusaderMarks={20303,20302,20301,20300,20188,21183}
