#!/bin/bash
set -e

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

backup_conflict() {
    local target_path="$1"
    local backup_path
    local backup_index=1

    if [ ! -e "$target_path" ] && [ ! -L "$target_path" ]; then
        return
    fi

    backup_path="${target_path}.old"
    while [ -e "$backup_path" ] || [ -L "$backup_path" ]; do
        backup_path="${target_path}.old.${backup_index}"
        backup_index=$((backup_index + 1))
    done

    mv -- "$target_path" "$backup_path"
    echo "Backed up: $target_path -> $backup_path"
}

# Directories the repo owns outright. An existing one is moved aside whole, so
# Omarchy's own files (e.g. its LazyVim config) don't get mixed into ours.
OWNED_DIRS=(.config/nvim .config/ghostty .config/tmux)

# True if $1 already resolves to $2, i.e. it is already stowed.
is_linked() {
    [ -e "$1" ] && [ "$(realpath "$1")" = "$(realpath "$2")" ]
}

backup_stow_conflicts() {
    local package_dir source_path target_rel dir

    for package_dir in "$DOTFILES_DIR"/*/; do
        for dir in "${OWNED_DIRS[@]}"; do
            if [ -d "$package_dir$dir" ] && ! is_linked "$HOME/$dir" "$package_dir$dir"; then
                backup_conflict "$HOME/$dir"
            fi
        done

        while IFS= read -r -d '' source_path; do
            target_rel="${source_path#"$package_dir"}"
            if ! is_linked "$HOME/$target_rel" "$source_path"; then
                backup_conflict "$HOME/$target_rel"
            fi
        done < <(find "$package_dir" \( -type f -o -type l \) -print0)
    done
}

# Omarchy rewrites some of its own files, so these are copied rather than linked.
copy_omarchy_config() {
    local source_path target_path

    while IFS= read -r -d '' source_path; do
        target_path="$HOME/.config/omarchy/${source_path#"$DOTFILES_DIR/.omarchy/"}"
        if cmp -s "$source_path" "$target_path"; then
            continue
        fi
        backup_conflict "$target_path"
        mkdir -p "$(dirname "$target_path")"
        cp -p "$source_path" "$target_path"
    done < <(find "$DOTFILES_DIR/.omarchy" -type f -print0)

    # Bar widget used by shell.json (third party).
    local spaces="$HOME/.config/omarchy/plugins/tornikegomareli.spaces"
    if [ ! -d "$spaces" ]; then
        git clone https://github.com/tornikegomareli/omarchy-spaces "$spaces"
    fi
}

# 1. Install required packages
PACKAGES=(
    zsh
    fzf
    neovim
    ghostty
    hyprland
    tmux
    emacs
    stow
    git
    python
    claude-code
)

omarchy-pkg-add "${PACKAGES[@]}"

# 2. Install Nerd Font
mkdir -p ~/.local/share/fonts
if [ ! -f ~/.local/share/fonts/DroidSansMNerdFont-Regular.otf ]; then
    curl -fLo ~/.local/share/fonts/DroidSansMNerdFont-Regular.otf \
        https://github.com/ryanoasis/nerd-fonts/raw/HEAD/patched-fonts/DroidSansMono/DroidSansMNerdFont-Regular.otf
fi

# 3. Install oh-my-zsh (keep original .zshrc)
ZSHRC_BACKUP=""
if [ -f "$HOME/.zshrc" ]; then
    ZSHRC_BACKUP=$(mktemp)
    cp "$HOME/.zshrc" "$ZSHRC_BACKUP"
fi
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi
if [ -n "$ZSHRC_BACKUP" ]; then
    cp "$ZSHRC_BACKUP" "$HOME/.zshrc"
    rm "$ZSHRC_BACKUP"
fi

# 4. Backup anything that would conflict with stow.
backup_stow_conflicts

# 5. Link dotfiles via stow
cd "$DOTFILES_DIR"
mkdir -p "$HOME/.config" "$HOME/.local"
stow --verbose --target="$HOME" --restow */

# 6. Omarchy bar, hooks and bar plugin
copy_omarchy_config

echo "Done! Restart Hyprland."
