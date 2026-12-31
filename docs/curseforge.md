# The CurseForge page

The texts of the project page (project 1895545), copied there by hand. Only what the public download does: it has no disenchant
values. Change them here first, then there.

## Project Title

PriceHead – Auction House Prices, What Sells & Craft Profit

## Summary

Track your gold, see what sells, check auction house prices, value your inventory and find profitable crafts. For Retail and WoW Forever.

## Description

**Know what sells. Find what pays.**

PriceHead shows auction house prices in your tooltips and keeps track of the gold you earn and spend. You can see what your bags are worth, how well an item sells and what a craft leaves you. Type `/ph` to start.

### Your gold and items

- **Gold Ledger:** what this character earned and spent, day by day
- **Inventory:** what your bags and bank are worth, and whether the auction house or a vendor pays more
- **Trades & Expenses:** your sales, purchases, repairs and other costs, with search and filters
- **Settings:** turn off what you don't need

### Item tooltips

- **PH Price:** what an item sells for, how old the price is and how it changed in 24 hours
- **PH Sells:** how many sell a day and how many are listed. Real sales may be higher
- **PH Craft cost:** the cost of the reagents, with your profit in brackets. For Retail gear whose item level depends on the reagents, see the profit in the profession window
- **PH Vendor beats the AH:** appears when a vendor pays more
- **PH You sold / PH You bought:** your last auction trade of the item. Not shown on Retail gear

Hold Shift to see the price of the whole stack.

### Loot value in chat

Pick something up and its price follows in chat:

`You receive loot: [Wildvine]x2 · 3g 28s auction`

### Crafting profit

Pick a recipe in the profession window. Its cost and profit appear under the reagents, after the auction house cut. Recipe tooltips show the cost too, and the profit when it is known which item level comes out.

### Market data and supported realms

- **Retail:** EU and US realms
- **WoW Forever:** EU and US, both factions, on PvP, Normal, RP and RP-PvP. Hardcore is not covered yet

Sales per day: WoW Forever in the EU and US, Retail in the EU. On US Retail realms you see how many are listed.

Prices are updated daily. Keep the addon updated, because prices older than 14 days are hidden. PriceHead also scans the auction house when you open it, at most once every 15 minutes. If your auction house isn't covered, you still get prices from your own scans.

### Commands

- `/ph`: open or close the window
- `/ph status`: price age and last scan
- `/ph loot off`: hide loot prices in chat
- `/ph tooltip off`: hide the tooltip lines
- `/ph help`: all commands

### Privacy and license

Your records stay in a file on your computer. PriceHead sends nothing anywhere, and never buys or posts anything for you.

Free and open source under the MIT license. Source code and bug reports: [GitHub](https://github.com/yuriylybimov/PriceHead)

## Gallery

The files are in `docs/media/screenshots/`. What each one has to show and how to take it: [the README there](media/screenshots/README.md).
Retail pictures are marked; the others are from WoW Forever.

| Order | Filename | Gallery title | Caption |
|---|---|---|---|
| 1 | `gold-ledger.png` | Your gold | See how much you earn and spend each day. |
| 2 | `inventory.png` | Your bags | See what your items are worth and where to sell them. |
| 3 | `item-tooltips.png` | Item price | Hover any item to see what it sells for. |
| 4 | `loot-value.png` | Loot prices | See what your loot is worth as you pick it up. |
| 5 | `inventory-retail.png` | Your Warband bank | Bags, bank and Warband bank in one place. Retail. |
| 6 | `tooltip-stack.png` | Stack price | Hold Shift to see the price of the whole stack. |
| 7 | `crafting-profit.png` | Recipes | Check if a recipe makes money before you buy it. |
| 8 | `tooltip-battle-pet.png` | Battle pets | Pets have prices too. Retail. |
| 9 | `trades-expenses.png` | Your trades | Everything you sold and bought, in one list. Retail. |
| 10 | `settings.png` | Settings | Turn off anything you don't need. |

The first five are the featured ones. Take `trades-expenses.png` again before it goes to the gallery: one row has a red question mark
instead of the item's icon.

## Changelog

Nobody writes it by hand on CurseForge. Every upload builds it: the heading "What's new in X.Y.Z", the release notes of the version the
players have, then the date of the prices.

- The notes of a version are `docs/releases/<version>.md`. Leave the "What's new" heading and the date out of the file.
- `uv run fmi price-upload preview --source <this folder>` in the app's repository shows the text and sends nothing.
- The GitHub release does not read this file yet: paste the text into it by hand.
