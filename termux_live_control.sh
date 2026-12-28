#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

REPO="JEFFERSON99151/BUCKTJRA-APP"
DIR="$HOME/BUCKTJRA-APP"
BRANCH="main"
INTERVAL="${INTERVAL:-60}"

say(){ printf '\n[BUCKTJRA] %s\n' "$*"; }
command -v pkg >/dev/null 2>&1 || { echo "Execute este script no Termux oficial."; exit 1; }

say "Este controlador sincroniza o código e baixa APKs publicados. Não concede permissões sensíveis nem instala APKs silenciosamente."
read -r -p "Continuar? [s/N] " answer
[[ "$answer" =~ ^[sS]$ ]] || exit 0

termux-setup-storage || true
termux-wake-lock || true

say "Atualizando pacotes do Termux..."
pkg update -y
pkg install -y git gh python ffmpeg nodejs-lts openjdk-17 android-tools termux-api

if ! gh auth status >/dev/null 2>&1; then
  say "Faça login no GitHub. O script não solicita nem armazena sua senha."
  gh auth login
fi

if [[ ! -d "$DIR/.git" ]]; then
  git clone "https://github.com/$REPO.git" "$DIR"
fi
cd "$DIR"
git remote set-url origin "https://github.com/$REPO.git"

sync_once(){
  cd "$DIR"
  if [[ -n "$(git status --porcelain)" ]]; then
    say "Há alterações locais; sincronização pausada para não sobrescrevê-las."
    return
  fi
  git fetch origin "$BRANCH"
  local local_sha remote_sha
  local_sha="$(git rev-parse HEAD)"
  remote_sha="$(git rev-parse "origin/$BRANCH")"
  if [[ "$local_sha" != "$remote_sha" ]]; then
    git merge --ff-only "origin/$BRANCH"
    say "Código sincronizado: $(git rev-parse --short HEAD)"
  fi

  local run_id conclusion
  run_id="$(gh run list --repo "$REPO" --workflow build_release_apk.yml --branch "$BRANCH" --limit 1 --json databaseId --jq '.[0].databaseId // empty' 2>/dev/null || true)"
  [[ -n "$run_id" ]] || return
  conclusion="$(gh run view "$run_id" --repo "$REPO" --json conclusion --jq '.conclusion // empty' 2>/dev/null || true)"
  if [[ "$conclusion" == "success" ]]; then
    local target="$DIR/downloads/run-$run_id"
    mkdir -p "$target"
    if [[ ! -f "$target/app-release.apk" ]]; then
      gh run download "$run_id" --repo "$REPO" --dir "$target" || return
      local apk
      apk="$(find "$target" -type f -name '*.apk' -print -quit)"
      if [[ -n "$apk" ]]; then
        say "APK baixado: $apk"
        read -r -p "Abrir o instalador Android agora? [s/N] " open_answer
        if [[ "$open_answer" =~ ^[sS]$ ]]; then termux-open "$apk"; fi
      fi
    fi
  fi
}

say "Sincronização iniciada. Intervalo: ${INTERVAL}s. CTRL+C encerra."
while true; do
  sync_once || say "Falha nesta rodada; nova tentativa no próximo ciclo."
  sleep "$INTERVAL"
done
