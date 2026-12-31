<div align="center">

<img src="docs/media/sign.png" alt="PriceHead logo" width="96">

# PriceHead

**Know what sells. Find what pays.**

PriceHead shows auction house prices in your item tooltips and keeps a record of what you earn and spend.<br>
See how well an item sells, what a craft leaves you and what your bags are worth.

[![Version on CurseForge](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fimg.shields.io%2Fcurseforge%2Fv%2F1895545.json&search=PriceHead%20(%5B%5Cd.%5D%2B)&replace=%241&label=version&color=b8792a)](https://www.curseforge.com/wow/addons/pricehead-auction-house-prices-what-sells-craft)
![WoW Retail](https://img.shields.io/badge/WoW-Retail-3b6ea5)
![WoW Forever](https://img.shields.io/badge/WoW-Forever-3b6ea5)
[![MIT License](https://img.shields.io/badge/license-MIT-555555)](LICENSE)

### [Download on CurseForge](https://www.curseforge.com/wow/addons/pricehead-auction-house-prices-what-sells-craft)

</div>

<a href="docs/media/screenshots/gold-ledger.png"><img src="docs/media/screenshots/gold-ledger.png" alt="Gold Ledger: what a character earned and spent, day by day" width="100%"></a>

## Features

- **Gold Ledger:** what your character earned and spent, day by day.
- **Inventory:** what your bags and bank are worth, and whether the auction house or a vendor pays more.
- **Trades & Expenses:** every recorded sale, purchase, repair and other cost, with search and filters.
- **Prices in tooltips:** what an item really sells for, how old the price is and how it moved in 24 hours.
- **What sells:** how many units sell a day, or how many are listed where sales are not known.
- **Craft profit:** what the reagents cost and what is left after the auction house cut.
- **Loot value in chat:** what your loot is worth as soon as you pick it up.
- **Your last trade:** what you last sold or bought an item for, in its tooltip.
- **Auction house scan:** fresh prices from your own auction house when you open it.
- **Settings:** switch off anything you don't need and see a preview of what is left.

## Screenshots

<table>
  <tr>
    <td width="50%" align="center"><a href="docs/media/screenshots/inventory.png"><img src="docs/media/screenshots/inventory.png" alt="Inventory: items in the bags, their worth and where each one sells best" width="100%"></a><br><b>Inventory</b></td>
    <td width="50%" align="center"><a href="docs/media/screenshots/trades-expenses.png"><img src="docs/media/screenshots/trades-expenses.png" alt="Trades and Expenses: a list of sales, purchases and costs with search and filters" width="100%"></a><br><b>Trades &amp; Expenses</b></td>
  </tr>
  <tr>
    <td width="50%" align="center"><a href="docs/media/screenshots/item-tooltips.png"><img src="docs/media/screenshots/item-tooltips.png" alt="Item tooltip with the PriceHead price, sales a day and craft cost" width="100%"></a><br><b>Item Tooltips</b></td>
    <td width="50%" align="center"><a href="docs/media/screenshots/crafting-profit.png"><img src="docs/media/screenshots/crafting-profit.png" alt="Tooltip of a recipe with the craft cost and profit of the item it makes" width="100%"></a><br><b>Crafting Profit</b></td>
  </tr>
  <tr>
    <td width="50%" align="center"><a href="docs/media/screenshots/loot-value.png"><img src="docs/media/screenshots/loot-value.png" alt="Loot lines in chat with the price of each item" width="100%"></a><br><b>Loot Value in Chat</b></td>
    <td width="50%" align="center"><a href="docs/media/screenshots/settings.png"><img src="docs/media/screenshots/settings.png" alt="Settings with a preview of the tooltip and chat lines" width="100%"></a><br><b>Settings</b></td>
  </tr>
</table>

## Installation

### With the CurseForge app

Search for PriceHead and install it. The app adds both folders. Update the addon there to get new prices.

### By hand

1. Download the file for your game, Retail or WoW Forever, from [CurseForge](https://www.curseforge.com/wow/addons/pricehead-auction-house-prices-what-sells-craft).
2. Unpack both folders, `PriceHead` and `PriceHead_Data`, into `World of Warcraft/_retail_/Interface/AddOns/` or `World of Warcraft/_forever_/Interface/AddOns/`.
3. Restart the game.

### First launch

Type `/ph` to open the window. Open your bank once so PriceHead can count what is in it. Your history starts on the day you install the addon.

### What the two folders do

`PriceHead` is the addon. `PriceHead_Data` holds the prices and recipes, and comes only with the CurseForge download. Without it you get only the prices your own scans find.

## Market data and supported realms

Prices come with the addon and are updated on CurseForge daily. They are taken from the auction house listings Blizzard publishes. PriceHead finds your auction house by itself.

| | Retail | WoW Forever |
|---|---|---|
| Regions | EU, US | EU, US |
| Auction houses | All realms | Horde and Alliance on PvP, Normal, RP and RP-PvP |
| Sales a day | EU | EU, US |
| Not covered | Other regions | Hardcore, other regions |

- **Your own scan.** When you open the auction house, PriceHead scans it, at most once every 15 minutes. Keep it open until the chat says the scan is done.
- **Old prices.** A price shows its age. Bundled prices older than 14 days are hidden, so keep the addon updated.
- **Sales a day are an estimate.** Only units known to be bought are counted, so real sales may be higher. On US Retail realms you see how many are listed instead.
- **Not covered?** You still get prices from your own scans, without the 24-hour change and sales a day.

A price is a guide, not a promise that your item will sell for it.

## Commands

| Command | What it does |
|---|---|
| `/ph` | Open or close the window |
| `/ph status` | Show how old the prices are, the last scan and how much is recorded |
| `/ph help` | List all commands |
| `/ph loot off` | Hide loot prices in chat |
| `/ph tooltip off` | Hide the lines in item tooltips |
| `/ph craft off` | Hide the cost and profit in the profession window |
| `/ph scan off` | Stop scanning when the auction house opens |
| `/ph scanmsg off` | Hide the chat messages about the scan |
| `/ph why` | Explain why the last item you pointed at has no price |

Use `on` instead of `off` to turn a feature back on. The same switches are in Settings.

## Privacy

PriceHead records your auction and vendor trades, repairs, flights, training and postage, your gold by day, your professions, and what is in your bags, bank and mailbox. It all stays in one file on your computer: `WTF/Account/<account>/SavedVariables/PriceHead.lua`.

PriceHead sends nothing anywhere. It never buys, sells, posts or cancels anything for you.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for what changed in each version.

## Feedback and issues

Found a bug or have an idea? [Open an issue on GitHub](https://github.com/yuriylybimov/PriceHead/issues). For a bug, add what `/ph debug` prints, and remove your character's name if you don't want it public.

## Development

PriceHead is written in Lua. The tests run it in Python against a small fake of the WoW API:

```sh
pip install -r requirements-dev.txt
python -m unittest discover -s tests -v
```

Pull requests are welcome. Please add a test for new behaviour. The saved file is described in [docs/FORMAT.md](docs/FORMAT.md), for anyone who wants to read it with their own tool.

<details>
<summary><b>How prices are chosen</b></summary>

- **PH Price** is the price at 15% of the units on sale, not the single cheapest lot. A search in the auction house gives a price by the same rule once all its lots are loaded, and that price is kept for 24 hours. If only the cheapest lot is known, it counts only when it costs more than the known price or there is no other.
- **Retail gear** is priced by item level and suffix, a battle pet by level and quality. If that exact version is not listed now but was within the last day, you see **PH Last price**. Otherwise **PH Any version** or **PH Any suffix** shows the range of the others.
- **The scan** reads weapons and armour only for the pieces in your bags. It keeps the newest scan of up to five auction houses. A scan you interrupt by closing the auction house is not saved.
- **PH Craft cost** uses the cheapest confirmed recipe with a price for every reagent, and the cheapest rank where a reagent has ranks. Housing Lumber and Sparks cannot be bought, so they are not counted. In the profession window it uses the ranks you picked, and names a reagent that has no price. On Retail the item level of crafted gear depends on the reagents, so its tooltip shows a profit only when that level is known. The profession window shows it for what you put in.
- **PH Vendor beats the AH** appears only when a vendor pays more than the auction house after its cut.
- **PH You sold / PH You bought** is the last auction trade of this character. Retail gear has none, because the record does not know the item level. A random suffix shows only its own trades.
- **Loot in chat** shows the most the whole stack brings, before the 5% auction house cut. Mail, vendor and trade items get no price.
- **Bound items** show a price for reference, without sales a day. Grey and quest items show a price only when the auction house has one.
- Hold **Shift** for the price of the whole stack.

</details>

<details>
<summary><b>What is recorded, and when it is saved</b></summary>

- **Auction sales and purchases** come from the mail, so open your mailbox before you delete anything. Each mail counts once.
- **Posted auctions** are recorded with quantity, price, bid, deposit and duration, and gear with its item level, suffix and bonuses. When the game says that one was sold, cancelled or ran out, that is recorded too.
- **Vendor trades** come from the change in your bags while the merchant is open. Repairs, flights, training and postage are recorded as you pay.
- **The bank** is read while it is open and remembered after that. On Retail the Warband bank and its gold are recorded too.
- **Also saved:** vendor prices the game shows, your disenchant results, professions, faction, server type and region.
- **Not recorded:** lost deposits, quest and loot gold, trades between players, the guild bank.

The game writes the file only on `/reload`, logout or exit. `/ph save` writes it now by reloading the interface. `/ph reminder button` adds a save button to the mailbox, merchant and auction house windows, and `/ph autosync on` reloads by itself when one of them closes. Both are off by default.

The record keeps the last 20,000 lines, about 60 bytes each (1.2 MB). Bags and bank take a few kilobytes per character.

</details>

<details>
<summary><b>Notes for contributors</b></summary>

- **Clients:** Retail (interface 120107 and 120200) and WoW Forever (16001).
- **Releases:** a `v*` tag makes a GitHub release with the addon only. The CurseForge files, with `PriceHead_Data`, are built and uploaded separately.
- **PriceHead_App:** the addon can also read a private data addon with this name, written by a companion app on the author's computer. It has fresher prices and disenchant values, and is used first while it is under 2 days old. It is not part of the public download.
- **Old name:** until 0.25.0 the folder and the saved file were called `FMITracker`. The game does not carry the old file over to the new name.
- **Parked work:** an auction house sell tab is on the tag `parked/sell-tab-2026-11-22`. It is not in the addon.

</details>

## License

[MIT](LICENSE)
