# Диски и хранилища — виджет KDE Plasma 6

Плазмоид `com.dbulia.diskmonitor` показывает состояние физических дисков, съёмных USB-накопителей и сетевых хранилищ (NFS, SMB/CIFS, SSHFS, rclone, S3FS и др.) прямо на рабочем столе или панели KDE Plasma.

## Возможности

- Отображение заполнения разделов в виде полосы и/или процентов, занятого и свободного места.
- Разделение устройств на группы: **физические диски**, **съёмные / USB**, **сетевые хранилища**.
- Показ непримонтированных сетевых ресурсов из `/etc/fstab`.
- Поддержка квот для S3-хранилищ (ручной лимит для расчёта процента и свободного места).
- Автоматическое обновление по таймеру и обновление при подключении/отключении устройств.
- Настройка масштаба, толщины и цвета полос, порогов предупреждения и критического заполнения.
- Скрытие отдельных путей монтирования из отображения.
- Контекстное действие «Обновить сейчас» и кнопка обновления в заголовке.

## Требования

- KDE Plasma 6 (минимальная версия API — 6.0).
- Python 3 (используется для скрипта сбора данных `contents/scripts/disks.py`).
- Утилита `df` из состава `coreutils` (обычно установлена по умолчанию).
- Для сборки пакета: `zip` (или любой совместимый архиватор ZIP).

## Установка готового пакета

Скачайте собранный пакет `dist/com.dbulia.diskmonitor.plasmoid` из репозитория:

```bash
curl -L -o com.dbulia.diskmonitor.plasmoid \
  https://github.com/danil024/com.dbulia.diskmonitor/raw/main/dist/com.dbulia.diskmonitor.plasmoid
```

Установите пакет:

```bash
kpackagetool6 --type Plasma/Applet --install com.dbulia.diskmonitor.plasmoid
```

Если плазмоид уже установлен, обновите его:

```bash
kpackagetool6 --type Plasma/Applet --upgrade com.dbulia.diskmonitor.plasmoid
```

После установки перезапустите Plasma Shell (или перезайдите в сессию):

```bash
plasmashell --replace &
```

Затем добавьте виджет **«Диски и хранилища»** на рабочий стол или панель: правый клик по рабочему столу → **Добавить элементы…** → **Диски и хранилища**.

### Установка из исходников

```bash
git clone https://github.com/danil024/com.dbulia.diskmonitor.git
cd com.dbulia.diskmonitor
kpackagetool6 --type Plasma/Applet --install .
```

Для обновления установленной из исходников версии используйте `--upgrade .`.

## Сборка

Пакет `.plasmoid` — это ZIP-архив с `metadata.json` и каталогом `contents/`. Пересобрать его можно из корня репозитория:

```bash
rm -rf /tmp/plasmoid-build
mkdir -p /tmp/plasmoid-build/com.dbulia.diskmonitor
cp -a metadata.json contents /tmp/plasmoid-build/com.dbulia.diskmonitor/
find /tmp/plasmoid-build -name '__pycache__' -type d -exec rm -rf {} +
rm -f dist/com.dbulia.diskmonitor.plasmoid
ROOT="$PWD"
(cd /tmp/plasmoid-build/com.dbulia.diskmonitor && \
  zip -r -X "$ROOT/dist/com.dbulia.diskmonitor.plasmoid" metadata.json contents)
```

Проверить содержимое архива:

```bash
unzip -l dist/com.dbulia.diskmonitor.plasmoid
```

Проверить установку пакета без затрагивания основной системы:

```bash
kpackagetool6 --type Plasma/Applet --install dist/com.dbulia.diskmonitor.plasmoid \
  --packageroot /tmp/pkgtest
```

## Настройка

Параметры виджета доступны через правый клик по виджету → **Настроить «Диски и хранилища»**.

### Основные

- **Заголовок** — показывать заголовок и задать его текст.
- **Обновление (сек)** — интервал автоматического опроса (от 5 до 3600 секунд).
- **Источники** — включить физические диски, съёмные/USB-устройства, сетевые хранилища, непримонтированные ресурсы из `/etc/fstab`, разделы `/boot` и `/boot/efi`.
- **Скрыть пути** — список путей монтирования через запятую, например: `/mnt/iso-s3, /home/extra_data`.
- **Квоты (лимиты)** — лимиты для S3-хранилищ в формате `путь=размер` через запятую, например: `/mnt/tech-dep-s3=500G, /mnt/iso-s3=2T`. Поддерживаются суффиксы `M`, `G`, `T`.
- **Поля в строке** — проценты, занято, общий объём, свободно, путь монтирования.

### Внешний вид

- Автоматический или ручной масштаб (60–300 %).
- Отображение иконок устройств и заголовков секций.
- Толщина и скругление полосы заполнения.
- Цвета для физических, съёмных и сетевых дисков.
- Пороги предупреждения и критического заполнения и их цвета.

## Проверка скрипта вручную

Скрипт выводит JSON с данными о дисках:

```bash
python3 contents/scripts/disks.py
python3 contents/scripts/disks.py --show-boot --show-unmounted
python3 contents/scripts/disks.py --quotas "/mnt/iso-s3=2T"
```

## Удаление

```bash
kpackagetool6 --type Plasma/Applet --remove com.dbulia.diskmonitor
```

## Лицензия

GPL-2.0-or-later.
