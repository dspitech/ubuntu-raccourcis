# shellcheck shell=bash
# doctor.sh : diagnostic de la machine et installation des dépendances.
# Chaque dépendance est notée commande:paquet.

RC_DEPS_CORE="curl:curl ss:iproute2 sudo:sudo"
RC_DEPS_STD="fzf:fzf htop:htop tree:tree unzip:unzip ufw:ufw"
RC_DEPS_EXTRA="git:git rsync:rsync 7z:p7zip-full lsof:lsof smartctl:smartmontools"
RC_DEPS_APPS="docker:docker.io nginx:nginx certbot:certbot fail2ban-client:fail2ban"

RC_MISSING_PKGS=""
RC_KO=0

rc_doctor_check() { # groupe niveau (KO|--)
  local group="$1" level="$2" dep cmd pkg p
  for dep in $group; do
    cmd="${dep%%:*}"; pkg="${dep##*:}"
    if p="$(command -v "$cmd" 2>/dev/null)"; then
      printf '  %s[OK]%s %-14s %s\n' "$C_GREEN" "$C_RESET" "$cmd" "$p"
    else
      if [ "$level" = "KO" ]; then
        printf '  %s[KO]%s %-14s manquant (paquet : %s)\n' "$C_RED" "$C_RESET" "$cmd" "$pkg"
        RC_KO=$((RC_KO + 1))
      else
        printf '  %s[--]%s %-14s absent (paquet : %s)\n' "$C_YELLOW" "$C_RESET" "$cmd" "$pkg"
      fi
      RC_MISSING_PKGS="$RC_MISSING_PKGS $pkg"
    fi
  done
}

rc_doctor_integration() {
  local f
  # shellcheck source=/dev/null
  [ -r "$RC_LIB_DIR/integrate.sh" ] && . "$RC_LIB_DIR/integrate.sh"
  for f in /etc/bash.bashrc /etc/zsh/zshrc; do
    [ -f "$f" ] || { printf '  %s[--]%s %-24s absent (shell non installé)\n' "$C_YELLOW" "$C_RESET" "$f"; continue; }
    if grep -qxF '# >>> raccourci >>>' "$f"; then
      printf '  %s[OK]%s %-24s bloc de chargement présent\n' "$C_GREEN" "$C_RESET" "$f"
    else
      printf '  %s[KO]%s %-24s bloc absent : lancez "sudo raccourci repair"\n' "$C_RED" "$C_RESET" "$f"
      RC_KO=$((RC_KO + 1))
    fi
  done
  if [ -x /etc/update-motd.d/99-raccourci ]; then
    printf '  %s[OK]%s %-24s exécutable\n' "$C_GREEN" "$C_RESET" "/etc/update-motd.d/99-raccourci"
  else
    printf '  %s[KO]%s %-24s absent ou non exécutable\n' "$C_RED" "$C_RESET" "/etc/update-motd.d/99-raccourci"
    RC_KO=$((RC_KO + 1))
  fi
  if [ -f "$RC_CUSTOM_USER" ]; then
    if bash -n "$RC_CUSTOM_USER" 2>/dev/null; then
      printf '  %s[OK]%s %-24s syntaxe valide\n' "$C_GREEN" "$C_RESET" "$RC_CUSTOM_USER"
    else
      printf '  %s[KO]%s %-24s erreur de syntaxe\n' "$C_RED" "$C_RESET" "$RC_CUSTOM_USER"
      RC_KO=$((RC_KO + 1))
    fi
  fi
}

rc_cmd_doctor() {
  local fix=0 apps=0 pkgs p count
  while [ $# -gt 0 ]; do
    case "$1" in
      --fix) fix=1 ;;
      --apps|--all) apps=1 ;;
      -y|--yes) RC_ASSUME_YES=1 ;;
      *) die "option inconnue : $1" ;;
    esac
    shift
  done
  RC_MISSING_PKGS=""; RC_KO=0
  printf '%sraccourci %s : diagnostic%s\n\n' "$C_BOLD" "$RC_VERSION" "$C_RESET"
  printf '%sSystème%s\n' "$C_BOLD" "$C_RESET"
  printf '  %-10s %s\n' "OS" "$(. /etc/os-release 2>/dev/null; printf '%s' "${PRETTY_NAME:-inconnu}")"
  printf '  %-10s %s\n' "Bash" "$BASH_VERSION"
  printf '  %-10s %s\n' "Utilisateur" "$(id -un) (uid $(id -u))"
  printf '  %-10s %s\n' "Raccourcis" "$(rc_catalog | wc -l) chargés"
  printf '\n%sDépendances indispensables%s\n' "$C_BOLD" "$C_RESET"
  rc_doctor_check "$RC_DEPS_CORE" KO
  printf '\n%sOutils recommandés%s\n' "$C_BOLD" "$C_RESET"
  rc_doctor_check "$RC_DEPS_STD" --
  printf '\n%sOutils complémentaires%s\n' "$C_BOLD" "$C_RESET"
  rc_doctor_check "$RC_DEPS_EXTRA" --
  printf '\n%sApplications (installation uniquement avec --fix --apps)%s\n' "$C_BOLD" "$C_RESET"
  if [ "$apps" = "1" ]; then rc_doctor_check "$RC_DEPS_APPS" --; else
    local dep
    for dep in $RC_DEPS_APPS; do
      if command -v "${dep%%:*}" >/dev/null 2>&1; then
        printf '  %s[OK]%s %-14s installé\n' "$C_GREEN" "$C_RESET" "${dep%%:*}"
      else
        printf '  %s[--]%s %-14s absent (paquet : %s)\n' "$C_YELLOW" "$C_RESET" "${dep%%:*}" "${dep##*:}"
      fi
    done
  fi
  printf '\n%sIntégration%s\n' "$C_BOLD" "$C_RESET"
  rc_doctor_integration
  count="$(rc_conflicts_list | wc -l)"
  printf '\n%sConflits%s\n  %s raccourci(s) masquent une commande existante (voir : raccourci conflicts)\n' "$C_BOLD" "$C_RESET" "$count"

  # shellcheck disable=SC2086
  pkgs="$(printf '%s\n' $RC_MISSING_PKGS | sort -u | tr '\n' ' ')"
  printf '\n'
  if [ -n "${pkgs// /}" ]; then
    if [ "$fix" = "1" ]; then
      say "Paquets à installer : $pkgs"
      if rc_confirm "Les installer maintenant ?"; then
        rc_sudo apt-get update
        for p in $pkgs; do
          rc_sudo apt-get install -y "$p" || warn "installation impossible : $p"
        done
      fi
    else
      say "Paquets manquants : $pkgs"
      say "Tout installer d'un coup : raccourci doctor --fix   (ajoutez --apps pour Docker, Nginx, certbot, Fail2Ban)"
    fi
  else
    ok "aucune dépendance manquante"
  fi
  if [ "$RC_KO" -gt 0 ]; then
    err "$RC_KO problème(s) bloquant(s)"
    return 1
  fi
  ok "diagnostic terminé"
}
