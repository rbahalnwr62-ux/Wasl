# SUDAN LIFE: Economy and Interaction Systems

**Document status:** Draft v0.1
**Depends on:** 01 GDD, 02 TDD, 03 Architecture, 06 Streaming

## Currency

The fictional currency is Nile Pound (NP). v1 uses whole units only. Western numerals are the English default; Arabic-Indic numerals are available as a setting.

## Economy

Money sources include taxi fares, deliveries, contracts, farming, businesses, property rent, and story rewards.

Money sinks include fuel, repairs, maintenance, insurance, rent, business stock, vehicles, properties, and items.

All transactions use `USudanEconomySubsystem::RequestTransaction()`. The economy owns balance, transaction logs, prices, wages, ownership, and passive income ticks.

## Property

Homes, shops, cafés, garages, and workshops can be owned or rented according to type. Hospitals, government buildings, and schools are not purchasable.

Owned properties store items and vehicles and may generate gameplay state or income.

## Businesses

The v1 business loop is buy or lease, stock goods, set prices, hire staff, earn revenue, and reinvest.

One business type is enabled in full and remains to be decided between café and shop.

## Jobs

Taxi driver, delivery driver, market porter, farm worker, and shop assistant jobs are data-driven with schedules and payment tables.

Farming is optional and uses designated fictional plots. Crops, seasons, and prices require agricultural review.

## Interaction

Doors, shops, vehicles, NPCs, garages, clinics, offices, and market stalls use `ISudanInteractable` and context prompts. Prompts are localized and respect RTL layout.

## Interiors

Most buildings use modular room templates. Unique interiors are reserved for landmarks and story-critical buildings.

## Status

Planned. No economy or interaction system is implemented.
