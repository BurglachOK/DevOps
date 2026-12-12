#!/usr/bin/env bash
set -euo pipefail

# Перевірка прав суперкористувача (потрібні для apt та встановлення Docker)
if [[ "${EUID}" -ne 0 ]]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    echo "Помилка: запустіть скрипт від імені root або встановіть sudo." >&2
    exit 1
  fi
else
  SUDO=""
fi

APT_UPDATED=0

update_apt_once() {
  if [[ "${APT_UPDATED}" -eq 0 ]]; then
    echo "Оновлення списку пакетів APT..."
    ${SUDO} apt-get update -y
    APT_UPDATED=1
  fi
}

install_docker_and_compose() {
  local has_docker=0
  local has_compose=0

  if command -v docker >/dev/null 2>&1; then
    echo "[OK] Docker уже встановлено: $(docker --version)"
    has_docker=1
  fi

  if docker compose version >/dev/null 2>&1 || command -v docker-compose >/dev/null 2>&1; then
    echo "[OK] Docker Compose уже встановлено."
    has_compose=1
  fi

  if [[ "${has_docker}" -eq 1 && "${has_compose}" -eq 1 ]]; then
    return 0
  fi

  update_apt_once
  echo "Встановлення залежностей для репозиторію Docker..."
  ${SUDO} apt-get install -y ca-certificates curl gnupg

  ${SUDO} install -m 0755 -d /etc/apt/keyrings
  if [[ ! -f /etc/apt/keyrings/docker.gpg ]]; then
    . /etc/os-release
    local distro="${ID}"
    curl -fsSL "https://download.docker.com/linux/${distro}/gpg" | ${SUDO} gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    ${SUDO} chmod a+r /etc/apt/keyrings/docker.gpg
  fi

  if [[ ! -f /etc/apt/sources.list.d/docker.list ]]; then
    . /etc/os-release
    local distro="${ID}"
    local codename="${VERSION_CODENAME}"
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/${distro} ${codename} stable" | ${SUDO} tee /etc/apt/sources.list.d/docker.list >/dev/null
    ${SUDO} apt-get update -y
  fi

  local packages_to_install=()
  if [[ "${has_docker}" -eq 0 ]]; then
    packages_to_install+=(docker-ce docker-ce-cli containerd.io)
  fi
  if [[ "${has_compose}" -eq 0 ]]; then
    packages_to_install+=(docker-compose-plugin)
  fi

  if [[ "${#packages_to_install[@]}" -gt 0 ]]; then
    echo "Встановлення пакетів: ${packages_to_install[*]}..."
    ${SUDO} apt-get install -y "${packages_to_install[@]}"
  fi

  # Додаємо поточного користувача (якщо запущено через sudo) до групи docker
  if [[ -n "${SUDO_USER:-}" ]]; then
    ${SUDO} usermod -aG docker "${SUDO_USER}" || true
  fi

  echo "[DONE] Перевірка Docker та Docker Compose:"
  docker --version || true
  docker compose version || true
}

check_python_39_plus() {
  if ! command -v python3 >/dev/null 2>&1; then
    return 1
  fi

  python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)'
}

install_python_and_pip() {
  if check_python_39_plus; then
    echo "[OK] Python 3.9+ уже встановлено: $(python3 --version)"
  else
    update_apt_once
    echo "Встановлення Python 3 та базових утиліт..."
    ${SUDO} apt-get install -y python3 python3-venv python3-dev build-essential

    if ! check_python_39_plus; then
      echo "Помилка: встановлена версія Python молодша за 3.9 ($(python3 --version)). Оновіть дистрибутив або додайте відповідний PPA/репозиторій." >&2
      exit 1
    fi
    echo "[DONE] Встановлено $(python3 --version)"
  fi

  if ! command -v pip3 >/dev/null 2>&1 && ! python3 -m pip --version >/dev/null 2>&1; then
    update_apt_once
    echo "Встановлення pip для Python 3..."
    ${SUDO} apt-get install -y python3-pip
  else
    echo "[OK] pip для Python 3 уже доступний."
  fi
}

install_django() {
  if python3 -c "import django" >/dev/null 2>&1; then
    local dj_ver
    dj_ver=$(python3 -c "import django; print(django.get_version())")
    echo "[OK] Django уже встановлено (версія ${dj_ver})."
    return 0
  fi

  echo "Встановлення Django через pip..."
  # У нових Ubuntu/Debian (PEP 668) pip може вимагати --break-system-packages для глобального встановлення
  if python3 -m pip install --upgrade pip >/dev/null 2>&1; then
    :
  fi

  if ! python3 -m pip install Django 2>/dev/null; then
    python3 -m pip install --break-system-packages Django
  fi

  echo "[DONE] Встановлено Django: $(python3 -c 'import django; print(django.get_version())')"
}

main() {
  install_docker_and_compose
  install_python_and_pip
  install_django
  echo "Усі інструменти перевірено та готово до роботи!"
}

main "$@"
