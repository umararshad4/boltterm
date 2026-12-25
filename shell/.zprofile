if [[ $BOLTTERM_PROFILE == personal && -r $_bt_base/.zprofile ]]; then
  ZDOTDIR=$_bt_base
  source "$_bt_base/.zprofile"
  ZDOTDIR=$_bt_dir
fi
