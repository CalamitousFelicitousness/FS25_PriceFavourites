# Price Favourites

A Farming Simulator 25 mod that pins your favourite products in a group at the top of the Prices page, so the
ones you sell are together instead of spread across the Fruit Types and Misc lists.

## Use

Open the menu and go to Prices. Select a product and press the Add favourite button (Space on keyboard). It
appears in a Favourites group above the other groups; select it there or in its own group and press the same
button, now Remove favourite, to take it out.

Favourites are saved per player in `modSettings/FS25_PriceFavourites.xml` under
`Documents/My Games/FarmingSimulator2025`, so they apply to every savegame. A favourite from a map or mod that is
not loaded stays in the file and shows again once it is.

## Install

Download the repository (Code, Download ZIP), extract it, rename the folder to `FS25_PriceFavourites` and put it
in `Documents/My Games/FarmingSimulator2025/mods`. Tick Price Favourites in the mod list when loading a savegame.

Multiplayer accepts only zipped mods: zip the folder's contents, with `modDesc.xml` at the top level of the zip,
as `FS25_PriceFavourites.zip`.

## Compatibility

Tested on FS25 1.25.1.0 in single player. Not tested in multiplayer, or together with other mods that change the
Prices page.

## License

GPL-3.0-or-later, see [LICENSE](LICENSE).
