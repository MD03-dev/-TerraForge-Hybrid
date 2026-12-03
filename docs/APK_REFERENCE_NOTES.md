# Supplied APK — static reference inventory

Source inspected: `/mnt/data/WorldBox_v0.2.99.apk` (43 MB uploaded in this conversation).

## What can be verified from the APK container

- Unity data string identifies engine build `2019.1.2f1`.
- Managed assemblies include `Assembly-CSharp.dll` (about 818 KB) and `Assembly-CSharp-firstpass.dll`.
- The package contains `globalgamemanagers`, `globalgamemanagers.assets`, `level0`, split `level1` data and split `sharedassets0` resources.
- ZIP inventory contains about 1,272 entries and roughly 139.2 MB of uncompressed data.
- Managed libraries include Unity purchasing/store assemblies (`UnityEngine.Purchasing.dll`, `UnityStore.dll`, `Stores.dll`) and ad/analytics libraries.

## Gameplay symbols visible in the compiled assembly

Names found in the compiled `Assembly-CSharp.dll` include:

- World/map: `WorldTileData`, `MapChunk`, `WorldBehaviour`, `WorldTimer`, `FireLayer`, `LavaLayer`.
- Units/races: `UnitStatsLibrary`, `RaceLibrary`, `SpawnController`, `Human`, `Orc`, `Dwarf`, `Dragon`.
- Settlements/buildings: `CityData`, `CityJobs`, `CityStorage`, `BuildingAnimation`, `BuildingAnimationData`, `BuildingFundament`, `NewBuilding`.
- World systems: `Religion`, `culture`, `fireLayer`, `lavaLayer`, `worldBehaviour`.
- Persistence: `SaveManager`, save-related symbols.
- Monetization: `PremiumElementsChecker`, `ButtonPremium`, `premiumOnly`, `requiresPremium`, `buyPremium`, `InitiatePurchase`, `ProcessPurchase`, `RestorePurchases`, `OnPurchaseFailed`.

These are symbol names in a compiled assembly, not proof that every corresponding feature is complete, accessible in the supplied build, or implemented exactly as its name suggests.

## What was deliberately not done

- No WorldBox C# assembly was copied, decompiled into source, modified, or bundled into TerraForge.
- No Unity asset bundle, sprite, texture, sound, font, animation, save, scene or other commercial asset was copied into TerraForge.
- No premium entitlement, purchase check, billing callback, license check or ad flow was patched or bypassed.

The inventory was used only to guide a clean-room list of comparable high-level sandbox systems. TerraForge artwork and code are separately authored for this project.

## Inspection boundary

The supplied APK contains compiled managed assemblies and Unity serialized/split resource data. This environment allowed archive inventory and string/symbol inspection, but did not have a compatible .NET decompiler or Unity asset extractor. Therefore this document is a static inventory, not a full C# decompilation or a verified sprite-by-sprite asset catalog. TerraForge does not claim to have imported those original sprites or effects.
