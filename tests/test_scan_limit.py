"""A full scan is asked for once in 15 minutes; the chat says how long is left and, once, that it can be scanned again
(0.32.0, owner 26.12)."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
try:
    import run_tracker as R
except ImportError:
    R = None


@unittest.skipIf(R is None, 'lupa is not installed')
class ScanLimit(unittest.TestCase):
    def setUp(self):
        self.lua, self.g = R.boot()
        self.lua.execute('_repl = {}; C_AuctionHouse = C_AuctionHouse or {}; _asked = 0; '
                         'C_AuctionHouse.ReplicateItems = function() _asked = _asked + 1 end; _t = 3000000')

    def said(self):
        return self.lua.eval('table.concat(_said, "\\n")')

    def test_an_early_visit_says_how_long_is_left(self):
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.lua.execute('_said = {}; _t = 3000000 + 600'); self.g.fire('AUCTION_HOUSE_SHOW')
        self.assertEqual(self.lua.eval('_asked'), 1)
        self.assertIn('next scan in 5 min', self.said())

    def test_away_from_the_auction_house_it_says_once_that_a_scan_is_possible(self):
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.g.fire('AUCTION_HOUSE_CLOSED')
        self.g.fire('AUCTION_HOUSE_SHOW')                       # a second visit: still one line later, not two
        self.g.fire('AUCTION_HOUSE_CLOSED')
        self.lua.execute('_said = {}; _t = 3000000 + 901'); self.g.run_timers()
        self.assertEqual(self.said().count('you can scan now'), 1)
        self.assertEqual(self.lua.eval('_asked'), 1)

    def test_at_the_open_auction_house_the_scan_starts_by_itself(self):
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.lua.execute('_said = {}; _t = 3000000 + 901'); self.g.run_timers()
        self.assertEqual(self.lua.eval('_asked'), 2)
        self.assertNotIn('you can scan now', self.said())

    # a scan that ends without prices says so, and when the next one can be asked for (owner, 30.12)
    CUT = 'scan interrupted, prices are not updated'

    def test_closing_while_the_game_still_prepares_the_list_says_the_scan_is_interrupted(self):
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.lua.execute('_said = {}; _t = 3000000 + 30')
        self.g.fire('AUCTION_HOUSE_CLOSED'); self.g.fire('AUCTION_HOUSE_CLOSED')           # the game can say it twice
        self.assertEqual(self.said().count(self.CUT), 1)
        self.assertIn("Next scan in 15 min, I'll tell you when it's ready.", self.said())
        self.lua.execute('_said = {}; _t = 3000000 + 901'); self.g.run_timers()
        self.assertEqual(self.said().count('you can scan now'), 1)
        self.assertNotIn(self.CUT, self.said())                                            # the 300 s timer of that visit is over too

    def test_a_visit_that_asked_for_no_scan_interrupts_nothing(self):
        self.lua.execute('PriceHeadDB.ownScanAt = 3000000 - 600')
        self.g.fire('AUCTION_HOUSE_SHOW'); self.g.fire('AUCTION_HOUSE_CLOSED')
        self.assertNotIn('interrupted', self.said())

    def test_no_answer_from_the_game_says_the_scan_is_interrupted(self):
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.lua.execute('_said = {}; _t = 3000000 + 300'); self.g.run_timers()
        self.assertEqual(self.said().count(self.CUT), 1)
        self.assertIn('Next scan in 10 min', self.said())

    def test_a_scan_cut_while_it_is_read_says_when_the_next_one_can_start(self):
        self.lua.execute('for i = 1, 4500 do _repl[i] = {2770, 1, 100} end; '
                         'C_AuctionHouse.GetNumReplicateItems = function() return #_repl end; '
                         'C_AuctionHouse.GetReplicateItemInfo = function(i) local r = _repl[i + 1]; if not r then return end; '
                         'return "x", 1, r[2], 1, true, 1, "", 1, 1, r[3], 0, "", "", "", "", 0, r[1], true end')
        self.g.fire('AUCTION_HOUSE_SHOW'); self.g.fire('REPLICATE_ITEM_LIST_UPDATE')
        self.lua.execute('_said = {}; _t = 3000000 + 60')
        self.g.fire('AUCTION_HOUSE_CLOSED')
        self.assertEqual(self.said(), '')                                                  # the list is still there: the read goes on
        self.lua.execute('_repl = {}'); self.g.run_timers()
        self.assertEqual(self.said().count(self.CUT), 1)
        self.assertIn('Next scan in 14 min', self.said())

    def test_an_empty_list_says_the_scan_is_interrupted(self):
        self.lua.execute('C_AuctionHouse.GetNumReplicateItems = function() return 0 end; C_AuctionHouse.GetReplicateItemInfo = function() end')
        self.g.fire('AUCTION_HOUSE_SHOW'); self.g.fire('REPLICATE_ITEM_LIST_UPDATE')
        self.assertEqual(self.said().count(self.CUT), 1)

    def test_a_scan_switched_off_is_not_interrupted(self):
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.lua.execute('_said = {}; SlashCmdList["PRICEHEAD"]("scan off")')
        self.g.fire('AUCTION_HOUSE_CLOSED')
        self.assertNotIn('interrupted', self.said())

    def test_no_lines_with_the_switch_off(self):
        self.lua.execute('SlashCmdList["PRICEHEAD"]("scanmsg off")')
        self.g.fire('AUCTION_HOUSE_SHOW'); self.g.fire('AUCTION_HOUSE_CLOSED')
        self.lua.execute('_said = {}; _t = 3000000 + 600'); self.g.fire('AUCTION_HOUSE_SHOW')
        self.g.fire('AUCTION_HOUSE_CLOSED')
        self.lua.execute('_t = 3000000 + 901'); self.g.run_timers()
        self.assertEqual(self.said(), '')

    def test_after_a_relog_the_wait_goes_on(self):
        self.lua.execute('PriceHeadDB.ownScanAt = 3000000 - 600; _said = {}')
        self.g.fire('ADDON_LOADED', 'PriceHead')
        self.lua.execute('_t = 3000000 + 301'); self.g.run_timers()
        self.assertIn('you can scan now', self.said())

    def test_debug_shows_the_next_full_scan(self):
        self.lua.execute('SlashCmdList["PRICEHEAD"]("debug")')
        self.assertIn('full scan: ready', self.said())
        self.g.fire('AUCTION_HOUSE_SHOW')
        self.lua.execute('_t = 3000000 + 600; _said = {}; SlashCmdList["PRICEHEAD"]("debug")')
        self.assertIn('next full scan in 5 min', self.said())
        self.lua.execute('_t = 3000000 + 901; _said = {}; SlashCmdList["PRICEHEAD"]("debug")')
        self.assertIn('full scan: ready', self.said())


if __name__ == '__main__':
    unittest.main()
