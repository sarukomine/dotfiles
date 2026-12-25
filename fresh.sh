#!/usr/bin/env bash

echo "正在設定你的 Mac…"

# Ask for administrator password upfront and keep the sudo timestamp alive
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# Check for Oh My Zsh and install if we don't have it
if [ ! -d ~/.oh-my-zsh ]; then
    /bin/sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

# Check for Homebrew and install if we don't have it
if ! command -v brew >/dev/null 2>&1; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> $HOME/.zprofile
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Copy the ~/.zshrc stub into place; the tracked config lives in ~/.dotfiles/.zshrc.
# Back up the existing local ~/.zshrc first, since apps may have appended their own lines.
if [[ -f "$HOME/.zshrc" ]]; then
    ZSHRC_BACKUP="$HOME/.zshrc.before-dotfiles.$(date +%Y%m%d-%H%M%S)"

    cp -p "$HOME/.zshrc" "$ZSHRC_BACKUP"

    echo "已將 ~/.zshrc 備份至 $ZSHRC_BACKUP"
fi

rm -f "$HOME/.zshrc"

cp "$HOME/.dotfiles/.zshrc.stub" "$HOME/.zshrc"

# Symlink Ghostty config from .dotfiles
GHOSTTY_CONFIG_DIR="$HOME/Library/Application Support/com.mitchellh.ghostty"

mkdir -p "$GHOSTTY_CONFIG_DIR"
rm -f "$GHOSTTY_CONFIG_DIR/config.ghostty"

ln -s "$HOME/.dotfiles/apps/ghostty/config" "$GHOSTTY_CONFIG_DIR/config.ghostty"

# Update Homebrew recipes
/opt/homebrew/bin/brew update
/opt/homebrew/bin/brew trust --tap lerd-env/lerd

# Install all our dependencies with bundle (See Brewfile)
if ! /opt/homebrew/bin/brew bundle --file "$HOME/.dotfiles/Brewfile"; then
    printf '\n\033[31m%s\033[0m\n\n' '錯誤：brew bundle 執行失敗。請修正上述問題後再重新執行。' >&2

    exit 1
fi

# Install Setapp apps listed in apps/setapp/AppList (Setapp must be signed in first)
SETAPP_APP_LIST="$HOME/.dotfiles/apps/setapp/AppList"

if grep -Eq '^[[:space:]]*[^#[:space:]]' "$SETAPP_APP_LIST" 2>/dev/null; then
    if ! "$HOME/.dotfiles/apps/setapp/install.sh" "$SETAPP_APP_LIST"; then
        printf '\n\033[38;5;208m%s\033[0m\n' '警告：暫時未能安裝 Setapp 內的應用程式。請先開啟 Setapp 並登入，然後執行：
  ~/.dotfiles/apps/setapp/install.sh' >&2
    fi
fi

# Set macOS preferences - we will run this last because this will reload the shell
source "$HOME/.dotfiles/.macos"

# Remind the user to set Battery Health manually only if the charge limit is not 85%
CHARGE_LIMIT_UI="$(defaults read com.apple.batteryui.charging.mac com.apple.batteryui.charging.mac.prior.limit 2>/dev/null || true)"
CHARGE_LIMIT_PMSET="$(pmset -g battlimit 2>/dev/null || true)"

if [[ "$CHARGE_LIMIT_UI" != "85" ]] && [[ ! "$CHARGE_LIMIT_PMSET" =~ (^|[^0-9])85([^0-9]|$) ]]; then
    printf '%s\n' '提醒：請到「系統設定 → 電池 → 電池健康度」手動設定：充電上限 85%、開啟最佳化電池充電。'
fi

# LaunchOS has no CLI or URL scheme for importing backups, so remind the user to import it manually
LAUNCHOS_BACKUP="$HOME/.dotfiles/apps/launchos/backup.launchos"

if [[ -f "$LAUNCHOS_BACKUP" ]]; then
    printf '\n%s\n' "提醒：請在 LaunchOS 手動匯入 ${LAUNCHOS_BACKUP}（選擇「匯入備份」），完成後按「確認匯入」。匯入會覆蓋目前的 layout。"
fi

printf '\n完成。請注意，部分變更需要登出或重新啟動後才會生效。\n'
