# nails-ipa-builder

Сборка **неподписанного IPA** для `nails-mobile` на облачном macOS-раннере GitHub.
Собранного локально Xcode не требует: рабочий Mac — Monterey, а Expo SDK 57 / RN 0.86
просят Xcode 26.x, поэтому сборка только в облаке.

## Почему бесплатно

Job выполняется в **этом** (публичном) репозитории, а GitHub тарифицирует раннер по репо,
где запущен workflow. Стандартные GitHub-hosted раннеры в публичных репо бесплатны и не
тратят included compute. Приватный код при этом наружу не попадает: он подтягивается
всё лишь read-only deploy-ключом.

Для справки, если запускать workflow из приватного репо (`nails-mobile/.github/workflows/build-ipa.yml`):
GitHub Free даёт $12 compute/мес, macOS = $0.062/мин → ≈190 мин ≈ 5–8 сборок в месяц.
Без карты на аккаунте просто блокируется, не списывается.

## Запуск

```bash
gh workflow run build-ipa.yml -R <you>/nails-ipa-builder \
  -f repo=<you>/nails-mobile -f ref=main -f app_dir=. -f ipa_name=nails-mobile-unsigned
# или без gh:
curl -X POST -H "Authorization: Bearer $TOKEN" \
  https://api.github.com/repos/<you>/nails-ipa-builder/actions/workflows/build-ipa.yml/dispatches \
  -d '{"ref":"main","inputs":{"repo":"<you>/nails-mobile","ref":"main","app_dir":".","ipa_name":"nails-mobile-unsigned"}}'
```

Готово ≈ 13 минут (проверено на реальном прогоне: Xcode 26.6 + iOS 26.5 SDK, IPA 12 МБ,
`Payload/NailsMobile.app`, arm64, `code object is not signed at all`).

Забрать последний IPA и заодно удалить артефакт с GitHub:

```bash
./get-latest-ipa.sh   # → ~/Downloads/nails-ipa/nails-mobile-unsigned.ipa
```

## Установка на iPhone

1. IPA → на телефон (AirDrop / Files / `AltStore → Download from URL`).
2. AltStore Classic 2.3b1+ умеет подписывать и продлевать **на самом телефоне**, без Mac
   и без запущенного AltServer. Sideloadly тоже подходит.
3. Apple ID бесплатный: **3 приложения одновременно, подпись живёт 7 дней**, дальше продление
   (AltStore делает сам, пока телефон в сети).
4. На телефоне нужен включённый Developer Mode: Настройки → Конфиденциальность и безопасность → Режим разработчика.

## Что внутри пайплайна

`actions/checkout` (SSH deploy-key) → newest Xcode (`sort -V`) → `npm install` →
`npx expo prebuild --platform ios --non-interactive --clean` → `pod install` →
`xcodebuild -workspace ... -sdk iphoneos CODE_SIGNING_ALLOWED=NO` → `Payload/*.app` → zip в `.ipa`.

Подписи нет намеренно — её навешивает AltStore/Sideloadly твоим Apple ID при установке.

## Ключи и что где лежит

| Secret | Репо | Что это |
| --- | --- | --- |
| `DEPLOY_KEY` | `nails-ipa-builder` (public) | приватная часть read-only deploy-ключа `nails-mobile` |

Deploy-ключ добавлен в `nails-mobile` с `read_only: true` → записать в репо им ничего не страшно.
Отозвать: Settings → Deploy keys → удалить; приватная часть лежит в `~/.ssh/nails-deploy`.
