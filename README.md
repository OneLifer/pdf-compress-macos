# PDF Compression Service for macOS

Автоматическое сжатие PDF файлов при помещении в "горячую папку". Zero-touch решение для подготовки PDF к отправке по email.

## Как это работает

1. **Помещаете PDF** в папку `~/Desktop/PDF-Input`
2. **Автоматически сжимается** (обычно 50-80% уменьшение размера)
3. **Результат появляется** в `~/Desktop/PDF-Output` с суффиксом `_compressed`
4. **Оригинал удаляется** автоматически
5. **macOS уведомление** показывает результат сжатия

## Установка

### Быстрая установка

```bash
cd pdf-compress-mac
chmod +x install.sh
./install.sh
```

### Ручная установка

1. Установите зависимости:
```bash
brew install ghostscript fswatch
```

2. Скопируйте скрипт:
```bash
cp compress-pdf.sh /usr/local/bin/
chmod +x /usr/local/bin/compress-pdf.sh
```

3. Установите автозапуск:
```bash
cp com.user.pdfcompressor.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.user.pdfcompressor.plist
```

## Настройка качества сжатия

Откройте `/usr/local/bin/compress-pdf.sh` и измените переменную `QUALITY`:

| Значение | DPI | Использование |
|----------|-----|---------------|
| `screen` | 72 | Минимальный размер, для просмотра на экране |
| `ebook` | 150 | **По умолчанию** - баланс качества и размера для email |
| `printer` | 300 | Для печати |
| `prepress` | 300 | Максимальное качество с сохранением цветов |

## Управление сервисом

**Остановить:**
```bash
launchctl unload ~/Library/LaunchAgents/com.user.pdfcompressor.plist
```

**Запустить:**
```bash
launchctl load ~/Library/LaunchAgents/com.user.pdfcompressor.plist
```

**Перезапустить:**
```bash
launchctl unload ~/Library/LaunchAgents/com.user.pdfcompressor.plist
launchctl load ~/Library/LaunchAgents/com.user.pdfcompressor.plist
```

**Проверить статус:**
```bash
launchctl list | grep pdfcompressor
```

## Логи

Все операции логируются в `~/Desktop/PDF-Output/compression.log`

Формат лога:
```
2024-01-15 14:30:22 - Processing: presentation.pdf (45.32MB)
2024-01-15 14:30:28 - Success: presentation.pdf -> 8.45MB (81% reduction)
2024-01-15 14:30:28 - Deleted original: presentation.pdf
```

## Изменение папок

Для изменения расположения папок, отредактируйте переменные в начале `/usr/local/bin/compress-pdf.sh`:

```bash
INPUT_DIR="$HOME/Desktop/PDF-Input"
OUTPUT_DIR="$HOME/Desktop/PDF-Output"
```

После изменения перезапустите сервис.

## Удаление

```bash
launchctl unload ~/Library/LaunchAgents/com.user.pdfcompressor.plist
rm ~/Library/LaunchAgents/com.user.pdfcompressor.plist
rm /usr/local/bin/compress-pdf.sh
```

При желании удалите папки:
```bash
rm -rf ~/Desktop/PDF-Input ~/Desktop/PDF-Output
```

## Устранение неполадок

**Сервис не запускается:**
```bash
# Проверьте ошибки
cat /tmp/pdfcompressor.err
```

**Ghostscript не найден:**
```bash
brew install ghostscript
```

**fswatch не найден (используется polling):**
```bash
brew install fswatch
# Перезапустите сервис
```

**Файлы не обрабатываются:**
- Убедитесь, что файл имеет расширение `.pdf` или `.PDF`
- Проверьте лог на ошибки
- Убедитесь, что сервис запущен: `launchctl list | grep pdfcompressor`

## Требования

- macOS 10.14+
- Homebrew
- ~100MB для зависимостей (Ghostscript, fswatch)
