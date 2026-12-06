# Football Manager 2024 - All-in-One Toolkit & Setup

Универсальный набор инструментов и автоматизированный установщик для **Football Manager 2024**.

Основано на лицензионном фиксе с [FMScout: FM24 Real Names Licence Fix](https://www.fmscout.com/a-fm24-real-names-license-fix.html) и скине **Buildup24 v2**.

---

## 🧰 Возможности All-in-One Toolkit

Скрипты (`auto-install.bat` на Windows, `mac-install.sh` на macOS и `linux-install.sh` на Linux) оснащены удобным интерактивным меню:

```text
===================================================================
          Football Manager 2024 - All-in-One Toolkit
===================================================================

  [1] Real Names & License Fix  (Competitions, Clubs, Awards, Teams)
  [2] Install Skin              (Download & Install Buildup24 v2)
  [3] Clear Game Cache          (Fix skin/graphic cache glitches)
  [4] Backup Saves & Tactics    (Create zip backup of games/tactics)
  [5] Full Setup (All-in-One)   (License Fix + Skin + Clear Cache)

  -----------------------------------------------------------------
  [0] Exit
===================================================================
```

### 1. `[1]` Real Names & License Fix
- Полностью исправляет названия соревнований, клубов, континентальных наград и кубков.
- Разблокирует сборные Германии и Японии.
- Удаляет лицензионные ограничения для «Интера», «Милана» и японских клубов.
- Автоматически находит установку игры (Windows: Steam, Epic Games, Xbox Game Pass; Linux: Steam/Proton, включая Flatpak и дополнительные библиотеки Steam) и обновляет все версии базы данных (`2430`, `2400`, `2300` и др.).

### 2. `[2]` Install Skin (Buildup24 v2)
- Автоматически проверяет наличие и скачивает скин **Buildup24 v2** напрямую с Google Drive в папку `skins` игры.
- Если скин уже скачан, проверяет его целостность и не тратит лишний трафик.

### 3. `[3]` Clear Game Cache
- Очищает папку кэша интерфейса (Windows: `%LOCALAPPDATA%\Sports Interactive\Football Manager 2024\Caches`; Linux/Proton: `AppData/Local/Sports Interactive/Football Manager 2024/Caches` внутри Wine-префикса).
- Решает проблему, когда игра не видит новые лица, логотипы или криво отображает обновлённый скин.

### 4. `[4]` Backup Saves & Tactics
- Быстрое создание zip-архива с вашими сохранениями (`games`), тактиками (`tactics`), шортлистами (`shortlists`), видами (`views`) и базами данных (`editor data`).
- Архив сохраняется в `Backups/FM24_Backup_<дата_время>.zip` внутри пользовательской папки FM24 (на Windows — `Documents\Sports Interactive\Football Manager 2024`).

### 5. `[5]` Full Setup (All-in-One)
- Выполняет всё в один клик: устанавливает Real Names Fix, скачивает скин и очищает кэш для первого запуска.

---

## 🚀 Запуск

### Windows
Запустите `auto-install.bat` (двойным кликом или при необходимости правой кнопкой мыши -> «Запуск от имени администратора»).

### macOS
1. Откройте Терминал.
2. Введите `bash ` (с пробелом в конце), перетащите файл `mac-install.sh` в окно Терминала и нажмите `Enter`.

### Linux (Steam / Proton)
1. Установите **Bash 4.3+**, **curl** (для скачивания скина), **zip** (для резервных копий) и **pgrep** из пакета `procps` / `procps-ng`. Например, на Ubuntu/Debian: `sudo apt install bash curl zip procps`.
2. Запустите FM24 через Proton хотя бы один раз, чтобы игра создала пользовательские папки, затем закройте её.
3. Откройте терминал в папке набора и выполните (без `sudo`):
   ```bash
   bash linux-install.sh
   ```

Файлы `FM24 Fix by FMScout.lnc` и `FM24 Club Names by FMScout.lnc` должны лежать рядом со скриптом. Если рядом есть `Buildup24 v2.fmf`, он будет установлен без скачивания.

Скрипт проверяет стандартные установки Steam, Steam Flatpak и пути из `libraryfolders.vdf`. Скины и резервные копии сохраняются в пользовательскую папку FM24, найденную в `steamapps/compatdata/2252570/pfx/drive_c/users/*/Documents/Sports Interactive/Football Manager 2024` (либо в существующую папку FM24 в `~/Documents` / `$XDG_DATA_HOME`). При нескольких найденных пользовательских папках используется первая; кэш очищается во всех найденных папках `Caches`.

Если установка не найдена, скрипт попросит вставить путь к папке игры или базы данных. Для Heroic, Lutris, другого Wine-префикса или нестандартной пользовательской папки можно явно задать пути:

```bash
FM24_GAME_DIR="/path/to/Football Manager 2024" \
FM24_USER_DIR="/path/to/Sports Interactive/Football Manager 2024" \
FM24_CACHE_DIR="/path/to/Sports Interactive/Football Manager 2024/Caches" \
bash linux-install.sh
```

Каждая переменная необязательна и заменяет соответствующий автоматический поиск. Папки должны уже существовать; `FM24_CACHE_DIR` должен указывать именно на папку `Caches`. Для поиска пользовательских папок и кэша в другом Wine-префиксе также поддерживается `WINEPREFIX`.

---

## 🎨 Активация скина в игре

1. Запустите FM24 и откройте **Настройки** (*Preferences*).
2. Перейдите в раздел **Интерфейс** (*Interface*).
3. В списке **Тема/Скин** (*Skin*) выберите **Buildup24 v2**.
4. Нажмите **Подтвердить** (*Confirm / Reload Skin*).

---

## ℹ️ Важные примечания по лицензиям

- **Существующие сохранения:** реальные названия клубов, кубков и турниров применятся сразу.
- **Бразильские клубы и сборные (Германия, Япония):** полное снятие трёхбуквенных сокращений с бразильских клубов и появление реальных игроков в сборных Германии и Японии требуют начала **новой карьеры** (так как эти данные считываются файлами `.dbc` строго при генерации нового сейва).

---

## Проверка Linux-скрипта

```bash
bash -n linux-install.sh
python3 -m unittest discover -s tests -v
```

Для автотестов нужен Python 3. Они работают во временных папках, не затрагивают установленную игру и не скачивают файлы из сети.
