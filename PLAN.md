# BLACKOUT native (Android)

A native Android build of BLACKOUT: Godot 4.7 for rendering, UI and input, Rust for the game rules and
everything that touches Solana, and a small Kotlin plugin for the phone wallet. Local only for now.
**Devnet only**: built without the `mainnet` feature, no mainnet keys, no real SOL.

## Why this shape

- **Same rules as the chain.** `rust/blackout-core` compiles the program's own `config.rs`, `gen.rs`,
  `state.rs` and `sim/` unchanged (through `anchor-shim`, a tiny stand-in for `anchor_lang`). The
  program's 59 sim tests, including the golden whole-night fingerprint, pass inside the app's core.
  No third copy of the rules to keep in sync.
- **Native speed.** Godot's mobile renderer (Vulkan on Android), one draw call for all walls,
  few lights, no post stack on phones.
- **Proper phone wallet.** Solana Mobile's Kotlin client (`mobile-wallet-adapter-clientlib-ktx`)
  in a Godot Android plugin: Phantom, Solflare, Seed Vault.

## Layout

```
rust/anchor-shim-macros   #[account], #[zero_copy], pubkey! for the shared files
rust/anchor-shim          the `anchor_lang` facade (Pubkey, bytemuck)
rust/blackout-core        the program's rules, compiled in (+ tests)
rust/blackout-gd          GDExtension: what Godot scenes call (maps, decoders, chain client, sim)
godot/                    the Godot project (scenes, scripts, assets copied from app/public)
android-plugin/           (to come) Kotlin MWA plugin
```

## Stages

1. **Foundation** ✅ shared rules compile and test green; Godot loads the Rust extension; the Yard
   renders from the program's map table with an operator and a flashlight.
2. ✅ **Chain client (Rust):** devnet JSON-RPC + websocket, transaction building and signing (session
   key), TEE auth token, account decoders for Room / View / World / Board / Prize, instruction
   builders (port of `app/src/chain`).
3. 🔨 **Night (offline first):** (playable vs bots on the real rules; native HUD and touch buttons in; next: animations, lighting, layout editor, live devnet) play a full night against the local sim with bots (no network):
   movement, look, shooting, loot, zone, gadgets, emotes, death, verdict. Touch controls with the
   full layout editor. Then the same night live on devnet with prediction and reconcile.
4. **Look and feel:** the Yard and the Meadow dressed like the web version, lamps, fog, flashlight
   beam, effects, operators and guns, sound.
5. **Menus:** home (landscape, shooter lobby), rooms, private codes, staked tables (devnet), daily
   prize, leaderboard, operators and Gunsmith, settings, quests, how it works, replay and VERIFY.
6. **Wallet:** Kotlin MWA plugin, connect, sign message, sign tickets (devnet SOL only).
7. **Android build:** arm64 APK, signed with a local key, tested on a real phone; FPS and battery.

## Build

```bash
cd rust && cargo test -p blackout-core && cargo build -p blackout-gd
cp target/debug/libblackout_gd.dylib ../godot/bin/
cd ../godot && godot --path .            # run on the Mac
```

Toolchain: Godot 4.7.2 (`brew install --cask godot`), Rust + `aarch64-linux-android` + cargo-ndk,
JDK 17 / Android SDK / NDK 28.2 in `~/.bubblewrap`.

Model note: the web GLBs are meshopt-compressed; they're decompressed for Godot with
`npx @gltf-transform/cli@4.2.1 dequantize`.
