#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later OR LicenseRef-Amon-Commercial
# Copyright (C) 2026 0x9Angel.

if [ -z "${BASH_VERSION:-}" ]; then
  echo "This installer needs bash: curl -fsSL https://paquets.amon.network/install.sh | bash" >&2
  exit 1
fi
set -euo pipefail

settings() {
  VERSION="2.5.3"
  FINGERPRINT="6A996374CF1C50EC6833015223A08A57FCB900C4"
  FINGERPRINT_SHOWN="6A99 6374 CF1C 50EC 6833 0152 23A0 8A57 FCB9 00C4"
  NEXT_FINGERPRINTS=()
  RETIRED_FINGERPRINTS=()
  INSTALLER_KEY="RWSmYhrWtdu0IYxymoTXE7flKwsmhkYmPoPRELAQoPBRL0K4Z8tcaCpY"
  NEEDED_GLIBC="2.35"
  SITE="https://paquets.amon.network"
  RELEASES="https://github.com/0x9Angel/amon-releases/releases"
  COMMAND="curl -fsSL $SITE/install.sh | bash"
  CONTACT="SoraCorporation@proton.me"
  PACKAGE="amon-messenger"

  OS_RELEASE="/etc/os-release"
  MOUNTS="/proc/self/mounts"
  OSTREE="/run/ostree-booted"
  SNAPS="/snap/"
  FUSE="/dev/fuse"
  SYSTEM_FILES="/usr"
  APT_KEY="/usr/share/keyrings/amon-archive-keyring.gpg"
  APT_SOURCE="/etc/apt/sources.list.d/amon-messenger.sources"
  APT_LISTS="/var/lib/apt/lists"
  APT_ARCHIVES="/var/cache/apt/archives"
  RPM_KEY="/etc/pki/rpm-gpg/RPM-GPG-KEY-amon"
  DNF_REPOSITORY="/etc/yum.repos.d/amon-messenger.repo"
  DNF4_CACHE="/var/cache/dnf"
  DNF5_CACHE="/var/cache/libdnf5"
  ZYPPER_REPOSITORY="/etc/zypp/repos.d/amon-messenger.repo"
  ZYPPER_CACHE="/var/cache/zypp"
  PACMAN_CONF="/etc/pacman.conf"
  OLD_PROGRAM="/usr/local/bin/crypto-messenger"
  OLD_ENTRY="/usr/share/applications/crypto-messenger.desktop"

  WORK=""
  STAGED=""
  EXPLAINED=no
  KEY_STAYS=no
  ROOT=()
  UNDO=()
}

apt_source() {
  printf '%s\n' \
    "Types: deb" \
    "URIs: https://paquets.amon.network/apt" \
    "Suites: stable" \
    "Components: main" \
    "Architectures: amd64" \
    "Signed-By: /usr/share/keyrings/amon-archive-keyring.gpg"
}

rpm_repository() {
  printf '%s\n' \
    "[amon-messenger]" \
    "name=Amon Messenger" \
    "baseurl=https://paquets.amon.network/rpm" \
    "enabled=1" \
    "autorefresh=1" \
    "skip_if_unavailable=1" \
    "gpgcheck=1" \
    "repo_gpgcheck=1" \
    "pkg_gpgcheck=1" \
    "includepkgs=amon-messenger" \
    "gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-amon"
}

pacman_section() {
  printf '%s\n' \
    "[amon]" \
    "SigLevel = Required" \
    "Server = https://paquets.amon.network/arch/\$arch"
}

desktop_entry() {
  printf '%s\n' \
    "[Desktop Entry]" \
    "Type=Application" \
    "Name=Amon Messenger" \
    "Comment=End-to-end encrypted messenger" \
    "Comment[fr]=Messagerie chiffrée de bout en bout" \
    "Exec=\"$APP\"" \
    "Icon=$ICON" \
    "Terminal=false" \
    "Categories=Network;InstantMessaging;" \
    "StartupWMClass=tauri-app" \
    "X-AppImage-Version=$NEW"
}

update_command() {
  local kind name names=()
  while read -r _ kind name; do
    [ "$kind" != -f ] || names+=("$name")
  done <<<"$(declare -F)"
  printf '%s\n' \
    "#!/usr/bin/env bash" \
    "# SPDX-License-Identifier: AGPL-3.0-or-later OR LicenseRef-Amon-Commercial" \
    "# Copyright (C) 2026 0x9Angel." \
    "set -euo pipefail"
  declare -f "${names[@]}"
  echo '{ main --appimage "$@" </dev/null; }'
}

choose_language() {
  FRENCH=no
  case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
    fr | fr_* | fr.* | fr@*) FRENCH=yes ;;
  esac
}

say() {
  if [ "$FRENCH" = yes ]; then printf '%s\n' "$1"; else printf '%s\n' "$2"; fi
}

warn() {
  say "Attention : $1" "Warning: $2" >&2
}

die() {
  EXPLAINED=yes
  echo >&2
  say "$1" "$2" >&2
  exit 1
}

usage() {
  say "Installe ou met à jour Amon Messenger sous Linux (x86_64).

  $COMMAND
  $COMMAND -s -- [options]

Avec apt, dnf, zypper ou pacman, ce script ajoute le dépôt d'Amon Messenger et
la clé qui le signe, puis installe l'application avec cet outil. Ensuite, la mise
à jour habituelle du système met aussi l'application à jour. Sur les autres
distributions, il place l'AppImage dans ~/.local/bin.

Il dit d'abord ce qu'il va faire, puis il demande. Il ne touche jamais à vos
messages, qui sont dans ~/.crypto.

  --appimage    installer l'AppImage dans votre dossier personnel, même si votre
                système a un paquet
  --uninstall   enlever ce que ce script a ajouté, et garder vos messages
  --yes         répondre oui à toutes les questions
  --dry-run     dire ce qui serait fait, et ne rien changer
  --help        afficher cette aide" \
    "Installs or updates Amon Messenger on Linux (x86_64).

  $COMMAND
  $COMMAND -s -- [options]

With apt, dnf, zypper or pacman, this script adds the Amon Messenger repository
and the key that signs it, then installs the app with that tool. From then on,
the usual update of the system updates the app too. On other distributions, it
puts the AppImage in ~/.local/bin.

It first says what it will do, then asks. It never touches your messages, which
are in ~/.crypto.

  --appimage    install the AppImage in your home folder, even when your system
                has a package
  --uninstall   remove what this script added, and keep your messages
  --yes         answer yes to every question
  --dry-run     say what would be done, and change nothing
  --help        show this text"
}

options() {
  GIVEN="$*"
  ACTION=install
  FORM=""
  YES=no
  DRY_RUN=no
  while [ $# -gt 0 ]; do
    case "$1" in
      --appimage) FORM=appimage ;;
      --uninstall) ACTION=uninstall ;;
      -y | --yes) YES=yes ;;
      --dry-run) DRY_RUN=yes ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        say "Option inconnue : $1" "Unknown option: $1" >&2
        echo >&2
        usage >&2
        exit 2
        ;;
    esac
    shift
  done
}

start() {
  local tool
  if ! [[ "$FINGERPRINT" =~ ^[0-9A-F]{40}$ && "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] \
    || [ "${FINGERPRINT_SHOWN// /}" != "$FINGERPRINT" ]; then
    die "Cette copie du script vient du code source : il lui manque l'empreinte de la clé. Prenez celle du site :
  $COMMAND" \
      "This copy of the script comes from the source code: it lacks the fingerprint of the key. Take the one of the site:
  $COMMAND"
  fi
  for tool in curl sed grep; do
    command -v "$tool" >/dev/null 2>&1 \
      || die "Il manque $tool. Installez-le avec les outils de votre système, puis relancez la commande." \
        "$tool is missing. Install it with the tools of your system, then run the command again."
  done
  if [[ "$(command -v curl)" == "$SNAPS"* ]]; then
    die "Votre curl vient de snap : il ne peut pas écrire là où ce script télécharge. Remplacez-le par celui de votre système, puis relancez la commande :
  sudo snap remove curl
  sudo apt install curl" \
      "Your curl comes from snap: it cannot write where this script downloads. Replace it with the one of your system, then run the command again:
  sudo snap remove curl
  sudo apt install curl"
  fi
  umask 022
  trap leave EXIT
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM
  WORK="$(mktemp -d "${TMPDIR:-/tmp}/amon-install.XXXXXXXX")"
}

leave() {
  local status=$?
  set +e
  trap - EXIT
  trap '' HUP INT TERM
  [ -z "$STAGED" ] || rm -f "$STAGED"
  if [ "$status" -ne 0 ]; then
    [ "$EXPLAINED" = yes ] \
      || say "Le script s'est arrêté avant la fin (code $status)." "The script stopped before the end (status $status)." >&2
    if installed_all_the_same; then
      say "Amon Messenger a quand même été installé ou mis à jour : le dépôt et la clé restent en place." \
        "Amon Messenger was installed or updated all the same: the repository and the key stay in place." >&2
    else
      undo
    fi
  fi
  [ -z "$WORK" ] || rm -rf "$WORK"
  exit "$status"
}

installed_all_the_same() {
  [ "${#UNDO[@]}" -gt 0 ] && [ "$FORM" = package ] && [ "$ACTION" = install ] || return 1
  NOW="$(installed_package "$PACKAGE")"
  [ -n "$NOW" ] && [ "$NOW" != "$INSTALLED" ]
}

undo() {
  local at="${#UNDO[@]}" left=()
  [ "$at" -gt 0 ] || return 0
  say "J'annule ce que cette commande avait changé." "Undoing what this command had changed." >&2
  while [ "$at" -gt 0 ]; do
    at=$((at - 3))
    undo_one "${UNDO[@]:at:3}" || left+=("${UNDO[at + 1]}")
  done
  if [ "${#left[@]}" -eq 0 ] && [ "$KEY_STAYS" = yes ]; then
    say "Votre système est comme avant, mais avec la bonne clé." "Your system is as it was, but with the right key." >&2
  elif [ "${#left[@]}" -eq 0 ]; then
    say "Votre système est comme avant." "Your system is as it was." >&2
  else
    say "Il reste ceci, à enlever à la main :" "This is left, to remove by hand:" >&2
    printf '  %s\n' "${left[@]}" >&2
  fi
}

undo_one() {
  case "$1" in
    file) act rm -f "$2" ;;
    content) act cp --preserve=timestamps "$3" "$2" ;;
    folder) [ ! -d "$2" ] || act rmdir --ignore-fail-on-non-empty "$2" ;;
    key) forget_key "$2" ;;
    downloads) forget_downloads "$3" ;;
  esac
}

find_root() {
  local tool
  [ "$(id -u)" -ne 0 ] || return 0
  for tool in doas sudo; do
    ! command -v "$tool" >/dev/null 2>&1 || ROOT=("$tool")
  done
}

become_root() {
  [ "$(id -u)" -eq 0 ] || [ "${#ROOT[@]}" -gt 0 ] \
    || die "Il faut les droits d'administrateur, et ni sudo ni doas n'est installé. Rien n'a été changé. Ouvrez une session root (su -), puis relancez la même commande." \
      "This needs administrator rights, and neither sudo nor doas is installed. Nothing was changed. Open a root shell (su -), then run the same command again."
  as_root true \
    || die "Sans les droits d'administrateur, rien n'a été changé. L'AppImage n'en demande pas, et va dans votre dossier personnel :
  $COMMAND -s -- --appimage" \
      "Without administrator rights, nothing was changed. The AppImage needs none, and goes into your home folder:
  $COMMAND -s -- --appimage"
  as_root test -w "$SYSTEM_FILES" || refuse_locked_system
}

as_root() {
  "${ROOT[@]}" "$@"
}

act() {
  if [ "$FORM" = appimage ]; then "$@"; else as_root "$@"; fi
}

same() {
  [ -f "$1" ] && [ -f "$2" ] && [ "$(sha256sum <"$1")" = "$(sha256sum <"$2")" ]
}

grouped() {
  sed -e 's/..../& /g' -e 's/ $//' <<<"$1"
}

not_older() {
  [ "$(printf '%s\n' "$1" "$2" | sort -V | sed -n '$p')" = "$1" ]
}

make_folder() {
  [ ! -d "$1" ] || return 0
  make_folder "$(dirname "$1")"
  UNDO+=(folder "$1" "")
  act mkdir "$1"
}

keep_for_undo() {
  local was="$WORK/was-${#UNDO[@]}"
  if [ -e "$1" ]; then
    act cp --preserve=timestamps "$1" "$was" || die "Impossible de garder une copie de $1." "Could not keep a copy of $1."
    UNDO+=(content "$1" "$was")
  else
    UNDO+=(file "$1" "")
  fi
}

put() {
  ! same "$1" "$2" || return 0
  make_folder "$(dirname "$2")"
  keep_for_undo "$2"
  act install -m "${3:-644}" "$1" "$2"
}

fetch() {
  local address="$1" target="$2" limit="$3" show=(--silent)
  if [ "$limit" -gt 1048576 ] && [ -t 2 ]; then
    show=(--progress-bar)
  fi
  curl -q --fail "${show[@]}" --show-error --location --proto '=https' --proto-redir '=https' --tlsv1.2 \
    --retry 3 --connect-timeout 30 --speed-limit 1000 --speed-time 60 --max-filesize "$limit" \
    --output "$target" "$address" \
    || die "Impossible de télécharger $address
Vérifiez votre connexion, puis relancez la commande." \
      "Could not download $address
Check your connection, then run the command again."
}

ask() {
  local answer="" question
  [ "$YES" = no ] || return 0
  (: </dev/tty) 2>/dev/null \
    || die "Il n'y a pas de terminal où poser la question. Rien n'a été changé. Pour accepter d'avance, ajoutez --yes :
  $COMMAND -s --${GIVEN:+ $GIVEN} --yes" \
      "There is no terminal to ask the question in. Nothing was changed. To accept in advance, add --yes:
  $COMMAND -s --${GIVEN:+ $GIVEN} --yes"
  question="$(say "$1" "$2")"
  printf '\n%s ' "$question" >/dev/tty
  IFS= read -r answer </dev/tty || answer=no
  case "${answer:-$3}" in
    [oOyY]*) return 0 ;;
  esac
  return 1
}

os_value() {
  { sed -n "s/^$1=//p" "$OS_RELEASE" 2>/dev/null || true; } | sed -n '$p' | tr -d "\"'"
}

look_at_system() {
  local glibc id word words
  [ "$(uname -s)" = Linux ] \
    || die "Ce script est pour Linux. Pour Windows et macOS : $RELEASES/latest" \
      "This script is for Linux. For Windows and macOS: $RELEASES/latest"
  if [ "$(uname -m)" != x86_64 ] || [ "$(getconf LONG_BIT 2>/dev/null || echo 64)" != 64 ]; then
    die "Sous Linux, Amon Messenger existe seulement pour les processeurs x86_64 (Intel et AMD, 64 bits). Ici : $(uname -m)." \
      "On Linux, Amon Messenger exists for x86_64 processors only (Intel and AMD, 64 bits). Here: $(uname -m)."
  fi
  SYSTEM="$(os_value PRETTY_NAME)"
  SYSTEM="${SYSTEM:-Linux}"
  id="$(os_value ID)"
  case "$id" in
    nixos | guix)
      die "$SYSTEM ne lance pas les programmes faits pour les autres distributions : ce script ne peut pas y installer Amon Messenger." \
        "$SYSTEM does not run programs made for other distributions: this script cannot install Amon Messenger there."
      ;;
  esac
  glibc="$(getconf GNU_LIBC_VERSION 2>/dev/null || true)"
  [[ "$glibc" =~ ^glibc\ ([0-9]+\.[0-9]+) ]] \
    || die "$SYSTEM n'utilise pas la bibliothèque glibc (mais sans doute musl) : Amon Messenger ne peut pas y fonctionner." \
      "$SYSTEM does not use the glibc library (but probably musl): Amon Messenger cannot run there."
  glibc="${BASH_REMATCH[1]}"
  not_older "$glibc" "$NEEDED_GLIBC" \
    || die "Amon Messenger demande glibc $NEEDED_GLIBC ou plus récente, donc un système de 2022 ou après. $SYSTEM a glibc $glibc." \
      "Amon Messenger needs glibc $NEEDED_GLIBC or later, so a system from 2022 or after. $SYSTEM has glibc $glibc."
  read -r -a words <<<"$id $(os_value ID_LIKE)"
  FAMILY=""
  for word in "${words[@]}"; do
    case "$word" in
      debian | ubuntu) FAMILY=apt ;;
      fedora | rhel) FAMILY=dnf ;;
      suse | opensuse | opensuse-*) FAMILY=zypper ;;
      arch) FAMILY=pacman ;;
    esac
    [ -z "$FAMILY" ] || break
  done
  words=()
  case "$FAMILY" in
    apt) words=(apt-get dpkg-query find) ;;
    dnf | zypper) words=("$FAMILY" rpm rpmkeys) ;;
    pacman) words=(pacman pacman-key pacman-conf gpg) ;;
  esac
  for word in "${words[@]}"; do
    command -v "$word" >/dev/null 2>&1 || FAMILY=""
  done
}

is_locked() {
  local point options root="" usr=""
  [ ! -e "$OSTREE" ] || return 0
  [ "$(os_value ID)" != steamos ] || return 0
  while read -r _ point _ options _; do
    case "$point" in
      /) root="$options" ;;
      /usr) usr="$options" ;;
    esac
  done <"$MOUNTS"
  [[ ",${usr:-$root}," == *,ro,* ]]
}

refuse_locked_system() {
  [ -z "$INSTALLED" ] \
    || die "Les fichiers système de $SYSTEM sont en lecture seule, et Amon Messenger $INSTALLED en fait partie. Rien n'a été changé. Utilisez pour lui les outils de ce système." \
      "The system files of $SYSTEM are read-only, and Amon Messenger $INSTALLED is one of them. Nothing was changed. Use the tools of that system for it."
  die "Les fichiers système de $SYSTEM sont en lecture seule : un paquet ne s'y installe pas ainsi. Rien n'a été changé. L'AppImage, elle, va dans votre dossier personnel :
  $COMMAND -s -- --appimage" \
    "The system files of $SYSTEM are read-only: a package is not installed there this way. Nothing was changed. The AppImage goes into your home folder instead:
  $COMMAND -s -- --appimage"
}

installed_package() {
  local found=""
  case "$FAMILY" in
    apt)
      found="$(dpkg-query -W -f='${db:Status-Status} ${Version}' "$1" 2>/dev/null)" || found=""
      [[ "$found" == "installed "* ]] || found=""
      found="${found#installed }"
      ;;
    dnf | zypper) found="$(rpm -q --qf '%{VERSION}' "$1" 2>/dev/null)" || found="" ;;
    pacman)
      found="$(pacman -Q "$1" 2>/dev/null)" || found=""
      found="${found#* }"
      found="${found%-*}"
      ;;
  esac
  printf '%s' "$found"
}

has_image() {
  [ -f "$APP" ] && [ ! -L "$APP" ] \
    && [ "$(dd if="$APP" bs=1 skip=8 count=3 status=none | od -An -tx1 | tr -d ' \n')" = 414902 ]
}

choose_form() {
  INSTALLED=""
  BIN="${HOME:-}/.local/bin"
  DATA="${HOME:-}/.local/share"
  [[ "${XDG_DATA_HOME:-}" != /* ]] || DATA="${XDG_DATA_HOME%/}"
  APP="$BIN/amon-messenger"
  UPDATE="$BIN/amon-messenger-update"
  ENTRY="$DATA/applications/amon-messenger.desktop"
  ICON="$DATA/icons/hicolor/512x512/apps/amon-messenger.png"
  [ -z "$FAMILY" ] || INSTALLED="$(installed_package "$PACKAGE")"
  [ "$ACTION" = install ] || return 0
  if [ "$FORM" = appimage ]; then
    [ -z "$INSTALLED" ] \
      || die "Amon Messenger est déjà installé comme paquet de votre système. Pour passer à l'AppImage, enlevez d'abord ce paquet ; vos messages restent :
  $COMMAND -s -- --uninstall" \
        "Amon Messenger is already installed as a package of your system. To move to the AppImage, first remove that package; your messages stay:
  $COMMAND -s -- --uninstall"
  elif [ -z "$INSTALLED" ] && { [ -z "$FAMILY" ] || has_image; }; then
    FORM=appimage
  else
    FORM=package
    ! is_locked || refuse_locked_system
  fi
}

fingerprints_of() {
  local file="$1" at=0 total first second tag head length byte=()
  mapfile -t byte <<<"$(od -An -v -w1 -tu1 "$file" | tr -d ' ')"
  total="${#byte[@]}"
  byte+=(0 0 0 0 0 0)
  while [ "$at" -lt "$total" ]; do
    first="${byte[at]:-0}"
    second="${byte[at + 1]}"
    if [ "$first" -ge 192 ]; then
      tag=$((first & 63))
      if [ "$second" -lt 192 ]; then
        head=2 length="$second"
      elif [ "$second" -lt 224 ]; then
        head=3 length=$(((second - 192) * 256 + byte[at + 2] + 192))
      elif [ "$second" -eq 255 ]; then
        head=6 length=$((byte[at + 2] << 24 | byte[at + 3] << 16 | byte[at + 4] << 8 | byte[at + 5]))
      else
        return 1
      fi
    elif [ "$first" -ge 128 ]; then
      tag=$((first >> 2 & 15))
      case $((first & 3)) in
        0) head=2 length="$second" ;;
        1) head=3 length=$((second << 8 | byte[at + 2])) ;;
        2) head=5 length=$((second << 24 | byte[at + 2] << 16 | byte[at + 3] << 8 | byte[at + 4])) ;;
        *) return 1 ;;
      esac
    else
      return 1
    fi
    case "$tag" in
      6)
        [ "$length" -lt 65536 ] || return 1
        {
          printf '%b' "$(printf '\\x99\\x%02x\\x%02x' $((length >> 8)) $((length & 255)))"
          dd if="$file" bs=1 skip=$((at + head)) count="$length" status=none
        } | sha1sum | cut -c 1-40 | tr a-f A-F
        ;;
      2 | 13) [ "$at" -gt 0 ] || return 1 ;;
      *) return 1 ;;
    esac
    at=$((at + head + length))
  done
  [ "$at" -eq "$total" ]
}

dearmor() {
  local line at=start body=""
  [ "$(tr -d '[:print:]\n' <"$1" | wc -c)" -eq 0 ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    case "$at:$line" in
      "start:-----BEGIN PGP PUBLIC KEY BLOCK-----") at=blank ;;
      "blank:") at=body ;;
      "body:="????) at=sum ;;
      "body:-----END PGP PUBLIC KEY BLOCK-----" | "sum:-----END PGP PUBLIC KEY BLOCK-----") at=end ;;
      body:*)
        [[ "$line" =~ ^[A-Za-z0-9+/]+=?=?$ ]] || return 1
        body+="$line"
        ;;
      *) return 1 ;;
    esac
  done <"$1"
  [ "$at" = end ] && base64 -d <<<"$body" >"$2" 2>/dev/null
}

is_the_key() {
  local file="$1" found wanted
  if [ "$FAMILY" = dnf ] || [ "$FAMILY" = zypper ]; then
    file="$WORK/dearmored"
    dearmor "$1" "$file" || return 1
  fi
  found="$(fingerprints_of "$file" | sort)" || return 1
  wanted="$(printf '%s\n' "$FINGERPRINT" "${NEXT_FINGERPRINTS[@]}" | sort)"
  [ "$found" = "$wanted" ]
}

rpm_key_names() {
  local key="${1,,}"
  printf '%s\n' "gpg-pubkey-$key" "gpg-pubkey-${key: -8}"
}

key_state() {
  local name listed validity usage
  case "$FAMILY" in
    dnf | zypper)
      for name in $(rpm_key_names "$1"); do
        if rpm -q "$name" >/dev/null 2>&1; then
          echo trusted
          return 0
        fi
      done
      ;;
    pacman)
      listed="$(gpg --homedir "$(pacman-conf GPGDir)" --no-permission-warning --batch --with-colons --list-keys "$1" 2>/dev/null)" \
        || return 0
      IFS=: read -r _ validity _ _ _ _ _ _ _ _ _ usage _ <<<"$(grep '^pub:' <<<"$listed")"
      case "$validity:$usage" in
        *:*D*) echo disabled ;;
        f:* | u:*) echo trusted ;;
        *) echo present ;;
      esac
      ;;
  esac
}

forget_key() {
  [ -n "$(key_state "$1")" ] || return 0
  if [ "$FAMILY" = pacman ]; then
    as_root pacman-key --delete "$1" >/dev/null 2>&1 || return 1
  else
    as_root rpmkeys --delete "$1" >/dev/null 2>&1 \
      || as_root rpm -e --allmatches "$(rpm_key_names "$1" | sed -n '$p')" >/dev/null 2>&1 || return 1
  fi
  [ -z "$(key_state "$1")" ]
}

forget_downloads() {
  local database archives paths=()
  case "$FAMILY:$1" in
    apt:all) paths=("$APT_LISTS" "$APT_ARCHIVES") ;;
    apt:partial) paths=("$APT_LISTS/partial" "$APT_ARCHIVES/partial") ;;
    dnf:all) paths=("$DNF4_CACHE/$PACKAGE"* "$DNF5_CACHE/$PACKAGE"*) ;;
    zypper:all) paths=("$ZYPPER_CACHE"/{raw,solv,packages}/"$PACKAGE") ;;
    zypper:partial) paths=("$ZYPPER_CACHE/packages/$PACKAGE/.preload") ;;
    pacman:all)
      database="$(pacman-conf DBPath)"
      archives="$(pacman-conf CacheDir | sed -n 1p)"
      paths=("${database%/}"/sync/amon.{db,files}{,.sig} "${archives%/}/$PACKAGE-"*)
      ;;
    *) return 0 ;;
  esac
  if [ "$FAMILY" = apt ]; then
    as_root find "${paths[@]}" '(' -name 'paquets.amon.network_*' -o -name "${PACKAGE}_*" ')' -delete
  else
    as_root rm -rf "${paths[@]}"
  fi
}

repository_state() {
  local server level
  if [ "$FAMILY" != pacman ]; then
    if [ ! -e "$REPOSITORY_FILE" ]; then
      echo missing
    elif same "$WORK/repository" "$REPOSITORY_FILE"; then
      echo right
    else
      echo changed
    fi
    return 0
  fi
  if ! grep -qx amon <<<"$(pacman-conf --repo-list 2>/dev/null)"; then
    echo missing
    return 0
  fi
  server="$(pacman-conf --repo=amon Server 2>/dev/null)"
  level="$(pacman-conf --repo=amon SigLevel 2>/dev/null | sort | tr '\n' ' ')"
  if [[ "$server" != "$SITE/arch/"* || "$server" == *$'\n'* ]]; then
    echo foreign
  elif [ "$level" = "DatabaseRequired DatabaseTrustedOnly PackageRequired PackageTrustedOnly " ]; then
    echo right
  else
    echo changed
  fi
}

without_pacman_section() {
  local line inside=no blank=""
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" =~ ^[[:space:]]*\[(.*)\][[:space:]]*$ ]]; then
      if [ "${BASH_REMATCH[1]}" = amon ]; then
        inside=yes
        blank="${blank%$'\n'}"
        continue
      fi
      inside=no
    fi
    if [ -z "$line" ]; then
      blank+=$'\n'
    elif [ "$inside" = no ] || [[ "$line" =~ ^[[:space:]]*# ]]; then
      printf '%s%s\n' "$blank" "$line" || return 1
      blank=""
    fi
  done <"$1"
  printf '%s' "$blank"
}

write_pacman_conf() {
  local others wanted
  others="$(pacman-conf --repo-list | sed '/^amon$/d')"
  wanted="$others"
  without_pacman_section "$PACMAN_CONF" >"$WORK/pacman.conf" || return 1
  if [ "$1" = with ]; then
    {
      echo
      cat "$WORK/repository"
    } >>"$WORK/pacman.conf" || return 1
    wanted="$(printf '%s\n' "$others" amon | sed '/^$/d')"
  fi
  [ "$(pacman-conf --config "$WORK/pacman.conf" --repo-list)" = "$wanted" ] || return 1
  keep_for_undo "$PACMAN_CONF"
  as_root cp "$WORK/pacman.conf" "$PACMAN_CONF"
}

describe_family() {
  HINT=("" "")
  case "$FAMILY" in
    apt)
      KEY_FILE="$APT_KEY"
      REPOSITORY_FILE="$APT_SOURCE"
      ADDRESS="$SITE/apt"
      UPDATES="sudo apt update && sudo apt upgrade"
      apt_source >"$WORK/repository"
      ;;
    dnf | zypper)
      KEY_FILE="$RPM_KEY"
      REPOSITORY_FILE="$DNF_REPOSITORY"
      ADDRESS="$SITE/rpm"
      UPDATES="sudo dnf upgrade"
      if [ "$FAMILY" = zypper ]; then
        REPOSITORY_FILE="$ZYPPER_REPOSITORY"
        UPDATES="sudo zypper update"
        [[ "$(os_value ID)" != *tumbleweed* ]] || UPDATES="sudo zypper dup"
      elif [[ " $(os_value ID) $(os_value ID_LIKE) " == *" rhel "* ]]; then
        HINT=("S'il manque libwebkit2gtk-4.1 : sur RHEL 10, AlmaLinux 10 et Rocky Linux 10, elle vient du dépôt EPEL. Installez le paquet epel-release, puis relancez la commande."
          "If libwebkit2gtk-4.1 is missing: on RHEL 10, AlmaLinux 10 and Rocky Linux 10, it comes from the EPEL repository. Install the epel-release package, then run the command again.")
      fi
      rpm_repository >"$WORK/repository"
      ;;
    pacman)
      KEY_FILE=""
      REPOSITORY_FILE="$PACMAN_CONF"
      ADDRESS="$SITE/arch"
      UPDATES="sudo pacman -Syu"
      HINT=("Si pacman n'a pas trouvé une bibliothèque, mettez d'abord votre système à jour avec sudo pacman -Syu, puis relancez la commande."
        "If pacman did not find a library, first update your system with sudo pacman -Syu, then run the command again.")
      pacman_section >"$WORK/repository"
      ;;
  esac
}

prepare_package() {
  local key ending=gpg
  describe_family
  FORMER=""
  [ "$FAMILY" = pacman ] || FORMER="$(installed_package crypto)"
  REPOSITORY="$(repository_state)"
  [ "$REPOSITORY" != foreign ] \
    || die "Dans la configuration de pacman, un autre dépôt s'appelle déjà amon : $(pacman-conf --repo=amon Server)
Rien n'a été changé. Renommez-le ou enlevez-le, puis relancez la commande." \
      "In the configuration of pacman, another repository is already called amon: $(pacman-conf --repo=amon Server)
Nothing was changed. Rename it or remove it, then run the command again."
  [ "$FAMILY" != dnf ] && [ "$FAMILY" != zypper ] || ending=asc
  fetch "$SITE/amon-archive-keyring.$ending" "$WORK/key" 65536
  is_the_key "$WORK/key" \
    || die "La clé que donne $SITE n'est pas celle que ce script attend :
  $FINGERPRINT_SHOWN
Rien n'a été changé. Si une nouvelle version vient de sortir, réessayez dans dix minutes. Sinon, quelqu'un a peut-être changé le site : n'installez rien, et prévenez $CONTACT." \
      "The key that $SITE gives is not the one this script expects:
  $FINGERPRINT_SHOWN
Nothing was changed. If a new version has just come out, try again in ten minutes. If not, someone may have changed the site: install nothing, and tell $CONTACT."
  NEED_KEY=no
  OLD_KEYS=()
  [ -z "$KEY_FILE" ] || same "$WORK/key" "$KEY_FILE" || NEED_KEY=yes
  if [ "$FAMILY" != apt ]; then
    for key in "$FINGERPRINT" "${NEXT_FINGERPRINTS[@]}"; do
      [ "$(key_state "$key")" = trusted ] || NEED_KEY=yes
    done
    for key in "${RETIRED_FINGERPRINTS[@]}"; do
      case "$(key_state "$key")" in
        trusted | present) OLD_KEYS+=("$key") ;;
      esac
    done
  fi
  NEEDED=yes
  if [ "$NEED_KEY" = no ] && [ "${#OLD_KEYS[@]}" -eq 0 ] && [ "$REPOSITORY" = right ] \
    && [ -n "$INSTALLED" ] && not_older "$INSTALLED" "$VERSION"; then
    NEEDED=no
  fi
}

plan_package() {
  local key
  if [ "$NEED_KEY" = yes ]; then
    say "  - ajouter la clé qui signe les paquets d'Amon Messenger. Son empreinte :" \
      "  - add the key that signs the Amon Messenger packages. Its fingerprint:"
    echo "      $FINGERPRINT_SHOWN"
  fi
  for key in "${OLD_KEYS[@]}"; do
    say "  - retirer l'ancienne clé, qui ne signe plus ces paquets :" "  - remove the old key, which no longer signs these packages:"
    echo "      $(grouped "$key")"
  done
  if [ "$REPOSITORY" = missing ]; then
    say "  - ajouter le dépôt d'Amon Messenger, $ADDRESS, dans" "  - add the Amon Messenger repository, $ADDRESS, in"
    echo "      $REPOSITORY_FILE"
  elif [ "$REPOSITORY" = changed ]; then
    say "  - remettre le dépôt d'Amon Messenger, $ADDRESS, comme il doit être dans" \
      "  - put the Amon Messenger repository, $ADDRESS, back as it should be in"
    echo "      $REPOSITORY_FILE"
  fi
  if [ -n "$FORMER" ]; then
    say "  - remplacer le paquet crypto $FORMER, l'ancien nom de l'application" \
      "  - replace the package crypto $FORMER, the former name of the app"
  fi
  if [ -z "$INSTALLED" ]; then
    say "  - installer Amon Messenger $VERSION avec $FAMILY, et les bibliothèques dont il a besoin" \
      "  - install Amon Messenger $VERSION with $FAMILY, and the libraries it needs"
  elif ! not_older "$INSTALLED" "$VERSION"; then
    say "  - mettre Amon Messenger à jour avec $FAMILY, de la version $INSTALLED à la version $VERSION" \
      "  - update Amon Messenger with $FAMILY, from version $INSTALLED to version $VERSION"
  else
    say "  - demander à $FAMILY s'il y a une version plus récente d'Amon Messenger" \
      "  - ask $FAMILY whether there is a later version of Amon Messenger"
  fi
  say "Ensuite, la mise à jour habituelle du système mettra aussi Amon Messenger à jour :" \
    "From then on, the usual update of the system updates Amon Messenger too:"
  echo "      $UPDATES"
  say "Rien d'autre ne change : ni vos autres dépôts, ni vos messages." \
    "Nothing else changes: neither your other repositories, nor your messages."
  say_password
}

say_password() {
  [ "${#ROOT[@]}" -eq 0 ] || say "${ROOT[0]} peut demander votre mot de passe." "${ROOT[0]} may ask for your password."
}

trust_key() {
  local key import=(rpm --import "$KEY_FILE")
  if [ "${#OLD_KEYS[@]}" -gt 0 ] || { [ "$NEED_KEY" = yes ] && [ -n "$KEY_FILE" ] && [ -e "$KEY_FILE" ]; }; then
    KEY_STAYS=yes
  fi
  if [ -n "$KEY_FILE" ]; then
    put "$WORK/key" "$KEY_FILE"
    is_the_key "$KEY_FILE" || die "$KEY_FILE n'a pas été écrit correctement." "$KEY_FILE was not written correctly."
  fi
  [ "$KEY_STAYS" = no ] || UNDO=()
  if [ "$FAMILY" = apt ] || { [ "$NEED_KEY" = no ] && [ "${#OLD_KEYS[@]}" -eq 0 ]; }; then
    return 0
  fi
  for key in "$FINGERPRINT" "${NEXT_FINGERPRINTS[@]}"; do
    [ "$KEY_STAYS" = yes ] || [ -n "$(key_state "$key")" ] || UNDO+=(key "$key" "")
  done
  if [ "$FAMILY" = pacman ]; then
    mkdir "$WORK/keyring"
    cp "$WORK/key" "$WORK/keyring/amon.gpg"
    printf '%s:4:\n' "$FINGERPRINT" "${NEXT_FINGERPRINTS[@]}" >"$WORK/keyring/amon-trusted"
    [ "${#OLD_KEYS[@]}" -eq 0 ] || printf '%s\n' "${OLD_KEYS[@]}" >"$WORK/keyring/amon-revoked"
    import=(pacman-key --populate-from "$WORK/keyring" --populate amon)
  fi
  if ! "${ROOT[@]}" "${import[@]}" >"$WORK/log" 2>&1; then
    cat "$WORK/log" >&2
    die "La clé n'a pas pu être ajoutée, pour la raison ci-dessus." "The key could not be added, for the reason above."
  fi
  if [ "$FAMILY" != pacman ] && [ "${#OLD_KEYS[@]}" -gt 0 ]; then
    for key in "${OLD_KEYS[@]}"; do
      forget_key "$key" || die "L'ancienne clé $key n'a pas pu être retirée." "The old key $key could not be removed."
    done
    forget_downloads all
  fi
}

add_repository() {
  if [ "$REPOSITORY" = missing ]; then
    UNDO+=(downloads "$ADDRESS" all)
  else
    UNDO+=(downloads "$ADDRESS" partial)
  fi
  [ "$REPOSITORY" != right ] || return 0
  if [ "$FAMILY" = pacman ]; then
    write_pacman_conf with || true
  else
    put "$WORK/repository" "$REPOSITORY_FILE"
  fi
  [ "$(repository_state)" = right ] \
    || die "Le dépôt n'a pas pu être ajouté dans $REPOSITORY_FILE." "The repository could not be added in $REPOSITORY_FILE."
}

read_with_apt() {
  local waits=0 status
  while :; do
    status=0
    "${ROOT[@]}" apt-get "$@" update >"$WORK/log" 2>&1 || status=$?
    if [ "$status" -eq 0 ] || [ "$waits" -eq 60 ] || ! grep -qF "$APT_LISTS/lock" "$WORK/log"; then
      cat "$WORK/log"
      return "$status"
    fi
    [ "$waits" -gt 0 ] \
      || say "Un autre programme se sert d'apt. J'attends qu'il finisse, cinq minutes au plus." \
        "Another program is using apt. Waiting for it to finish, five minutes at most."
    waits=$((waits + 1))
    sleep 5
  done
}

read_repository() {
  local database end
  case "$FAMILY" in
    apt)
      read_with_apt -o Dir::Etc::SourceList="$APT_SOURCE" -o Dir::Etc::SourceParts=- \
        -o APT::Get::List-Cleanup=0 -o APT::Update::Error-Mode=any
      ;;
    dnf) as_root dnf -y --repo="$PACKAGE" --setopt="$PACKAGE.skip_if_unavailable=False" --refresh makecache ;;
    zypper) as_root env ZYPP_LOCK_TIMEOUT=300 zypper --non-interactive refresh "$PACKAGE" ;;
    pacman)
      database="$(pacman-conf DBPath)"
      for end in db db.sig; do
        keep_for_undo "${database%/}/sync/amon.$end"
      done
      {
        pacman-conf | sed -e '/^\[options\]$/!{/^\[/,$d' -e '}'
        cat "$WORK/repository"
      } >"$WORK/amon.conf"
      as_root pacman --config "$WORK/amon.conf" --noconfirm -Sy
      ;;
  esac || die "$FAMILY a refusé le dépôt d'Amon Messenger, pour la raison ci-dessus. Si une nouvelle version vient de sortir, réessayez dans dix minutes." \
    "$FAMILY refused the Amon Messenger repository, for the reason above. If a new version has just come out, try again in ten minutes."
}

install_package() {
  local status=0 more=()
  case "$FAMILY" in
    apt)
      read_with_apt || warn "apt n'a pas pu lire tous vos dépôts. Je continue." "apt could not read all of your repositories. Going on."
      [ -n "$FORMER" ] || more=(--no-remove)
      as_root env DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=300 -y "${more[@]}" install "$PACKAGE" || status=$?
      ;;
    dnf)
      if [ -n "$INSTALLED" ]; then more=(upgrade); else more=(install); fi
      as_root dnf -y "${more[@]}" "$PACKAGE" || status=$?
      ;;
    zypper)
      as_root env ZYPP_LOCK_TIMEOUT=300 zypper --non-interactive install "$PACKAGE" || status=$?
      case "$status" in
        102 | 103 | 106 | 107) status=0 ;;
      esac
      ;;
    pacman) as_root pacman --noconfirm --needed -S "$PACKAGE" || status=$? ;;
  esac
  NOW="$(installed_package "$PACKAGE")"
  if [ -n "$NOW" ] && { [ "$status" -eq 0 ] || [ "$NOW" != "$INSTALLED" ] || not_older "$NOW" "$VERSION"; }; then
    [ "$status" -eq 0 ] \
      || warn "$FAMILY a signalé une erreur, ci-dessus, mais pas pour Amon Messenger : la version $NOW est bien installée." \
        "$FAMILY reported an error, above, but not about Amon Messenger: version $NOW is installed."
    return 0
  fi
  [ -z "${HINT[0]}" ] || say "${HINT[@]}" >&2
  [ -z "$INSTALLED" ] \
    || die "$FAMILY n'a pas pu mettre Amon Messenger à jour, pour la raison ci-dessus." \
      "$FAMILY could not update Amon Messenger, for the reason above."
  die "$FAMILY n'a pas pu installer Amon Messenger, pour la raison ci-dessus. Vous pouvez aussi essayer l'AppImage :
  $COMMAND -s -- --appimage" \
    "$FAMILY could not install Amon Messenger, for the reason above. You can also try the AppImage:
  $COMMAND -s -- --appimage"
}

apply_package() {
  become_root
  trust_key
  add_repository
  read_repository
  install_package
  echo
  if [ -z "$INSTALLED" ]; then
    say "Amon Messenger $NOW est installé. Il est dans le menu de votre bureau." \
      "Amon Messenger $NOW is installed. It is in the menu of your desktop."
  elif [ "$NOW" != "$INSTALLED" ]; then
    say "Amon Messenger est passé de la version $INSTALLED à la version $NOW. S'il est ouvert, fermez-le puis rouvrez-le." \
      "Amon Messenger went from version $INSTALLED to version $NOW. If it is open, close it and open it again."
  else
    say "Amon Messenger $NOW est à jour." "Amon Messenger $NOW is up to date."
  fi
  not_older "$NOW" "$VERSION" \
    || warn "la version $VERSION n'est pas encore arrivée. Réessayez dans dix minutes, ou attendez la prochaine mise à jour du système." \
      "version $VERSION has not arrived yet. Try again in ten minutes, or wait for the next update of the system."
  say "Pour le mettre à jour plus tard : $UPDATES" "To update it later: $UPDATES"
}

is_signed() {
  local list="$1" lines=()
  mapfile -t lines <"$list.minisig"
  [ "${#lines[@]}" -eq 4 ] && [[ "${lines[2]}" == "trusted comment: "* ]] || return 1
  COMMENT="${lines[2]#trusted comment: }"
  if command -v minisign >/dev/null 2>&1; then
    minisign -V -P "$INSTALLER_KEY" -x "$list.minisig" -m "$list" >/dev/null 2>&1
    return
  fi
  if [[ "$(openssl pkeyutl -help 2>&1 || true)" != *-rawin* ]]; then
    die "Pour vérifier la signature de l'AppImage, il faut minisign, ou openssl 3. Installez l'un des deux avec les outils de votre système, puis relancez la commande." \
      "Checking the signature of the AppImage takes minisign, or openssl 3. Install one of them with the tools of your system, then run the command again."
  fi
  base64 -d <<<"$INSTALLER_KEY" >"$WORK/key" 2>/dev/null \
    && base64 -d <<<"${lines[1]}" >"$WORK/signature" 2>/dev/null \
    && base64 -d <<<"${lines[3]}" >"$WORK/comment.signature" 2>/dev/null \
    && [ "$(wc -c <"$WORK/signature")" -eq 74 ] && [ "$(wc -c <"$WORK/comment.signature")" -eq 64 ] \
    && [ "$(head -c 2 "$WORK/signature")" = ED ] \
    && [ "$(head -c 10 "$WORK/key" | tail -c 8 | base64)" = "$(head -c 10 "$WORK/signature" | tail -c 8 | base64)" ] \
    || return 1
  printf '%s\n' "-----BEGIN PUBLIC KEY-----" "MCowBQYDK2VwAyEA$(tail -c 32 "$WORK/key" | base64)" \
    "-----END PUBLIC KEY-----" >"$WORK/key.pem"
  tail -c 64 "$WORK/signature" >"$WORK/list.signature"
  {
    cat "$WORK/list.signature"
    printf '%s' "$COMMENT"
  } >"$WORK/comment"
  openssl dgst -blake2b512 -binary -out "$WORK/list" "$list" 2>/dev/null \
    && openssl pkeyutl -verify -pubin -inkey "$WORK/key.pem" -rawin \
      -in "$WORK/list" -sigfile "$WORK/list.signature" >/dev/null 2>&1 \
    && openssl pkeyutl -verify -pubin -inkey "$WORK/key.pem" -rawin \
      -in "$WORK/comment" -sigfile "$WORK/comment.signature" >/dev/null 2>&1
}

find_release() {
  local list="$WORK/SHA256SUMS" pattern
  fetch "$RELEASES/latest/download/SHA256SUMS" "$list" 1048576
  fetch "$RELEASES/latest/download/SHA256SUMS.minisig" "$list.minisig" 65536
  is_signed "$list" \
    || die "La liste des fichiers de la dernière version n'est pas signée par la clé d'Amon Messenger :
  $INSTALLER_KEY
Rien n'a été changé. Réessayez dans quelques minutes. Si cela continue, n'installez rien, et prévenez $CONTACT." \
      "The list of files of the latest version is not signed with the key of Amon Messenger:
  $INSTALLER_KEY
Nothing was changed. Try again in a few minutes. If it goes on, install nothing, and tell $CONTACT."
  pattern=$'^timestamp:[0-9]+\tfile:SHA256SUMS\tversion:([0-9]+[.][0-9]+[.][0-9]+)\ttag:(v[0-9]+[.][0-9]+[.][0-9]+)$'
  [[ "$COMMENT" =~ $pattern ]] \
    || die "La signature de la dernière version ne dit pas de quelle version elle est. Rien n'a été changé." \
      "The signature of the latest version does not say which version it is for. Nothing was changed."
  NEW="${BASH_REMATCH[1]}"
  TAG="${BASH_REMATCH[2]}"
  IMAGE="Amon-Messenger_${NEW}_amd64.AppImage"
  DIGEST="$(sed -n "s/^\([0-9a-f]\{64\}\)  ${IMAGE//./\\.}\$/\1/p" "$list")"
  [[ "$DIGEST" =~ ^[0-9a-f]{64}$ ]] \
    || die "La liste des fichiers de la version $NEW ne contient pas l'AppImage. Rien n'a été changé." \
      "The list of files of version $NEW does not hold the AppImage. Nothing was changed."
}

prepare_appimage() {
  local folder floor="$VERSION"
  for folder in "${HOME:-}" "$DATA"; do
    [[ "$folder" == /* && "$folder" != *[\"\`\$\\%]* && "$folder" != *$'\n'* ]] \
      || die "L'AppImage va dans votre dossier personnel, mais son nom ne convient pas : ${folder:-HOME}" \
        "The AppImage goes into your home folder, but its name does not suit: ${folder:-HOME}"
  done
  if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}${DOAS_USER:-}" ]; then
    die "L'AppImage va dans le dossier personnel de la personne qui lance la commande : relancez-la sans sudo." \
      "The AppImage goes into the home folder of whoever runs the command: run it again without sudo."
  fi
  NEED_APP=yes
  if has_image; then
    INSTALLED="$(sed -n 's/^X-AppImage-Version=\([0-9.]*\)$/\1/p' "$ENTRY" 2>/dev/null || true)"
    INSTALLED="${INSTALLED:-AppImage}"
  elif [ -e "$APP" ] || [ -L "$APP" ]; then
    die "$APP existe déjà, et ce n'est pas une AppImage. Rien n'a été changé. Renommez ce fichier, puis relancez la commande." \
      "$APP already exists, and it is not an AppImage. Nothing was changed. Rename that file, then run the command again."
  fi
  find_release
  if [[ "$INSTALLED" == [0-9]* ]] && not_older "$INSTALLED" "$floor"; then
    floor="$INSTALLED"
  fi
  not_older "$NEW" "$floor" \
    || die "La page des versions donne encore la version $NEW, plus ancienne que la $floor. Rien n'a été changé. Réessayez dans quelques minutes." \
      "The releases page still gives version $NEW, which is older than $floor. Nothing was changed. Try again in a few minutes."
  if [ -n "$INSTALLED" ] && [ "$(sha256sum <"$APP" | cut -c 1-64)" = "$DIGEST" ]; then
    NEED_APP=no
  fi
  desktop_entry >"$WORK/entry"
  update_command >"$WORK/update"
  NEEDED=yes
  if [ "$NEED_APP" = no ] && [ -f "$ICON" ] && same "$WORK/entry" "$ENTRY" && same "$WORK/update" "$UPDATE"; then
    NEEDED=no
  fi
}

plan_appimage() {
  if [ "$NEED_APP" = yes ]; then
    say "  - télécharger l'AppImage d'Amon Messenger $NEW, environ 100 Mo, et vérifier sa signature
  - la placer dans $APP" \
      "  - download the AppImage of Amon Messenger $NEW, about 100 MB, and check its signature
  - put it in $APP"
  fi
  say "  - ajouter Amon Messenger au menu de votre bureau
  - ajouter la commande amon-messenger-update, qui le mettra à jour plus tard
Tout reste dans votre dossier personnel. Vos messages ne sont pas touchés." \
    "  - add Amon Messenger to the menu of your desktop
  - add the command amon-messenger-update, which updates it later
Everything stays in your home folder. Your messages are not touched."
}

apply_appimage() {
  local image="$APP" icon best="" size largest=0 update=amon-messenger-update
  make_folder "$BIN"
  if [ "$NEED_APP" = yes ]; then
    STAGED="$(mktemp "$BIN/.amon-messenger.XXXXXXXX")"
    fetch "$RELEASES/download/$TAG/$IMAGE" "$STAGED" 524288000
    [ "$(sha256sum <"$STAGED" | cut -c 1-64)" = "$DIGEST" ] \
      || die "L'AppImage reçue n'est pas celle que la signature désigne : elle est effacée. Réessayez. Si cela continue, prévenez $CONTACT." \
        "The AppImage received is not the one that the signature names: it is deleted. Try again. If it goes on, tell $CONTACT."
    chmod 755 "$STAGED"
    image="$STAGED"
  fi
  (cd "$WORK" && "$image" --appimage-extract 'usr/share/icons/*' >/dev/null 2>&1) \
    || die "L'AppImage ne démarre pas depuis $BIN. Ce dossier interdit peut-être de lancer des programmes (option noexec)." \
      "The AppImage does not start from $BIN. That folder may forbid programs to run (the noexec option)."
  for icon in "$WORK"/squashfs-root/usr/share/icons/hicolor/*/apps/*.png; do
    size="$(wc -c <"$icon" 2>/dev/null || echo 0)"
    if [ "$size" -gt "$largest" ]; then
      largest="$size"
      best="$icon"
    fi
  done
  [ -z "$best" ] || put "$best" "$ICON"
  put "$WORK/entry" "$ENTRY"
  put "$WORK/update" "$UPDATE" 755
  if [ -n "$STAGED" ]; then
    mv -f "$STAGED" "$APP"
    STAGED=""
  fi
  echo
  say "Amon Messenger $NEW est installé. Il est dans le menu de votre bureau." \
    "Amon Messenger $NEW is installed. It is in the menu of your desktop."
  if [ -n "$INSTALLED" ] && [ "$NEED_APP" = yes ]; then
    say "S'il est ouvert, fermez-le puis rouvrez-le." "If it is open, close it and open it again."
  fi
  [[ ":$PATH:" == *":$BIN:"* ]] || update="$UPDATE"
  say "Pour le mettre à jour plus tard : $update" "To update it later: $update"
  if [ ! -c "$FUSE" ] || ! { command -v fusermount3 || command -v fusermount; } >/dev/null 2>&1; then
    warn "une AppImage a besoin de FUSE pour démarrer, et il semble absent. Installez le paquet fuse3 avec les outils de votre système." \
      "an AppImage needs FUSE to start, and it seems to be missing. Install the fuse3 package with the tools of your system."
  fi
}

has_old_copy() {
  [ -f "$OLD_PROGRAM" ] && [ ! -L "$OLD_PROGRAM" ]
}

remove_old_copy() {
  local files=("$OLD_PROGRAM")
  if grep -qxF "Exec=$OLD_PROGRAM" "$OLD_ENTRY" 2>/dev/null; then
    files+=("$OLD_ENTRY")
  fi
  if as_root rm -f "${files[@]}"; then
    say "L'ancienne copie est enlevée." "The old copy is removed."
  else
    warn "l'ancienne copie est toujours dans $OLD_PROGRAM." "the old copy is still in $OLD_PROGRAM."
  fi
}

install_or_update() {
  local remove_old=no
  say "Amon Messenger pour Linux. Votre système : $SYSTEM" "Amon Messenger for Linux. Your system: $SYSTEM"
  if [ "$FORM" = package ]; then prepare_package; else prepare_appimage; fi
  if [ -z "$INSTALLED" ]; then
    say "Amon Messenger n'est pas encore installé." "Amon Messenger is not installed yet."
  elif [ "$NEEDED" = yes ]; then
    say "Amon Messenger $INSTALLED est installé." "Amon Messenger $INSTALLED is installed."
  else
    say "Amon Messenger $INSTALLED est installé et à jour. Il n'y a rien à faire." \
      "Amon Messenger $INSTALLED is installed and up to date. There is nothing to do."
  fi
  if [ "$NEEDED" = yes ]; then
    echo
    say "Cette commande va :" "This command will:"
    if [ "$FORM" = package ]; then plan_package; else plan_appimage; fi
  fi
  if has_old_copy; then
    echo
    say "Une ancienne copie de l'application, compilée depuis le code source, est dans $OLD_PROGRAM.
Elle lit les mêmes messages, et rien ne la met à jour." \
      "An old copy of the app, built from the source code, is in $OLD_PROGRAM.
It reads the same messages, and nothing updates it."
  elif [ "$NEEDED" = no ]; then
    return 0
  fi
  if [ "$DRY_RUN" = yes ]; then
    say_dry_run
    return 0
  fi
  [ "$NEEDED" = no ] || ask "Continuer ? [O/n]" "Continue? [Y/n]" yes || die "Rien n'a été changé." "Nothing was changed."
  if has_old_copy && ask "Enlever aussi l'ancienne copie ? Vos messages restent. [o/N]" "Remove the old copy too? Your messages stay. [y/N]" no; then
    remove_old=yes
  fi
  if [ "$NEEDED" = yes ]; then
    if [ "$FORM" = package ]; then apply_package; else apply_appimage; fi
  fi
  UNDO=()
  [ "$remove_old" = no ] || remove_old_copy
}

say_dry_run() {
  echo
  say "Rien n'a été changé : c'était un essai (--dry-run)." "Nothing was changed: this was a trial run (--dry-run)."
}

uninstall() {
  local key keys=() folder package=no repository=no key_file=no image=no failed=no
  if [ "$FORM" != appimage ] && [ -n "$FAMILY" ]; then
    FORM=package
    describe_family
    if [ -n "$INSTALLED" ]; then
      package=yes
    elif [ "$FAMILY" = apt ] && [ "$(dpkg-query -W -f='${db:Status-Status}' "$PACKAGE" 2>/dev/null)" = config-files ]; then
      package=yes
    fi
    case "$(repository_state)" in
      right | changed) repository=yes ;;
    esac
    [ -z "$KEY_FILE" ] || [ ! -e "$KEY_FILE" ] || key_file=yes
    for key in "$FINGERPRINT" "${NEXT_FINGERPRINTS[@]}" "${RETIRED_FINGERPRINTS[@]}"; do
      [ -z "$(key_state "$key")" ] || keys+=("$key")
    done
  fi
  if has_image || [ -e "$UPDATE" ] || [ -e "$ENTRY" ] || [ -e "$ICON" ]; then
    image=yes
  fi
  if [ "$package$repository$key_file$image${keys[*]}" = nononono ]; then
    say "Ce script n'a rien ajouté ici : il n'y a rien à enlever." "This script added nothing here: there is nothing to remove."
    return 0
  fi
  say "Cette commande va enlever :" "This command will remove:"
  if [ "$package" = yes ]; then
    say "  - le paquet amon-messenger${INSTALLED:+ $INSTALLED}, avec $FAMILY" "  - the package amon-messenger${INSTALLED:+ $INSTALLED}, with $FAMILY"
  fi
  if [ "$repository" = yes ]; then
    say "  - le dépôt d'Amon Messenger, dans $REPOSITORY_FILE" "  - the Amon Messenger repository, in $REPOSITORY_FILE"
  fi
  if [ "$key_file" = yes ] || [ "${#keys[@]}" -gt 0 ]; then
    say "  - la clé qui signe ses paquets" "  - the key that signs its packages"
  fi
  if [ "$image" = yes ]; then
    say "  - l'AppImage et la commande amon-messenger-update, dans $BIN, et l'entrée du menu" \
      "  - the AppImage and the command amon-messenger-update, in $BIN, and the menu entry"
  fi
  say "Vos messages restent dans ~/.crypto. Ce script n'y touche pas." "Your messages stay in ~/.crypto. This script does not touch them."
  [ "$package$repository$key_file${keys[*]}" = nonono ] || say_password
  if [ "$DRY_RUN" = yes ]; then
    say_dry_run
    return 0
  fi
  ask "Continuer ? [O/n]" "Continue? [Y/n]" yes || die "Rien n'a été changé." "Nothing was changed."
  if [ "$package$repository$key_file${keys[*]}" != nonono ]; then
    become_root
    if [ "$repository" = yes ]; then
      remove_repository \
        || die "Le dépôt n'a pas pu être enlevé de $REPOSITORY_FILE." "The repository could not be removed from $REPOSITORY_FILE."
    fi
    [ "$package" = no ] || remove_package
    UNDO=()
    [ "$key_file" = no ] || remove_key_file || failed=yes
    for key in "${keys[@]}"; do
      forget_key "$key" || failed=yes
    done
    forget_downloads all || failed=yes
  fi
  if [ "$image" = yes ]; then
    ! has_image || rm -f "$APP" || failed=yes
    rm -f "$UPDATE" "$ENTRY" "$ICON" || failed=yes
    for folder in "$BIN" "$(dirname "$ENTRY")" "$(dirname "$ICON")"; do
      [ ! -d "$folder" ] || rmdir -p --ignore-fail-on-non-empty "$folder" 2>/dev/null || true
    done
  fi
  echo
  [ "$failed" = no ] \
    || die "Tout n'a pas pu être enlevé, pour la raison ci-dessus." "Not everything could be removed, for the reason above."
  say "Amon Messenger est enlevé. Vos messages restent dans ~/.crypto : pour les effacer aussi, supprimez ce dossier vous-même." \
    "Amon Messenger is removed. Your messages stay in ~/.crypto: to erase them too, delete that folder yourself."
}

remove_package() {
  case "$FAMILY" in
    apt) as_root env DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=300 -y purge "$PACKAGE" ;;
    dnf) as_root dnf -y remove "$PACKAGE" ;;
    zypper) as_root env ZYPP_LOCK_TIMEOUT=300 zypper --non-interactive remove "$PACKAGE" ;;
    pacman) as_root pacman --noconfirm -R "$PACKAGE" ;;
  esac || die "$FAMILY n'a pas pu enlever Amon Messenger, pour la raison ci-dessus." \
    "$FAMILY could not remove Amon Messenger, for the reason above."
}

remove_repository() {
  if [ "$FAMILY" = pacman ]; then
    write_pacman_conf without
  else
    keep_for_undo "$REPOSITORY_FILE"
    as_root rm -f "$REPOSITORY_FILE"
  fi
}

remove_key_file() {
  local folder
  as_root rm -f "$KEY_FILE" || return 1
  folder="$(dirname "$KEY_FILE")"
  if [ "$FAMILY" != apt ] && [ -d "$folder" ] && ! rpm -qf "$folder" >/dev/null 2>&1; then
    as_root rmdir --ignore-fail-on-non-empty "$folder"
  fi
}

main() {
  settings
  choose_language
  options "$@"
  start
  look_at_system
  find_root
  choose_form
  if [ "$ACTION" = install ]; then install_or_update; else uninstall; fi
}

{ main "$@" </dev/null; }
