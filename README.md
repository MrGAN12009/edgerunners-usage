# Edgerunners Usage

Native macOS menu bar monitor for Codex limits via Hermes CLI. Russian UI, no Dock icon, no bundled credentials or analytics.

**ϟ 92%  ◇ 99%** — пример: остаток на 5 часов и неделю, не расход. При дробном остатке округление вверх. Нажмите на проценты, чтобы увидеть время сброса в местном часовом поясе, обновить данные или включить автозапуск. Для узкой строки меню можно оставить только сессию. Стрелка вниз — хотя бы один остаток ≤10%. `!` — последняя попытка обновления не удалась, старые данные могут быть неактуальны.

### Установка

macOS 13+, Swift (Command Line Tools), настроенный Hermes CLI. Проверьте `hermes usage --json`: нужен провайдер `openai-codex` с окнами Session и Weekly в основном профиле. Поддерживаются стандартная установка Hermes, `~/.local/bin` и Homebrew.

```sh
git clone https://github.com/MrGAN12009/edgerunners-usage.git
cd edgerunners-usage
sh build.sh
mkdir -p ~/Applications
cp -R .build/EdgerunnersUsage.app ~/Applications/
open ~/Applications/EdgerunnersUsage.app
```

Сборка запускает тесты и подписывает приложение локально (ad hoc). При обновлении сначала закройте приложение. Приложение вызывает Hermes при старте, каждые три минуты, после сна и по кнопке. С провайдером общается сам Hermes. Для удаления отключите автозапуск, выберите «Выйти» и переместите приложение в корзину.
