# Changelog

## 0.10.0

- **Earnings:** every crafting order you fill is now logged with what it paid and what the materials cost, on every character, whether you hand it in from the queue or Blizzard's list. The new **Earnings** button on the board (or `/pp earnings`, or Ctrl-click the minimap button) shows:
  - this week, last week, the last 4 weeks or all time, for all your characters or the one you're on
  - profit, orders filled, profit per order and commission, plus what the rewards were worth and the materials cost
  - the last 8 weeks side by side as bars, with how many weeks in a row you've filled orders and your best week
  - highlights: your best order, your top profession and characters, what you filled most, the order that cost you most, and the rewards you earned (knowledge, Moxie and the rest)
  - every order, newest first, with its profit
- One chat line after each order with its profit and this week's total, and a cheer the moment you pass your best week. Turn it off with **Earnings line in chat** in the options.
- **Weekly checklist:** `/pp checklist`, the **Checklist** button in the Alts window, or Alt-click the minimap button. Your characters across the top, tasks down the side:
  - three rows fill themselves: patron orders worth doing still waiting, weekly knowledge still to earn, and knowledge points not spent yet
  - add your own tasks, weekly or daily, and click a cell to tick them for any character; they untick themselves at the reset
  - right-click a row to move, remove or hide it, and a character's name to hide them
- The minimap button's tooltip now shows this week's earnings and how much of the checklist is left on the character you're on.

## 0.9.2

- **Warband bank:** if you turn off **Count the warband bank** in Auction Coach (1.8.5), Patron Planner leaves the warband bank out of what you own too, so orders, the shopping list and what it sends to Auction Coach count only materials your crafts can use.
- **12.1.5 dropped:** patch 12.1.7 is live, so the addon no longer lists 12.1.5 as a supported version.

## 0.9.1

- **Ready for 12.1.7:** marked as up to date for patch 12.1.7, so it loads without the out of date warning when the patch goes live.

## 0.9.0

- **Use better quality materials you own:** when an order needs a material you'd have to buy, and you already have a better quality of it (gold Eversinging Dust instead of silver, for example), the order's tooltip now shows the profit if you used yours. Turn on **Use better quality materials I own** in the options and the cards, the queue and the Craft button use them, lowest quality you own first. Better materials never lower the quality you reach.
- **Move the Card view button:** if another addon uses the space beside the order tabs, choose **In the top bar** under Card view button in the options, or Shift-drag the button anywhere on the window. Shift-right-click puts it back.

## 0.8.1

- **Alts' orders on the minimap button:** hover it to see the three characters with the most profitable patron orders waiting (which profession, how many you can craft, the profit), and how many good orders expire within a day across all your characters. `/pp alts` still has the full list.

## 0.8.0

- **Side panels can be moved:** Shift-drag the order queue (or any side panel) by its title to move the whole column beside the profession window, and Shift-right-click to put it back. The spot is remembered. On WoW Forever the panels also start past the profession tabs on the window's right edge instead of covering them.

## 0.7.2

- **Fixed: text running into other text on order cards.** Long item names ran into the profit, and a long "You supply" cost could spill into the reward. Names and the line under them now stop short of the profit and are shortened with "..." when needed, and the supply cost sits on the "You supply" line, so it stays in its own column. The "+1" for materials beyond the icons now follows the icons.

## 0.7.1

- **Update checks in addon managers:** the addon now carries its CurseForge project ID, so addon managers that read it can match it to CurseForge and tell you when an update is out.

## 0.7.0

- **Side panels no longer overlap:** the order queue, Auction Coach's Cheapest materials and Alt Inventory's Other characters now stack beside the profession window instead of covering each other. The order queue is always on top, and a panel that doesn't fit starts a new column. The Crafting Results log moves out of their way.
- **Buttons beside the window's tabs:** on the Crafting Orders page, a button for each side panel turns it on and off. A gold line means it's on.

## 0.6.0

- **Orders on your characters:** the new **Alts** button on the board (or `/pp alts`) shows which of your characters has good patron orders waiting, the most profit first: each profession, how many orders it has, how many you can craft and the best three. The game only lists orders for the character at the crafting table, so each character saves theirs when you open the Patron tab, and the window says how long ago that was. Expired orders drop out by themselves.
- **Cheapest mix of qualities:** when an order needs better materials, Patron Planner no longer prices everything at the best quality. It works out the cheapest split that still reaches the order's quality, for example 6 of the lower and 2 of the higher, shows both on the card, and the queue crafts with exactly that. Shopping lists follow it too.

## 0.5.5

- **Fixed: the same materials paid for several orders.** Every card counted everything you own as its own, so two orders could both say *All owned* with only enough for one. Queued orders now take their materials first, in queue order, and every other card shows what's left, with its cost, *to buy* amount and the **Nothing to buy** filter to match. The tooltip says how many are kept for your queue, and **Queue all** counts them as it goes.

## 0.5.4

- **Fixed: orders with a Spark said Can't reach.** Before crafting, Patron Planner asks the game which quality the craft reaches. The customer's Spark was sent along with that question, and the game then gave no answer, which the queue took as Can't reach. Only materials that come in qualities are sent now, and if the game still doesn't answer, the craft is no longer blocked. The cards ask the same way, so Spark orders show their real quality reach instead of Not sure.

## 0.5.3

- **Pin it:** the lock beside the close button keeps the Knowledge window open through reloads, logins and loading screens, and Escape leaves it open. It also remembers where you put it.
- **Catch-up:** each profession now shows how much catch-up knowledge is still available, beside your unspent points, and in the All characters view.
- **Fold professions:** click a profession's name to fold it away. The window grows and shrinks with what's shown.
- **Layout:** a smaller Knowledge window, and its border shows on every side.
- **Borders:** the order queue's first row, the cards, the shopping list and the Values window could lose one side of their border at some UI scales. Every border is now drawn one screen pixel wide on all four sides.

## 0.5.2

- **Knowledge window, Hide completed:** a new tick box shows only what's still to do this week. Anything waiting in your bags stays listed until you use it.
- **Treatises are read from the game:** every profession's treatise now ticks from the game's own weekly record, so it shows even for a treatise used before Patron Planner was installed.
- **Treatises and notepads now count however you use them.** Some bags use items in a way Patron Planner couldn't see; it now watches for the item's own spell as you use it, and as a backup notices the item leaving your bags with no bank, mailbox or vendor open. The first use also learns the game's own weekly record for that item, for your whole account, so characters that used theirs before Patron Planner was installed show it too.
- **Mark it yourself:** right-click a treatise or trainer's quest line to tick it for this week when Patron Planner missed the use (right-click again to undo).
- **Trainer's weekly quest:** now ticks once the quest is turned in and its notepad used, even when the notepad was used from a bag addon or before Patron Planner was installed. Every profession's trainer quest is now known, so it ticks even for one done before Patron Planner was installed.
- **Layout:** the points no longer run into the text beside them, and the window is a little wider.
- **Drops** show a plain name while the game loads the item's name, instead of "...".

## 0.5.1

- **Knowledge, gathering and disenchanting drops:** Patron Planner now learns the weekly check the game keeps for each drop as you loot it, so every character shows how many it has had, even drops looted before Patron Planner was installed. Until a drop has been learned, the count starts from install.

## 0.5.0

- **Knowledge:** a new window for every Midnight crafting and gathering profession on your character. Open it with the **Knowledge** button above the cards, a middle-click on the minimap button or `/pp knowledge`.
  - **This week:** the Thalassian Treatise, your trainer's weekly quest, the two weekly treasure drops (crafters), the gathering and disenchanting drops with how many you've had (gatherers), and the Darkmoon Faire quest while the Faire is on. Each says what's done, what's left and what to do about it, and how many points are left this week.
  - **Points waiting in your bags:** a treatise, notes or drop you haven't used yet is marked, so no knowledge sits forgotten.
  - **Treatise and notes:** the first time you use one, Patron Planner learns the weekly check the game keeps for it, so from then on every character shows it done or not, even for one used before you installed Patron Planner. A use the game turns down ("nothing new to learn") marks it done for the week too.
  - **Treasures:** all 8 one-time treasures per profession, the ones still to find first, with the zone and coordinates. Click one for a waypoint (TomTom when it's installed, otherwise a map pin).
  - **Unspent knowledge** and about how much more finishes the specialisation tree, read when you open the profession.
  - **All characters:** every character's weekly points left, treasures left and unspent knowledge at a glance, saved each time you log in on them.

## 0.4.3

- Fixed: pressing **Claim** on the next order right after a hand-in, before the order list had refreshed, could take that order out of your queue, leaving the other rows on **Busy** and the claimed order to craft by hand. The order you're claiming now stays in the queue, so its row goes on to **Craft**.

## 0.4.2

- **See what's left after every hand-in:** when you hand in an order from the queue, its card goes straight away and the order list refreshes by itself, so the tab shows the orders still waiting without pressing Search.

## 0.4.1

- Fixed: with two crafting professions, opening one profession's orders took the other profession's orders out of your queue. Each profession's queued orders now stay until they're done, expire or are gone from that profession's own list.

## 0.4.0

- **Every order tab:** the cards now show on Personal and Guild orders too, and on Public orders once you pick an item. Personal and guild cards show the customer and their note, and the Public tab shows how many claims you have left today.
- **Order queue:** press **+** on a card (or right-click it) to queue it, or **Queue all** for every profitable order on the board. Chat says why any were left out: not learned, at a loss, not enough concentration, no claims left. The queue sits beside the profession window, one row per order, with its own button: **Claim**, **Craft**, then **Hand in**. **Next** does the next step of the first order that's ready, so a whole queue goes by one button.
- **Craft uses the planned materials:** the cheapest quality that reaches what the customer asked for, the best quality when it's needed, and concentration only when the plan needs it. Just before crafting it checks again that the quality is still reached, and the button says what's missing when you're short of materials or away from your crafting table.
- **Shopping list:** everything the queued orders still need, counted once across the queue (what you own counts once, not per order), with prices. It opens anywhere, at the Auction House too. With **Auction Coach** installed, one button adds it to Auction Coach's shopping list, which tells you when each item is listed cheaply (needs Auction Coach 0.15). With **Auctionator**, one button makes an Auctionator shopping list.
- **Minimap button:** left-click for the options, right-click for the shopping list, Shift-click to show or hide the queue. `/pp minimap` hides it.
- **What things are worth to you:** a **Values** button above the cards.
  - **Concentration:** say what a point is worth in gold and orders that need it have that taken off their profit, since you can't spend it on another craft. Best, Profit and the Profitable filter all use the profit after it.
  - **Rewards without a price:** Moxie, knowledge and payout bags each get a box, and the value is added to the reward. Moxie has an **Estimate** button: what a Master's Surplus bag holds at today's prices, per Moxie.
- **Smarter numbers:**
  - Reward items are valued after the 5% AH cut, since that's what you'd get selling them.
  - The first craft of a recipe pays 10 extra Moxie, now counted.
  - Ingenuity's average refund is taken off the concentration an order costs.
  - Auction Coach is now a price source, used first when it's installed.
- **Values** and **Queue Orders** stand out in gold above the cards, so they're easy to spot.
- **Fixed:** the top border of the buttons above the cards, and the right border of the last filter, could go missing at some UI scales. Their borders are now always exactly one screen pixel.
- **Fixed:** some orders said *Any quality* when the customer had asked for one. Materials that don't come in qualities were sent along when asking the game which quality you'd reach, and the game then gave no answer. They're left out now, and when the game still can't say, the card says *Not sure* instead of guessing.

## 0.2.2

- **Fixed:** after crafting an order (most often with another crafting addon open), the cards could all disappear until you searched again. The game empties its order list for a moment while it fetches a new one, and Patron Planner was redrawing from that empty list. Now the cards stay until the new list arrives, and the board reads the list again when you come back from an order.

## 0.2.1

- **Fixed:** the last filter button (Unlearned) lost its right border when the row was too wide for the window. The buttons now tighten up to fit.

## 0.2.0

- **Materials you already own:** Patron Planner checks your bags, bank, reagent bank and warband bank. A material's count turns green when you have enough and amber when you have some, the card says how much is left to buy, and orders you can fill entirely from stock say "All in your bags".
- **Nothing to buy filter:** the orders you can craft without buying anything, because the patron supplies it all or you already own it.
- **Gold per concentration:** orders that need concentration show the profit per concentration point, and the new "Per concentration" sort puts the best use of your concentration first.
- **Options page** (Esc > Options > AddOns, or `/pp options`): price source, count materials you own as free, show silver and copper, start in Blizzard's list, and when time left turns amber.
- **Fixed:** a filter button could lose its left border at some UI scales.
- **Updated for patch 12.1.5.**

## 0.1.0

- Card view for the Patron tab of Crafting Orders: one card per order with the profit, quality needed and how to reach it, time left, what you supply and what you get.
- Summary bar: order count, how many you can craft, total profit on offer and your concentration.
- Filters: All, Can craft, Profitable, No concentration, Bonus rewards, Unlearned.
- Sort by Best, Profit, Reward or Time left.
- Hover a card for the full breakdown, hold Shift for the item, click to open the order.
- Recipes you haven't learned are greyed out at the bottom, with how to learn them.
- Prices from TradeSkillMaster or Auctionator when installed.
- "Classic list" button to switch back to Blizzard's list at any time.
