"""0.29.0: a price is shown only to a character who trades at the auction house it is from. PriceHeadDB and the app's file are
one for the whole account, so an alt of another realm, side or server type read prices that were not his."""
import unittest

import run_tracker as R
from test_prices import NOW, HORDE, SHARED, Prices

ALLIANCE = 'UnitFactionGroup = function() return "Alliance", "Alliance" end'
FOREVER = '{ rules = "pvp", faction = "Horde" }'
RETAIL = 'WOW_PROJECT_ID = 1; GetRealmID = function() return %d end; '


def app(home, own='nil', region='EU'):
    return ('PriceHeadAppData = { at = %d, house = "Horde #113", region = "%s", home = %s, own = %s, vn = {}, '
            'items = { [2770] = { 11, 10, 5 }, [6948] = { 7, 7, 1 } }, sold = { [2770] = { 9, %d } }, '
            'crafts = { [3928] = { { 1, 2770, 2 } } } }' % (NOW - 60, region, home, own, NOW - 7200))


class House(Prices):
    """The fake game of test_prices.py; its own tests are not run again."""

    def test_the_app_prices_of_another_house_are_not_shown(self):
        for before in (ALLIANCE, '_rules = {}', '_region = 1'):
            with self.subTest(before):
                self.boot(before=before, after=app(FOREVER))
                self.assertEqual(self.lines(2770), [('PH You sold (2 h ago)', '9c')])       # the trade is the player's anywhere
                self.assertEqual(self.lines(6948), [])                                 # nor "Not seen on the AH"
                self.assertIn('App data is of Horde #113 EU, not of this character', self.ph())

    def test_the_own_house_and_an_unknown_one_are_as_before(self):
        for home, before in ((FOREVER, ''), ('nil', ALLIANCE), (FOREVER, 'C_GameRules = nil'), ('{ faction = "Horde" }', '_rules = {}'),
                             (FOREVER, 'UnitFactionGroup = function() return "Neutral" end')):
            with self.subTest((home, before)):
                self.boot(before=before, after=app(home))
                self.assertEqual(self.price(2770), 11)

    def test_the_public_addon_prices_the_character_the_app_does_not(self):
        self.boot(SHARED % NOW, HORDE, after=app('{ rules = "pve", faction = "Horde" }'))
        self.assertEqual(self.price(2770), 125)

    def test_on_another_realm_only_the_goods_of_the_region_have_prices(self):
        self.boot(before=RETAIL % 9, after=app('{ realms = { 625, 3674 } }', '{ [6948] = true }'))
        self.assertEqual((self.price(2770), self.price(6948)), (11, None))
        self.assertIn('only the goods sold region-wide', self.ph())
        self.boot(before=RETAIL % 625, after=app('{ realms = { 625, 3674 } }', '{ [6948] = true }'))
        self.assertEqual((self.price(2770), self.price(6948)), (11, 7))

    SEARCH = ('_t = %d; C_AuctionHouse = C_AuctionHouse or {}; C_AuctionHouse.GetItemKeyInfo = function(k) return _info and _info[k.itemID] end; '
              'C_AuctionHouse.GetBrowseResults = function() return { { itemKey = { itemID = 2770 }, minPrice = 300, totalQuantity = 4 }, '
              '{ itemKey = { itemID = 6948 }, minPrice = 500, totalQuantity = 1 } } end' % NOW)

    def seen(self, item_id):
        return any(left.startswith('PH Price') for left, *_ in self.lines(item_id))

    def test_a_searched_price_stays_on_its_side(self):
        self.boot(after=self.SEARCH)
        self.g.fire('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
        self.assertTrue(self.seen(2770))
        self.lua.execute(ALLIANCE)
        self.assertFalse(self.seen(2770))
        self.lua.execute('UnitFactionGroup = function() return "Horde" end; PriceHeadDB.live[2770][4] = nil')      # kept by an older version
        self.assertFalse(self.seen(2770))

    def test_on_retail_a_searched_price_stays_on_its_realm_but_goods_do_not(self):
        self.boot(before=RETAIL % 625, after=self.SEARCH + '; _info = { [2770] = { isCommodity = true }, [6948] = { isCommodity = false } }')
        self.g.fire('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
        self.lua.execute(ALLIANCE)                                  # both sides of a realm share its house
        self.assertEqual((self.seen(2770), self.seen(6948)), (True, True))
        self.lua.execute('UnitFullName = function() return "Alt", "Draenor" end; GetNormalizedRealmName = function() return "Draenor" end; '
                         'fire("PLAYER_LOGIN")')
        self.assertEqual((self.seen(2770), self.seen(6948)), (True, False))
        self.lua.execute('GetAutoCompleteRealms = function() return { "Draenor", (PriceHeadDB.live[6948][4]) } end')
        self.assertTrue(self.seen(6948))                            # connected realms share the auction house
        self.lua.execute('_info = nil')                             # not loaded yet: goods stay goods
        self.g.fire('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED')
        self.assertEqual(self.lua.eval('PriceHeadDB.live[2770][4]'), 'region')

    def test_a_full_scan_speaks_for_its_realm_on_retail_and_for_its_side_on_forever(self):
        for before, own_side_only in ((RETAIL % 625, False), ('', True)):
            self.boot(before=before, after='PriceHeadDB.scan = nil')
            self.lua.execute('PriceHeadDB.scan = { at = _t, items = { [2770] = { 300, 4, _t, 300 } }, char = ns.char(), '
                             'faction = "Neutral", house = PriceHead.houseKey("Horde") }; fire("ADDON_LOADED", "PriceHead")')
            self.assertTrue(self.seen(2770))
            self.lua.execute(ALLIANCE)
            self.assertEqual(self.seen(2770), not own_side_only)

    SCANNED = ('_t = %d; C_AuctionHouse = C_AuctionHouse or {}; C_AuctionHouse.ReplicateItems = function() end; '
               'C_AuctionHouse.GetNumReplicateItems = function() return 1 end; '
               'C_AuctionHouse.GetReplicateItemInfo = function() return "x", 1, 5, 1, true, 1, "", 0, 0, _buyout, 0, false, "", "", "", "", 2770, true end' % NOW)

    def scan(self, buyout):
        self.lua.execute('_t = _t + 1000; _buyout = %d' % buyout)
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.g.fire('REPLICATE_ITEM_LIST_UPDATE')
        self.lua.execute('run_timers()')
        self.g.fire('AUCTION_HOUSE_CLOSED')

    def play(self, name, rules):
        self.lua.execute('_rules = %s; UnitFullName = function() return "%s", "Gorehowl" end; fire("PLAYER_LOGIN")' % (rules, name))

    def seen_at(self, copper):
        return self.lua.eval('PriceHead.scan(2770)[1]') == copper and self.seen(2770)

    def test_two_characters_of_one_side_pvp_and_hardcore(self):
        """Each has its server type in the file, and a scan on Hardcore keeps the PvP one."""
        self.boot(after=self.SCANNED)
        self.play('Alpha', '{ PvPRuleset = true }')
        self.scan(500)
        self.play('Grim', '{ HardcoreRuleset = true, PvPRuleset = true }')
        self.assertFalse(self.seen(2770))                           # the PvP prices are not his
        self.scan(4000)
        self.assertTrue(self.seen_at(800))
        got = dict(self.lua.eval('(function() local o = {} for k, c in pairs(PriceHeadDB.chars) do o[k] = c.rules end return o end)()'))
        types = {k.split()[0]: v for k, v in got.items()}
        self.assertEqual((types['Alpha'], types['Grim']), ('pvp', 'hardcore'))
        self.assertEqual((self.lua.eval('PriceHeadDB.scan.house'), list(self.lua.eval('PriceHeadDB.scans'))),
                         ('Horde-hardcore', ['Horde-pvp']))
        self.play('Alpha', '{ PvPRuleset = true }')
        self.assertTrue(self.seen_at(100))                          # after the login and with nothing scanned again
        self.scan(600)
        self.assertEqual((self.lua.eval('PriceHeadDB.scan.house'), list(self.lua.eval('PriceHeadDB.scans'))),
                         ('Horde-pvp', ['Horde-hardcore']))
        self.play('Alpha', '{ PvPRuleset = true }')
        self.scan(700)                                              # the same house again: only its newest
        self.assertEqual(list(self.lua.eval('PriceHeadDB.scans')), ['Horde-hardcore'])

    def test_the_server_type_is_never_guessed(self):
        rules = 'PriceHeadDB.chars[ns.char()].rules'
        self.boot(before='C_GameRules = nil')
        self.assertIsNone(self.lua.eval(rules))
        self.boot(before='WOW_PROJECT_ID = 1; GetRealmID = function() return 625 end; ')
        self.assertIsNone(self.lua.eval(rules))
        self.boot(before='_rules = {}')
        self.lua.execute('_rules = { HardcoreRuleset = true }')     # the game told it only after the login
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.assertEqual(self.lua.eval(rules), 'hardcore')
        self.lua.execute('_rules = {}; _timers = {}; fire("PLAYER_LOGIN")')  # not loaded yet looks like Normal: not written
        self.assertEqual(self.lua.eval(rules), 'hardcore')
        self.lua.execute('run_timers()')                            # still so after the login: it is Normal
        self.assertEqual(self.lua.eval(rules), 'pve')
        self.lua.execute('_rules = { HardcoreRuleset = true }; fire("PLAYER_LOGIN")')
        self.lua.execute('C_GameRules = nil; fire("PLAYER_LOGIN")')  # not said this time: what is known stays
        self.assertEqual(self.lua.eval(rules), 'hardcore')


for name in [n for n in dir(Prices) if n.startswith('test_') and n not in House.__dict__]:
    setattr(House, name, None)
del Prices                                                           # else unittest runs it from this file too

if __name__ == '__main__':
    unittest.main()
