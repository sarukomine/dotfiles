
CACHE_PATH="$HOME/.cache"
DOTFILES="$HOME/.dotfiles"

# Create the .cache directory if it doesn't exist
[[  -d $CACHE_PATH  ]] || mkdir -p $CACHE_PATH

# Set the ZSH compdump cache directory
ZSH_COMPDUMP_PATH="$CACHE_PATH/zsh/zcompdump"
ZSH_COMPDUMP="$ZSH_COMPDUMP_PATH/.zcompdump-${HOST%%.*}-${ZSH_VERSION}"

# Create the ZSH compdump cache if it doesn't exist
[[  -d $ZSH_COMPDUMP_PATH  ]] || mkdir -p $ZSH_COMPDUMP_PATH

ZSH_COMPDUMP_FILES=($ZSH_COMPDUMP_PATH/.zcompdump*(Nm-20))

if (( $#ZSH_COMPDUMP_FILES )); then
  autoload -Uz compinit -C -d $ZSH_COMPDUMP
else
  autoload -Uz compinit -d $ZSH_COMPDUMP
fi

export HOMEBREW_NO_ENV_HINTS=1
export HOMEBREW_NO_ASK=1

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="robbyrussell"

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git)

source $ZSH/oh-my-zsh.sh

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
alias dotfiles="cd $DOTFILES"
alias reload="exec $SHELL"
alias brewup="brew update && brew upgrade && brew autoremove && brew cleanup && brew doctor"
