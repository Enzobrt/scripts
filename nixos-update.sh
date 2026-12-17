#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Actualizar NixOS
# @vicinae.mode terminal
# @vicinae.exec ["/usr/bin/env", "bash"]

set -e

cd /etc/nixos/

NIXOS_FLAKE="/etc/nixos#nixos"
NH_FLAKE="/etc/nixos"

echo "======================================"
echo "       NixOS Configuration Update"
echo "======================================"
echo

## Check if there are changes in the configuration
if git diff --quiet && git diff --cached --quiet && [ -z "$(git status --porcelain)" ]; then
    echo "No configuration changes detected, exiting."
    read -rp "¿Continuar? [y/N] " answer

    if [[ "$answer" != "y" && "$answer" != "Y" ]]; then
        echo "Cancelado."
        exit 0
    fi
fi

echo "Changes detected:"
echo "$(git status --porcelain)"

echo "→ Formating files"
echo

alejandra . &>/dev/null \
  || {
    alejandra .
    echo "❌ Formatting failed!"
    exit 1
  }

echo "✅ Formatting completed."
echo

## Stage formatted changes
git add /etc/nixos/*

echo "→ Added changes"
echo

echo "→ Ejecutando dry-build..."
echo

read -rp "¿Hacer dry-build? [Y/n] " answer

if [[ "$answer" != "n" || "$answer" != "N" ]]; then
    echo "Saltando dry-build."
else
    if ! nh os switch "$NH_FLAKE" -H nixos --dry; then
        echo
        echo "❌ dry-build ha fallado."
        echo "No se ha aplicado ningún cambio."
        exit 1
    fi
fi
# if ! sudo nixos-rebuild dry-build --flake "$NIXOS_FLAKE"; then

echo
echo "✅ dry-build correcto."
echo

notify-send -e "NixOS dry-build correcto" "¿Quieres aplicar la configuración?" --icon=software-update-available

read -rp "¿Quieres aplicar la configuración? [y/N] " answer

if [[ "$answer" != "y" && "$answer" != "Y" ]]; then
    echo "Cancelado."
    exit 0
fi

echo
echo "→ Aplicando configuración..."
echo

# sudo nixos-rebuild switch --flake "$NIXOS_FLAKE" --upgrade
# sudo nixos-rebuild switch --flake "$NIXOS_FLAKE" --upgrade &>nixos-switch.log || (cat nixos-switch.log | grep --color error && exit 1)
nh os switch "$NH_FLAKE" --update --hostname nixos

# nix-collect-garbage -d
nh clean all --keep 3

echo "======================================"
echo "       ✅ NixOS actualizado"
echo "======================================"
echo

notify-send -e "NixOS Rebuilt Correctly!" \
    --icon=software-update-available

echo "→ Generación actual: $(readlink /nix/var/nix/profiles/system | cut -d- -f2)"

git add /etc/nixos/*
