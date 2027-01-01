"""What the log says of one lot beside `ap` and the mails (Lots.lua): its bid, buyout and version when posted, and its end by the
auction id. They are a list of their own (PriceHeadDB.lots): the log stays as it was, and nothing pushes the old trades out of it."""
import unittest

import run_tracker as R

# Forever: the suffix is a bonus id. Retail: bonus ids out of order, two modifiers, then who crafted it (never written)
AXE = '|cff1eff00|Hitem:9930::::::::27:1491:::1:12721::::::|h[Greater Mystic Wand of Healing]|h|r'
MACE = '|cffa335ee|Hitem:222::::::::80:250::13:3:12043:6652:1520:2:40:2164:28:2734::::Player-1084-0ABCDEF1:|h[Mace]|h|r'
OLD = '|cff1eff00|Hitem:100::::::1001::::::::::|h[Blade of the Bear]|h|r'
PET = '|cff0070dd|Hbattlepet:1155:25:3:1400:260:280:0000000000000000|h[Anubisath Idol]|h|r'


class Lots(unittest.TestCase):
    def setUp(self):
        self.lua, self.g = R.boot()
        self.lua.execute('''
            Enum.AuctionHouseNotification = { AuctionRemoved = 1, AuctionWon = 2, AuctionSold = 4, AuctionExpired = 5 }
            Enum.AuctionStatus = { Active = 0, Sold = 1 }
            ERR_AUCTION_SOLD_S = "A buyer has been found for your auction of %s."
            ERR_AUCTION_EXPIRED_S = "Your auction of %s has expired."
            _own, _levels = {}, {}
            C_AuctionHouse.GetNumOwnedAuctions = function() return #_own end
            C_AuctionHouse.GetOwnedAuctionInfo = function(i) return _own[i] end
            C_Item.GetDetailedItemLevelInfo = function(link) return _levels[link] end
            C_Item.GetItemID = function(loc) local s = slot_of(loc); return s and s.id end
            C_Item.GetItemName = function(loc) local s = slot_of(loc); return s and s.name end
            PriceHeadDB.log = {}
        ''')

    def lines(self, *kinds):
        """The lines of the log and of the lots together."""
        lots = [self.lua.eval('PriceHeadDB.lots[%d]' % (i + 1)) for i in range(int(self.lua.eval('#(PriceHeadDB.lots or {})')))]
        return [ln.split('|') for ln in R.log(self.lua) + lots if not kinds or ln.split('|')[1] in kinds]

    def post(self, item_id, name, link, args, auction=7, level=None):
        put = self.lua.eval('function(id, name, link, level) _slots[1] = { [1] = { id = id, n = 5, name = name, link = link } }; _levels[link or ""] = level end')
        put(item_id, name, link, level)
        self.lua.execute('C_AuctionHouse.%s' % (args % 'ItemLocation:CreateFromBagAndSlot(1, 1)'))
        self.lua.execute('_slots[1][1].n = 4')
        self.g.fire('AUCTION_HOUSE_AUCTION_CREATED', auction)
        self.g.fire('BAG_UPDATE_DELAYED')

    def cancel(self, auction):
        self.lua.eval('C_AuctionHouse').CancelAuction(auction)

    def own(self, rows, wait=0):
        self.lua.execute('_t = _t + %d; _own = { %s }' % (wait, ', '.join(rows)))
        self.g.fire('OWNED_AUCTIONS_UPDATED')

    # ---------------------------------------------------- posted
    def test_the_version_of_a_posted_piece(self):
        """Without it a sold axe is any axe of its name: the suffix was only in the name in the client's language, a Retail
        level nowhere. Never the maker, whom the link names."""
        for link, level, want in ((AXE, 28, ['28', '0', 'b12721']),
                                  (MACE, 610, ['610', '0', 'b1520.6652.12043:m28-2734.40-2164']),
                                  (OLD, 20, ['20', '1001', '']),
                                  (PET, None, ['', '0', 'p1155-25-3']),
                                  (None, None, ['', '', ''])):             # the game gave no link: unknown, not plain
            with self.subTest(want):
                self.setUp()
                self.post(9930, 'Thing', link, 'PostItem(%s, 3, 1, 4000, 5000)', 77, level)
                line = self.lines('lp')[0]
                self.assertEqual(line[2:8], ['9930', 'Thing', '1', '4000', '5000', '24'])
                self.assertEqual(line[9:], ['Horde', '77', *want])
                self.assertNotIn('Player', '|'.join(line))

    def test_a_bid_is_never_the_buyout(self):
        """Up to 0.32.1 a lot with a bid alone had the bid as its price: it looked like a buyout nobody took."""
        for bid, buyout, posted, detail in (('4000', 'nil', '0', ['4000', '0']), ('nil', '5000', '5000', ['0', '5000']),
                                            ('4000', '5000', '5000', ['4000', '5000'])):
            with self.subTest((bid, buyout)):
                self.setUp()
                self.post(9930, 'Wand', AXE, 'PostItem(%%s, 3, 1, %s, %s)' % (bid, buyout))
                self.assertEqual(self.lines('ap')[0][5], posted)
                self.assertEqual(self.lines('lp')[0][5:7], detail)

    def test_goods_sold_by_quantity_have_no_second_line(self):
        self.post(2770, 'Copper Ore', None, 'PostCommodity(%s, 3, 1, 90)')
        self.assertEqual([ln[1] for ln in self.lines()], ['ap'])

    # ---------------------------------------------------- sold
    def test_the_game_says_which_lot_was_sold_the_moment_it_is(self):
        """A sale's mail tells no time: its 30 days begin when the player looks (31 Dec 2026: 61 sales of a night, one minute)."""
        self.g.fire('AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION', 4, 'A buyer has been found for your auction of Wand of Healing.', 77)
        self.g.fire('AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION', 4, 'Something else', None)
        for what in (0, 1, 2, 3):                                # others' lots: a bid placed, the lot removed, won, outbid
            self.g.fire('AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION', what, 'Wand', 78)
        self.g.fire('AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION', 5, 'Your auction of Mace has expired.', 79)
        got = self.lines('ls', 'lx')
        self.assertEqual([[ln[1], ln[3], ln[5], ln[7], ln[9]] for ln in got],
                         [['ls', 'Wand of Healing', '1', '0', '77'], ['ls', 'Something else', '1', '0', ''], ['lx', 'Mace', '1', '0', '79']])
        self.assertEqual(got[0][0], str(int(self.lua.eval('_t'))))

    SOLD = '{ auctionID = %d, itemKey = { itemID = 9930, itemLevel = 28 }, itemLink = "' + AXE + '", status = 1, quantity = %d, timeLeftSeconds = %s, buyoutAmount = 5000 }'
    ACTIVE = '{ auctionID = 5, itemKey = { itemID = 9930 }, status = 0, quantity = 1, timeLeftSeconds = 80000, buyoutAmount = 5000 }'

    def test_a_sold_lot_in_the_players_own_list_is_one_line_however_often_it_is_seen(self):
        self.own([self.ACTIVE, self.SOLD % (77, 1, 3000)])
        money = int(self.lua.eval('_t')) + 3000
        line = self.lines('ls')[0]
        self.assertEqual(line[2:8], ['9930', 'Greater Mystic Wand of Healing', '1', '2', '5000', str(money)])
        self.assertEqual(line[9:], ['77', '28', '0', 'b12721', '0'])
        self.own([self.SOLD % (77, 1, 2900)], wait=100)
        R.load_addon(self.lua)                                   # a /reload
        self.g.fire('ADDON_LOADED', 'PriceHead')
        self.g.fire('PLAYER_LOGIN')
        self.own([self.SOLD % (77, 1, 2000)], wait=900)
        self.assertEqual(len(self.lines('ls')), 1)

    def test_the_name_of_a_reagent_has_no_mark_of_its_quality(self):
        link = '|Hitem:245864::::::::90:105::::1:38:14:::::|h[Sanguithorn Pigment |A:Professions-ChatIcon-Quality-12-Tier2:17:15::1|a]|h'
        self.own([(self.SOLD % (77, 1, 3000)).replace(AXE, link)])
        self.assertEqual(self.lines('ls')[0][3], 'Sanguithorn Pigment')

    def test_parts_of_one_lot_sold_apart_are_each_a_sale(self):
        self.own([self.SOLD % (77, 5, 3000), self.SOLD % (77, 5, 3000)])
        self.own([self.SOLD % (77, 5, 2990), self.SOLD % (77, 5, 2990), self.SOLD % (77, 5, 3600)], wait=10)
        self.assertEqual(len(self.lines('ls')), 3)

    GOODS = '{ auctionID = 77, itemKey = { itemID = 2770 }, status = 1, quantity = 5, timeLeftSeconds = %s, buyoutAmount = 450 }'

    def test_what_tells_a_sale_seen_again_from_a_new_one(self):
        piece = self.SOLD.replace('%d, itemKey', '77, itemKey').replace('quantity = %d', 'quantity = 1')
        for name, first, wait, then, want in (
                ('a piece is sold once, whatever the time says', [piece % 3000], 1200, [piece % 3000], 1),
                ('a piece whose time was not told at first', [piece % 'nil'], 10, [piece % 3000], 1),
                ('goods: the old answer of the server again', [self.GOODS % 3000], 1200, [self.GOODS % 3000], 1),
                ('goods: the time was not told at first', [self.GOODS % 'nil'], 10, [self.GOODS % 3000], 1),
                ('goods: the first part is paid, another came', [self.GOODS % 3600], 3700, [self.GOODS % 300], 2)):
            with self.subTest(name):
                self.setUp()
                self.own(first)
                self.own(then, wait)
                self.assertEqual(len(self.lines('ls')), want)

    def test_the_new_part_keeps_its_own_time(self):
        self.own([self.GOODS % 3600])
        now = int(self.lua.eval('_t'))
        self.own([self.GOODS % 3690, self.GOODS % 3590], wait=10)
        self.assertEqual([int(ln[7]) for ln in self.lines('ls')], [now + 3600, now + 3700])

    def test_a_piece_waits_two_looks_for_its_link(self):
        bare = (self.SOLD % (77, 1, 3000)).replace('itemLink = "%s"' % AXE, 'itemLink = nil')
        self.own([bare])
        self.assertEqual(self.lines('ls'), [])
        self.lua.execute('_t = _t + 2; _own = { %s }; run_timers()' % (self.SOLD % (77, 1, 2998)))
        self.assertEqual([ln[12] for ln in self.lines('ls')], ['b12721'])
        self.own([bare.replace('77', '78')], wait=10)
        self.g.fire('AUCTION_HOUSE_CLOSED')                      # no other look will come
        self.assertEqual([ln[9] for ln in self.lines('ls')], ['77', '78'])

    def test_a_lot_run_out_is_the_players_own(self):
        """The event has only an id, as the cancel's, which came for lots the player bought."""
        self.g.fire('AUCTION_HOUSE_AUCTIONS_EXPIRED', 88)
        self.assertEqual(self.lines('lx'), [])
        self.post(9930, 'Wand', AXE, 'PostItem(%s, 3, 1, 4000, 5000)', 7)            # after the first question
        self.lua.execute('_ah.status[2770] = 2')
        self.post(2770, 'Ore', None, 'PostCommodity(%s, 3, 1, 90)', 8)
        self.g.fire('AUCTION_HOUSE_AUCTIONS_EXPIRED', 7)
        R.load_addon(self.lua)                                   # a /reload: known from the log
        self.g.fire('ADDON_LOADED', 'PriceHead')
        self.g.fire('PLAYER_LOGIN')
        for auction in (8, 88):
            self.g.fire('AUCTION_HOUSE_AUCTIONS_EXPIRED', auction)
        self.assertEqual([ln[9] for ln in self.lines('lx')], ['7', '8'])

    def test_a_lot_run_out_told_twice_is_one_line_and_a_token_is_none(self):
        self.lua.execute('PriceHeadDB.log = { "1|ap|222|Mace|1|5|0|24|x|Horde|79" }')
        self.g.fire('AUCTION_HOUSE_AUCTIONS_EXPIRED', 79)
        self.g.fire('AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION', 5, 'Your auction of Mace has expired.', 79)
        self.own([self.SOLD % (0, 1, 3000)])
        self.assertEqual([ln[1] for ln in self.lines('lx', 'ls')], ['lx'])

    def test_the_list_is_read_once_for_a_burst_of_updates_and_the_last_one_is_not_lost(self):
        self.own([self.ACTIVE])
        self.own([self.SOLD % (77, 1, 3000)])
        self.assertEqual(self.lines('ls'), [])
        self.lua.execute('_t = _t + 2; run_timers()')
        self.assertEqual(len(self.lines('ls')), 1)

    def test_what_was_seen_sold_is_forgotten_after_its_money_came(self):
        self.own([self.SOLD % (77, 1, 3000)])
        self.own([self.SOLD % (78, 1, 3000)], wait=3 * 86400)
        self.assertEqual(int(self.lua.eval('#PriceHeadDB.sold')), 1)

    def test_only_the_newest_lots_are_kept_and_the_log_loses_nothing(self):
        self.lua.execute('PriceHeadDB.lots = {}; for i = 1, 21000 do PriceHeadDB.lots[i] = "1|lc|0||0|1|0|0|x|" .. i end; PriceHeadDB.log = { "1|rp|0||1|5|0|0|x" }')
        self.cancel(77)
        self.g.fire('AUCTION_CANCELED', 77)
        self.assertEqual([int(self.lua.eval('#PriceHeadDB.lots')), int(self.lua.eval('#PriceHeadDB.log'))], [20000, 1])
        self.assertTrue(self.lua.eval('PriceHeadDB.lots[20000]').endswith('|77'))

    # ---------------------------------------------------- back
    def test_a_cancelled_lot_by_its_id(self):
        self.cancel(77)
        for auction in (77, 77, 0):
            self.g.fire('AUCTION_CANCELED', auction)
        self.assertEqual([ln[1:3] + ln[9:10] for ln in self.lines()], [['lc', '0', '77']])

    def test_buying_anothers_lot_is_no_cancel(self):
        """The game sends AUCTION_CANCELED for a lot the player buys, too (1 Jan 2027: two purchases, two cancels written)."""
        self.g.fire('AUCTION_CANCELED', 78)
        self.cancel(77)
        self.g.fire('AUCTION_CANCELED', 78)
        self.assertEqual(self.lines(), [])

    def test_a_cancel_the_game_refused_is_forgotten(self):
        self.cancel(77)
        self.lua.execute('_t = _t + 61')
        self.g.fire('AUCTION_CANCELED', 77)
        self.assertEqual(self.lines(), [])

    def test_the_version_of_a_piece_that_came_back(self):
        mail = '{sender="AH", subject="Auction %s: Wand", money=0, daysLeft=29.5, att={9930, 1}, link=%s}'
        for what, kind, link, n in (('expired', 'lx', '"%s"' % AXE, 1), ('cancelled', 'lc', '"%s"' % AXE, 1), ('expired', 'lx', 'nil', 0)):
            with self.subTest((what, n)):
                self.setUp()
                self.lua.execute('_mail = { %s }' % (mail % (what, link)))
                self.g.fire('MAIL_SHOW')
                self.g.fire('MAIL_INBOX_UPDATE')
                back = self.lines('ae', 'ac')[0]
                got = self.lines(kind)
                self.assertEqual(len(got), n)
                if n:
                    self.assertEqual([got[0][5], got[0][7]], ['3', back[7]])       # the same mail: sent then
                    self.assertEqual(got[0][9:], ['', '', '0', 'b12721'])

    # ---------------------------------------------------- what is there already
    def test_updated_while_the_game_runs_the_old_lines_are_still_written(self):
        """A file new in the .toc is read after a restart of the game only; a /reload has the other files new and not this one."""
        source = R.SOURCES.pop('Lots.lua')
        try:
            self.setUp()
            self.post(9930, 'Wand', AXE, 'PostItem(%s, 3, 1, 4000, 5000)')
            self.lua.execute('_mail = { {sender="AH", subject="Auction expired: Wand", money=0, daysLeft=29.5, att={9930, 1}, link="%s"} }' % AXE)
            self.g.fire('MAIL_SHOW')
            self.g.fire('MAIL_INBOX_UPDATE')
            self.assertEqual([ln[1] for ln in self.lines()], ['ap', 'ae'])
            self.assertEqual(self.lua.eval('PriceHeadDB.err'), None)
        finally:
            R.SOURCES['Lots.lua'] = source

    def test_the_old_lines_are_as_they_were_and_the_book_does_not_see_the_new_ones(self):
        self.post(9930, 'Wand', AXE, 'PostItem(%s, 3, 1, 4000, 5000)')
        self.own([self.SOLD % (7, 1, 3000)])
        self.cancel(7)
        self.g.fire('AUCTION_CANCELED', 7)
        self.assertEqual({ln.split('|')[1] for ln in R.log(self.lua)}, {'ap'})
        self.assertEqual({ln[1] for ln in self.lines()}, {'ap', 'lp', 'ls', 'lc'})
        self.assertEqual([len(ln) for ln in self.lines('ap')], [11])
        self.assertEqual(self.lua.eval('PriceHeadDB.err'), None)
        ns = R.load_addon(self.lua)
        self.g.fire('ADDON_LOADED', 'PriceHead')
        self.g.fire('PLAYER_LOGIN')
        self.assertEqual(self.lua.eval('function(ns) return #ns.Book.rows() end')(ns), 0)      # a post is no trade, nor are these


if __name__ == '__main__':
    unittest.main()
