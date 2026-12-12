-- Eldervale !spells lists (from the user, 4 vocations). 55_book reads the one for the character's vocation:
-- level/mana come from here, no need to wait for "!spells". If the list changes, paste it here (same format).
local P = Party
P.SPELL_LISTS = {
  knight = [[
Spells for Level 1
utevo mana - Utevo Mana : 95%

Spells for Level 10
exura ico - Wound Cleansing : 32

Spells for Level 14
utani hur - Haste : 60

Spells for Level 16
exori ico - Brutal Strike : 24

Spells for Level 28
exori hur - Whirlwind Throw : 32

Spells for Level 33
exori mas - Groundshaker : 64

Spells for Level 35
exori - Berserk : 46

Spells for Level 40
utori kor - Inflict Wound : 24

Spells for Level 90
exori gran - Fierce Berserk : 136

Spells for Level 100
exori fury - Ultimate Groundshaker : 81

Spells for Level 180
exeta taunt - Taunt : 25%

Spells for Level 200
utamo tempo - Protector : 200
utito tempo - Blood Rage : 200

Spells for Level 250
exura gran ico - Intense Wound Cleansing : 320

Spells for Level 300
exori gran fury - Exori gran fury : 125
exori gran ico - Annihilation : 200

Spells for Level 400
exeta max res - Ultra Challenge : 400
utura bless - Utura Bless : 120

Spells for Level 500
exori hur max - Exori Hur Max : 500
utito guardian - Utito Guardian : 600

Spells for Level 600
utamo mas sio - Protect Party : 240

Spells for Level 800
exevo mas blood - Exevo Mas Blood : 425

Spells for Level 1000
exori gran mas hur - Exori Gran Mas Hur : 1000

Spells for Level 1200
exori boulder - Exori Boulder : 600

Spells for Level 1500
exori sworda - Exori Sworda : 800

Spells for Level 2000
exevo rampage - Exevo Rampage : 1000

Spells for Level 2500
exori mas sworda - Exori Mas Sworda : 2500
]],
  paladin = [[
Spells for Level 1
utevo mana - Utevo Mana : 95%

Spells for Level 8
utevo lux - Light : 20

Spells for Level 9
exura - Light Healing : 20

Spells for Level 20
exura gran - Intense Healing : 70

Spells for Level 22
exana vis - Cure Electrification : 30

Spells for Level 23
exori con - Ethereal Spear : 20

Spells for Level 26
exana ina - Cancel Invisibility : 160

Spells for Level 35
exura san - Divine Healing : 128

Spells for Level 40
exori san - Divine Missile : 16

Spells for Level 50
exevo mas san - Divine Caldera : 300

Spells for Level 100
exevo judgement - Exevo Judgement : 150

Spells for Level 200
utito tempo san - Sharpshooter : 400

Spells for Level 300
exevo holy explosion - Exevo Holy Explosion : 150
exori gran con - Strong Ethereal Spear : 120

Spells for Level 400
holy bless - Paladin Recovery : 240

Spells for Level 500
exori stars arrow - Exori Stars Arrow : 400

Spells for Level 600
utito mas sio - Train Party : 360

Spells for Level 800
exevo holy knives - Exevo Holy Knives : 300

Spells for Level 1000
exori mas royal stars - Exori Mas Royal Stars : 1250

Spells for Level 1200
holy ascension - Holy Ascension : 300

Spells for Level 1500
exori max stars - Exori Max Stars : 1000

Spells for Level 2000
Exevo Holyfire - Exevo Holyfire : 300

Spells for Level 2500
exori gran max stars - Exori Gran Max Stars : 3500
]],
  druid = [[
Spells for Level 8
utevo lux - Light : 20

Spells for Level 9
exura - Light Healing : 20

Spells for Level 12
exori vis - Energy Strike : 20

Spells for Level 13
exori tera - Terra Strike : 20

Spells for Level 14
exori flam - Flame Strike : 20

Spells for Level 15
exori frigo - Ice Strike : 20

Spells for Level 16
exori moe ico - Physical Strike : 20
exori mort - Death Strike : 20

Spells for Level 18
exevo frigo hur - Ice Wave : 25
exura sio - Heal Friend : 140

Spells for Level 20
exura gran - Intense Healing : 70
utani gran hur - Strong Haste : 100

Spells for Level 23
utevo res ina - Creature Illusion : 100

Spells for Level 25
utevo res - Summon Creature : 0

Spells for Level 26
utevo vis lux - Ultimate Light : 140

Spells for Level 27
exevo grav vita - Wild Growth : 220

Spells for Level 30
exura vita - Ultimate Healing : 160

Spells for Level 35
utana vid - Invisibility : 440

Spells for Level 36
exura gran mas res - Mass Healing : 150

Spells for Level 38
exevo tera hur - Terra Wave : 210

Spells for Level 40
exevo gran frigo hur - Strong Ice Wave : 170

Spells for Level 50
utori pox - Envenom : 30

Spells for Level 55
exevo gran mas tera - Wrath of Nature : 800

Spells for Level 60
exevo gran mas frigo - Eternal Winter : 400

Spells for Level 100
exevo wild - Exevo Wild : 400

Spells for Level 300
exevo nature fall - Exevo Nature Fall : 400
exori vis holy - Exori Vis Holy : 500

Spells for Level 400
spirit bless - Spirit Bless : 400

Spells for Level 500
exevo max ice max - Exevo Max Ice Max : 600
exori vis death - Exori vis death : 800

Spells for Level 600
utura mas sio - Heal Party : 600

Spells for Level 700
utito mage - Utito Mage : 1000

Spells for Level 800
exevo mas roots - Exevo Mas Roots : 800

Spells for Level 1000
exori max flam vis - Exori Max Flam Vis : 600

Spells for Level 1200
exevo nature barrage - Exevo Nature Barrage : 800

Spells for Level 1500
exori naturis - Exori Naturis : 1000

Spells for Level 2000
Exevo Max Frostquake - Exevo Max Frostquake : 2250

Spells for Level 2500
exori mas naturis - Exori Mas Naturis : 5000
]],
  sorcerer = [[
Spells for Level 8
utevo lux - Light : 20

Spells for Level 9
exura - Light Healing : 20

Spells for Level 12
exori vis - Energy Strike : 20

Spells for Level 13
exori tera - Terra Strike : 20

Spells for Level 14
exori flam - Flame Strike : 20

Spells for Level 15
exori frigo - Ice Strike : 20

Spells for Level 16
exori moe ico - Physical Strike : 20
exori mort - Death Strike : 20

Spells for Level 18
exevo flam hur - Fire Wave : 25

Spells for Level 20
exura gran - Intense Healing : 70
utani gran hur - Strong Haste : 100

Spells for Level 23
exevo vis lux - Energy Beam : 40
utevo res ina - Creature Illusion : 100

Spells for Level 25
utevo res - Summon Creature : 0

Spells for Level 26
utevo vis lux - Ultimate Light : 140
utori flam - Ignite : 30

Spells for Level 29
exevo gran vis lux - Great Energy Beam : 110

Spells for Level 30
exura vita - Ultimate Healing : 160

Spells for Level 34
utori vis - Electrify : 30

Spells for Level 35
utana vid - Invisibility : 440

Spells for Level 38
exevo vis hur - Energy Wave : 170

Spells for Level 55
exevo gran mas vis - Rage of the Skies : 300
exori amp vis - Lightning : 60

Spells for Level 60
exevo gran mas flam - Hells Core : 425

Spells for Level 100
exevo surge - Exevo Surge : 400

Spells for Level 300
exevo energy surge - Exevo Energy Surge : 400
exori vis holy - Exori Vis Holy : 500

Spells for Level 400
mage bless - Sorcerer Recovery : 400

Spells for Level 500
exevo max mort max - Exevo Max Mort Max : 600
exori vis death - Exori vis death : 800

Spells for Level 600
utori mas sio - Enchant Party : 600

Spells for Level 700
utito mage - Utito Mage : 1000

Spells for Level 800
exevo mas nova - Exevo Mas Nova : 800

Spells for Level 1000
exori max flam vis - Exori Max Flam Vis : 600

Spells for Level 1200
exevo tempest - Exevo Tempest : 800

Spells for Level 1500
exori deatheris - Exori Deatheris : 1000

Spells for Level 2000
exevo max energy - Exevo Max Energy : 2250

Spells for Level 2500
exori max soulfire - Exori Max Soulfire : 5000
]],
}

-- Standard spells not in the list but wanted by the user (switched off automatically if the server rejects them)
P.SPELL_EXTRA = {
  paladin = "Spells for Level 14\nutani hur - Haste : 60\nutamo vita - Magic Shield : 50",
  druid = "Spells for Level 14\nutamo vita - Magic Shield : 50",
  sorcerer = "Spells for Level 14\nutamo vita - Magic Shield : 50",
}
