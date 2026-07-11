# ~/.config/zsh/aliases.zsh

# ==========================================
# Navigation / general
# ==========================================
alias ll='ls -lah'
alias ..='cd ..'
alias ...='cd ../..'

# ==========================================
# Git
# ==========================================
alias gs='git status'
alias gd='git diff'
alias gds='git diff --staged'
alias ga='git add'
alias gaa='git add --all'
alias gc='git commit'
alias gcm='git commit -m'
alias gco='git checkout'
alias gb='git branch'
alias gp='git push'
alias gpl='git pull'
alias gl='git log --oneline --graph --decorate'
alias gst='git stash'
alias gstp='git stash pop'

# ==========================================
# Docker
# ==========================================
alias d='docker'
alias dc='docker compose'
alias dps='docker ps'
alias dpsa='docker ps -a'
alias dimg='docker images'
alias dex='docker exec -it'
alias dlogs='docker logs -f'
alias dstop='docker stop $(docker ps -q)'
alias dprune='docker system prune -f'

# ==========================================
# Python / uv / ruff
# ==========================================
alias py='python3'
alias mkvenv='python3 -m venv .venv'
alias av='source .venv/bin/activate'

# Full bootstrap: create .venv, activate it, install uv into it
alias newvenv='python3 -m venv .venv && source .venv/bin/activate && pip install -U uv'

alias uvr='uv run'
alias uvs='uv sync'
alias uva='uv add'
alias uvrm='uv remove'
alias lint='ruff check .'
alias lintfix='ruff check --fix .'
alias fmt='ruff format .'
