# Last Kingdom: Timefall

Однопользовательская RTS для Windows и Linux x86-64. Игра работает локально, подключение к сети не требуется. Русский и английский переключаются кнопкой **RU / EN**.

## Первый запуск

- Windows: распакуйте архив целиком, запустите **Timefall.exe**.
- Linux: в распакованном каталоге выполните `chmod +x Timefall`, затем `./Timefall`. Нужен графический драйвер с OpenGL 3.3.
- Не отделяйте **Timefall.pck** от программы. Для игры не нужно устанавливать Godot.
- Сначала пройдите обучение. Оно не заменяет сохранённый забег и не начисляет осколки. Обычная новая игра заменяет предыдущий забег. Чтобы повторить карту, введите цифры на экране выбора противника.

## Как играть

Разрушьте главную базу на востоке, пока цел ваш первый замок. Сразу разверните экономику и прикрытие: враг начинает набирать войска через 12 секунд. Сначала можно поставить шахту и два дома вблизи неё. Гора усиливает добычу, кузница рядом с горой и шахтой завершает комплекс. Дальность связи — 205 пикселей от первого участника. Указы действуют глобально. Для продвижения стройте новые здания по направлению к противнику.

- Щёлкните карту и место применения или перетащите её на поле. В руке указана справочная цена: золото списывается при покупке, не при розыгрыше. Красный контур означает недопустимое размещение. ПКМ отменяет выбор. Колесо над рукой листает страницы.
- Войска выбираются ЛКМ или рамкой. Shift добавляет отряды. ПКМ по земле — идти, по противнику — фокусировать цель. Ctrl + цифра сохраняет группу, цифра вызывает её. Отряды ведут бой автоматически. Для телепортации сначала выделите отряд.
- Камера: WASD, стрелки, средняя кнопка, мини-карта; колесо — масштаб; H — замок, F — выбранный отряд. Сверните панель торговца одноимённой кнопкой, если она закрывает цель.
- Пробел — пауза. Esc — отмена или меню. Один день — 60 секунд при ×1. Доход начисляется раз в 10 секунд. Ассортимент обновляется на рассвете. Купив бронь, отметьте слот ПКМ до обновления.
- В коллекции и справочнике связей печатайте для поиска, Backspace стирает символ. Фильтры меняются щелчком. На пятом уровне отряда можно переключать специализацию. Изменения коллекции вступают в силу со следующего нового забега.

## Сохранения

Файлы профиля и текущего забега независимы. Каталог Godot: Windows — `%APPDATA%/Godot/app_userdata/Last Kingdom Timefall`, Linux — `~/.local/share/godot/app_userdata/Last Kingdom Timefall`. В каждом файле есть версия и SHA-256. При повреждении читается проверенная резервная копия. Сохранение — при старте, на рассвете, из меню паузы и при нормальном закрытии игры.

## English quick start

Extract everything together. Run **Timefall.exe** on Windows or **chmod +x Timefall && ./Timefall** on Linux. Use **RU / EN** on the title screen. Training does not overwrite your run. Destroy the eastern keep before your first castle falls. Drag cards onto the map; the price is paid only when buying. Build near your existing buildings. Place a mine near a mountain and forge for extra income. Select squads with left click or drag, Shift to add, right-click to move or focus an enemy. Ctrl + number stores a group. Pan with WASD, arrows, middle drag or minimap; scroll to zoom, H for home, F for selection. Space pauses; Esc cancels or opens the menu. The merchant refreshes daily. Type directly to search in the collection or enter a numeric map seed in setup.

## Credits

Game design & code: Codex. Original pixel artwork: OpenAI ImageGen. Music and sound synthesis: original procedural compositions. Godot Engine 4.5.1 and third-party notices: [license](./GODOT-LICENSE.txt), [copyright](./GODOT-COPYRIGHT.txt).
