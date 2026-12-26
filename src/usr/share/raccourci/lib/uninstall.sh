# shellcheck shell=bash
# uninstall.sh : désinstallation de raccourci depuis le CLI (raccourci uninstall).

rc_cmd_uninstall() {
  local purge=0 userdata=0 allusers=0 action
  while [ $# -gt 0 ]; do
    case "$1" in
      --purge) purge=1 ;;
      --user-data) userdata=1 ;;
      --all-users) allusers=1; userdata=1 ;;
      -y|--yes) RC_ASSUME_YES=1 ;;
      *) die "option inconnue : $1 (voir : raccourci help)" ;;
    esac
    shift
  done
  action="remove"
  [ "$purge" = "1" ] && action="purge"

  printf '%sDésinstallation de raccourci %s%s\n\n' "$C_BOLD" "$RC_VERSION" "$C_RESET"
  say "Seront retirés :"
  say "  le CLI, les modules et la bannière de connexion (/etc/update-motd.d/99-raccourci)"
  say "  le chargement des raccourcis dans /etc/bash.bashrc et /etc/zsh/zshrc"
  say "  les complétions et la page de manuel"
  if [ "$purge" = "1" ]; then
    say "  la configuration /etc/raccourci et le dépôt APT raccourci s'il a été ajouté"
  else
    say "Conservés : /etc/raccourci (utilisez --purge pour les retirer)"
  fi
  if [ "$userdata" = "1" ]; then
    if [ "$allusers" = "1" ]; then
      say "  les raccourcis personnalisés de TOUS les utilisateurs"
    else
      say "  vos raccourcis personnalisés ($RC_CUSTOM_USER) : pensez à : raccourci export sauvegarde.sh"
    fi
  else
    say "Conservés : vos raccourcis personnalisés (--user-data pour les supprimer)"
  fi
  say ""
  rc_confirm "Confirmer la désinstallation ?" || die "désinstallation annulée"

  if [ "$userdata" = "1" ]; then
    rm -f "$RC_CUSTOM_USER"
    rm -rf "$(dirname "$RC_CONF_USER")"
    ok "données de l'utilisateur courant supprimées"
  fi
  if [ "$allusers" = "1" ]; then
    rc_sudo sh "$RC_LIB_DIR/cleanup.sh" --all-users-data
  fi

  if rc_is_dpkg_installed; then
    info "apt-get $action raccourci"
    rc_sudo apt-get "$action" -y raccourci
    if [ "$purge" = "1" ]; then
      rc_sudo rm -f /etc/apt/sources.list.d/raccourci.list /etc/apt/sources.list.d/raccourci.sources \
        /etc/apt/keyrings/raccourci.gpg /usr/share/keyrings/raccourci.gpg
      rc_sudo rm -f /etc/bash.bashrc.pre-raccourci /etc/zsh/zshrc.pre-raccourci
    fi
  else
    info "installation hors paquet : nettoyage manuel"
    if [ "$purge" = "1" ]; then
      rc_sudo sh "$RC_LIB_DIR/cleanup.sh" --system --purge
    else
      rc_sudo sh "$RC_LIB_DIR/cleanup.sh" --system
    fi
  fi
  ok "raccourci est désinstallé"
  say "Les raccourcis restent actifs dans les terminaux déjà ouverts : ouvrez-en un nouveau ou lancez : exec \$SHELL"
}
