# Private Dec 14 store · December 29, 2026

Creator Hub accepted the original 13 icons on December 27. On December 29 the owner approved listing Voice Mastery at 499 Robux. Creator Hub confirmed the sale price and received the icon for moderation. Prices below are base prices. Both existing developer products retained managed pricing.

| Listing | ID | Robux | Icon |
|---|---:|---:|---|
| Finisher Effects | 2133757626 | 249 | [Burst](Finishers.png) |
| Extra Loadouts | 2133809323 | 99 | [Cards](Loadouts.png) |
| Aura Collection | 2134095130 | 199 | [Aura](Aura.png) |
| Afterimage | 2133667768 | 99 | [Trail](Afterimage.png) |
| Freerunner | 2134272289 | 99 | [Jump](Freerunner.png) |
| Echo Board | 2134184989 | 199 | [Board](EchoBoard.png) |
| 2× Experience | 2134095129 | 249 | [Shield](DoubleXP.png) |
| VIP | 2133629421 | 79 | [Crown](VIP.png) |
| Premium Beam Styles | 2133803383 | 299 | [Beam](PremiumBeam.png) |
| Spectrum | 2134188927 | 149 | [Prism](Spectrum.png) |
| 2× Movement Speed | 2133555812 | 249 | [Lightning](DoubleSpeed.png) |
| Voice Mastery | 2134762111 | 499 | [Voice](VoiceMastery.png) |
| 2× Coins Boost, 30 min | 3753586866 | 39 | [Gold flask](BoostCoins.png) |
| 2× XP Boost, 30 min | 3753586648 | 39 | [Blue flask](BoostXP.png) |

The local code recognizes the twelve permanent passes on join in the two Private Dec 14 places. Voice Mastery requires a separate deployment to both places before it benefits players. Keep QA checkout disabled. The flask IDs are references only and must stay out of the live receipt flow until separately tested and approved.

StoreArt.cs is the source for this set. Compile with System.Drawing on Windows and run from the repository root to regenerate the PNGs and preview sheet. Regeneration replaces those local image files.
