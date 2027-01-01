#!/usr/bin/env bash
# Deletes client-only mods from the server's mods folder.
# Put this in the server's main folder (next to "mods") and run it after each pack update:
#   bash serverify.sh            delete the mods
#   bash serverify.sh --dry-run  only show what would be deleted
#
# Do NOT add SimplyTooltips: it is marked client-only, but Simply More needs it on the server.

cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

# Safety: this file also lives in the Windows client profile, where it would delete mods you need.
if [ "$(uname -s)" != "Linux" ]; then
    echo "This looks like a client install, not the server. Nothing was deleted." >&2
    exit 1
fi
[ -d mods ] || { echo "No mods folder found next to this script." >&2; exit 1; }

dry_run=false
case "${1:-}" in
    "") ;;
    --dry-run) dry_run=true ;;
    *) echo "Usage: bash serverify.sh [--dry-run]" >&2; exit 1 ;;
esac

# File name up to the version; the rest is matched by a wildcard.
mods=(
    "AdvancementPlaques-"
    "AmbientEnvironment-"
    "AmbientSounds_"
    "AsyncParticles-"
    "BadOptimizations-"
    "BetterAdvancements-"
    "BetterGrassify-"
    "CameraOverhaul-"
    "CleanF3-"
    "Controlling-"
    "CutThrough-"
    "Drip Sounds-"
    "EuphoriaPatcher-"
    "GPUTape-"
    "Highlighter-"
    "ImmediatelyFast-"
    "InventoryProfilesNext-"
    "ItemBorders-"
    "Ixeris-"
    "LegendaryTooltips-"
    "MouseTweaks-"
    "ParticleEffects-"
    "Prism-"
    "ResourcePackOverrides-"
    "Searchables-"
    "ShoulderSurfing-"
    "TravelersTitles-"
    "asynclogger-"
    "athena-"
    "bbe-"
    "better_modlist-"
    "betterbiomeblend-"
    "cave_dust_rethinking-"
    "chat_heads-"
    "chatanimation-"
    "colorwheel-"
    "colorwheel_patcher-"
    "continuity-"
    "createbetterfps-"
    "cwb-"
    "durabilitytooltip-"
    "dynamic-fps-"
    "dynamiccrosshair-"
    "dynamicsurroundings-"
    "enhanced_attack_indicator-"
    "entity_model_features-"
    "entity_texture_features-"
    "entityculling-"
    "explosiveenhancement-"
    "fallingleaves-"
    "firstperson-"
    "freecam-"
    "gnetum-"
    "handson_vanilla-"
    "highlight-"
    "iris-"
    "libIPN-"
    "lightspeed-"
    "make_bubbles_pop-"
    "modelfix-"
    "moreculling-"
    "mousetweaks-x-accessories-fix-"
    "netprodis-"
    "notenoughanimations-"
    "particle_core-"
    "particlerain-"
    "particular-"
    "reactivemusic-"
    "rsls-"
    "shwgconfig-"
    "skinlayers3d-"
    "smooth_steps-"
    "smooth_swapping-"
    "smoothswapping-"
    "sodium-extra-"
    "sodium-neoforge-"
    "sounds-"
    "waveycapes-"
)

shopt -s nullglob
count=0
for name in "${mods[@]}"; do
    files=("mods/$name"*.jar)
    if [ ${#files[@]} -eq 0 ]; then
        echo "not found: $name*.jar"
        continue
    fi
    for file in "${files[@]}"; do
        if $dry_run; then
            echo "would delete: $file"
        elif rm -f -- "$file"; then
            echo "deleted: $file"
        else
            echo "FAILED to delete: $file" >&2
            continue
        fi
        count=$((count + 1))
    done
done

if $dry_run; then echo "$count mods would be deleted."; else echo "$count mods deleted."; fi
