# Stickman Chaos — Online and Monetization Architecture

## Product decision

Stickman Chaos is an **offline-playable, online-enabled, ad-supported** Android game.

- Core combat, owned fighters, local progression, settings and local saves must work without a connection.
- Advertising, cloud backup, leaderboards, time-limited online events and server-verified rewards require connectivity.
- Never block the main game behind sign-in or an ad.
- Never show an interstitial during combat, a boss encounter, a pause screen or immediately after a player loses.

## Monetization model

### 1. Rewarded video (primary ad format)

Offer clearly optional rewarded placements at natural decision points:
- Double the coins earned after a completed match.
- Claim a small bonus after a daily challenge.
- Continue once after defeat, where the mode supports a revive.
- Try a fighter or cosmetic in a time-limited preview.

Rules:
- Explain the exact reward before the player opts in.
- Grant the reward only from the ad SDK's successful reward callback, never merely because an ad was requested or closed.
- Prevent duplicate grants for the same completed placement.
- If no ad is available, show a calm unavailable message and preserve the player's earned rewards.
- Do not make essential progression depend on watching ads.

### 2. Interstitial video (secondary format)

- Use only between completed rounds or when returning to a non-combat menu.
- Never interrupt gameplay, controls, loading transitions that are not ad-ready, or a player's first session.
- Initial cap: at most one interstitial after every three completed rounds, with a minimum 180-second interval.
- Do not show one if the player has just watched a rewarded ad in the same transition.
- Respect SDK frequency/capping guidance and remote configuration if later introduced.

### 3. Optional purchases

Potential later additions:
- Cosmetic fighter skins, weapon appearances, victory poses and arena themes.
- A one-time remove-interstitials purchase (rewarded ads remain optional).
- Clearly described cosmetic bundles.

Do not sell gameplay power that makes free play unfair. Use Google Play Billing for digital goods distributed through Google Play. Purchases must be restored and entitlement-checked; never trust a client-only boolean as proof of purchase.

## Technical boundaries

### Game client (Godot)

Create a small MonetizationManager boundary rather than scattering SDK calls through scenes:
- is_ads_ready()
- show_rewarded(placement_id)
- show_interstitial(placement_id)
- Signals for load state, ad opened/closed, earned reward and failure.

The manager must expose a safe no-op/unavailable state on desktop, in editor builds, when the plugin is absent, when consent is unresolved, or when there is no network/ad inventory. The game must continue normally in all these cases.

Keep gameplay reward calculation separate from ad presentation. The game should create a pending reward record for a specific placement; only the verified rewarded callback can settle that record. Prevent duplicate settlement.

### Android integration

- Use the official Google Mobile Ads SDK through a maintained Godot Android plugin or a small native Android bridge compatible with the project's exact Godot 4.8 version.
- Pin and document plugin/SDK versions. Do not copy unverified plugin binaries or claim integration is complete before an Android export and install test.
- Use Google's test ad unit IDs during development. Never click live ads during testing.
- Replace test IDs with the correct production IDs only for a release build.
- Keep ad IDs and build configuration out of gameplay scripts.

### Consent, privacy and policy

Before requesting ads:
- Implement the applicable Google consent flow (including the User Messaging Platform where required).
- Provide a privacy policy and accurate Play Data safety disclosures.
- Request only permissions needed by the chosen SDK and features.
- Respect the user's consent and limited-ad/personalized-ad choices.
- Use test devices and test inventory during development.
- Do not use deceptive placements, accidental-click layouts, forced views, or rewards that are not delivered.

This is an implementation checklist, not a claim that consent or ad SDK integration is already present.

## Online services and offline behavior

| Feature | Offline | Online |
|---|---|---|
| Core arena combat | Yes | Yes |
| Locally unlocked fighters and cosmetics | Yes | Yes |
| Local save | Yes | Yes |
| Rewarded/interstitial ads | No | Yes, when eligible |
| Cloud save backup | No | Yes |
| Leaderboards | No | Yes |
| Rotating events/daily server rewards | No | Yes |

For the first release, avoid building a custom backend unless a feature truly needs authoritative server state. Local saves can support offline play; cloud backup and leaderboards can be added as separate services later. Online leaderboard submissions must be validated/rate-limited server-side before being trusted.

## Delivery sequence

1. Finish and stabilize the core combat loop and menus.
2. Add a platform-neutral MonetizationManager interface with safe unavailable behavior.
3. Integrate a Godot 4.8-compatible Android ads plugin/bridge using test ad IDs.
4. Implement consent and privacy flows before live ad requests.
5. Add rewarded placements and test reward callback/idempotency.
6. Add conservative interstitial placement and frequency caps.
7. Add optional Play Billing products only after the game loop and store setup are ready.
8. Produce signed Android builds, install on physical devices, and test online/offline, ad unavailable, consent denied, app resume, and network-loss cases.

## Current status

This document defines the intended architecture. The repository does **not** yet contain a verified Google Mobile Ads integration, live ad unit IDs, billing integration, cloud backend, or a release-ready privacy/consent flow. Those must be implemented and tested in later milestones.
