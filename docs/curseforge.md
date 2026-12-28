# The CurseForge page

The texts of the project page (project 1895545), copied there by hand. Only what the public download does: it has no disenchant
values. Change them here first, then there.

## Project Title

PriceHead – Auction House Prices, What Sells & Craft Profit

## Summary

Track your gold, see what sells, check auction house prices, value your inventory and find profitable crafts. For Retail and WoW Forever.

## Description

**Know what sells. Find what pays.**

PriceHead puts auction house prices in your item tooltips and keeps a record of your own trading. Type `/ph` to open its window.

### The window

- **Gold Ledger:** what this character earned and spent, day by day
- **Inventory:** what your bags and bank are worth, and whether the auction house or a vendor pays more for each item
- **Trades & Expenses:** your sales, purchases, repairs and other costs, with search and filters
- **Settings:** choose what PriceHead shows and see a preview

### In the tooltip

- **PH Price:** what the item really sells for, how old the price is and how it changed in 24 hours
- **PH Sells:** how many sell a day and how many are listed. Only units known to be bought are counted, so real sales may be higher
- **PH Craft cost:** the cost of the reagents and your profit after the auction house cut
- **PH You sold / PH You bought:** your last auction trade of the item with this character. Not shown on Retail gear

Hold Shift to see the price of the whole stack.

### While you play

- Loot in chat gets a price: "You receive loot: [Wildvine]x2 · 3g 28s auction"
- The profession window shows the craft cost and profit of the recipe you pick
- Opening the auction house starts a scan, at most once every 15 minutes, and your tooltips use the fresh prices

### Which auction houses are covered

New prices come with every daily update. Prices older than 14 days are hidden, so keep the addon updated.

- **Retail:** EU and US realms
- **WoW Forever:** EU and US, both factions, on PvP, Normal, RP and RP-PvP. Hardcore is not covered yet

Sales per day are known in the EU only. In the US you see how many are listed. If your auction house isn't covered, prices come from your own scans.

### Good to know

- Restart the game after an update that adds new features. `/reload` does not load new files
- Your history starts when you install PriceHead. Open your bank once so the addon can read it
- Your records stay in a file on your computer. PriceHead sends nothing and never buys or posts anything for you

`/ph help` lists all commands. Free and open source (MIT).

## Gallery

The same files serve GitHub's README and CurseForge: `docs/media/screenshots/` in this repository. What to show in each and how to
take it: `docs/media/screenshots/README.md`. Pictures 4, 8 and 10 are from Retail,
the others from WoW Forever.

| Order | Filename | Gallery title | Caption |
|---|---|---|---|
| 1 | `gold-ledger.png` | Gold Ledger | See what you earned and spent, day by day. |
| 2 | `item-tooltips.png` | Prices in the tooltip | What an item sells for, how many sell a day and what it costs to craft. |
| 3 | `inventory.png` | Inventory | Find out what your bags and bank are worth and where each item sells best. |
| 4 | `trades-expenses.png` | Trades & Expenses | Search every sale, purchase and payment. |
| 5 | `loot-value.png` | Loot prices in chat | Know what your loot is worth as soon as you pick it up. |
| 6 | `crafting-profit.png` | Craft cost and profit | Check the profit before you craft. |
| 7 | `settings.png` | Settings | Choose what PriceHead shows and see a preview. |
| 8 | `inventory-retail.png` | Inventory on Retail | On Retail your Warband bank has its own tab. |
| 9 | `tooltip-stack.png` | Price of a stack | Hold Shift to see the price of the whole stack. |
| 10 | `tooltip-battle-pet.png` | Battle pets | Battle pets have a price too, by level and quality. |

Use an EU character: the US has no sales per day yet.

## Changelog

Written nowhere by hand. Every upload builds it: the release notes of the version the players have, then the date of the prices.

- The notes of a version are `docs/releases/<version>.md`. The GitHub release of that version takes the same file.
- `uv run fmi price-upload preview --source <this folder>` in the app's repository shows the text and sends nothing.
