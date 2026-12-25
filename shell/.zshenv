# Only the initial PTY uses this directory. Keep the user's global environment.
typeset -g _bt_dir=$ZDOTDIR _bt_base=${BOLTTERM_USER_DOTDIR:-$HOME}
if [[ -r $_bt_base/.zshenv && ! $_bt_base/.zshenv -ef $_bt_dir/.zshenv ]]; then
  ZDOTDIR=$_bt_base
  source "$_bt_base/.zshenv"
  ZDOTDIR=$_bt_dir
fi
