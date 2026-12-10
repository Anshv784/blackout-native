# BLACKOUT for Solana Seeker (work in progress)

Native Android app for [BLACKOUT](https://playblackout.fun), the on-chain fog-of-war battle royale on Solana + MagicBlock.

**Status: not finished.** This build runs on **devnet only** (no real SOL). The web version is live on mainnet at https://playblackout.fun.

- Godot 4 for rendering, UI and touch controls
- Rust core that compiles the on-chain program's own game rules, so the app and the chain can't drift
- Kotlin plugin for Solana Mobile Wallet Adapter (Seed Vault, Phantom, Solflare)

Done: home and menus, practice vs bots, online devnet nights, room lobby, both maps, gunsmith skins, leaderboard and daily prize, results, touch layout editor.
Still to do: real-device testing on Seeker, staked tables through the phone wallet, replay viewer, mainnet build, dApp Store listing.

Preview APK (devnet): see [Releases](../../releases).

Build notes and design: [PLAN.md](PLAN.md).
