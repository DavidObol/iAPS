# Как собрать iAPS в GitHub Actions и подписать через Signulous

GitHub собирает неподписанный файл `iAPS-unsigned.ipa` из ветки `main` форка [aa-trsv/iAPS](https://github.com/aa-trsv/iAPS). Signulous подписывает его для зарегистрированного iPhone. Собирать можно без Mac, Xcode и собственного платного аккаунта Apple Developer. Нужны аккаунт GitHub и действующая регистрация iPhone в Signulous. В этой версии проекта минимальная версия iOS для iAPS — 17.6.

**В GitHub вводите только Team ID** — 10 заглавных латинских букв и цифр из профиля подписи. Сертификат, пароль, UDID, файлы `.p12` и `.mobileprovision` оставьте у себя. В публичном форке Team ID будет виден в журнале, сводке запуска и IPA.

> iAPS — экспериментальное приложение, которое может управлять подачей инсулина. Подпись могут отозвать, а отдельные функции после переподписи могут оказаться недоступны. До обновления сохраните настройки и резервную копию, предусмотрите резервный способ управления терапией. Не удаляйте рабочую установку ради проверки. Первую проверку проводите без управления реальной помпой.

## 1. Узнайте Team ID для своего iPhone

1. На iPhone откройте в Safari [Signulous](https://www.signulous.com/register). Для новой регистрации выберите **iOS Code Signing**. Если устройство уже зарегистрировано, перейдите сразу в [Signing Dashboard](https://www.signulous.com/dashboard).
2. Если сайт предложит **Link This Device**, выполните привязку по его подсказкам. Временный профиль привязки устройства и профиль подписи приложения — разные файлы.
3. Откройте [Check Order](https://www.signulous.com/check-order) или ссылку из письма о регистрации. Найдите загрузку файлов сертификата и профиля. Нужен файл **`.mobileprovision`** для того варианта подписи, который будет использован на сайте. Если доступны Development и Distribution, уточните, какой из них использует панель для вашего IPA.
4. На компьютере откройте [проверку профиля](signulous-profile.html) на GitHub, нажмите **Download raw file** и откройте скачанный HTML в браузере. Выберите файл `.mobileprovision`. Страница работает локально, в том числе без интернета. Скопируйте показанный Team ID. Проверьте срок действия и список прав.
5. Если у вас только iPhone, файл недоступен или непонятно, какой профиль используется, уточните в [поддержке Signulous](https://www.signulous.com/support) — «What is the 10-character Apple Team ID used to sign a custom IPA for my device in the Signing Dashboard? Will the signer replace the bundle ID, and which App Groups does the profile allow?»

<details>
<summary>Другие способы прочитать Team ID</summary>

На Mac откройте Терминал и подставьте путь к скачанному файлу.

```bash
security cms -D -i "$HOME/Downloads/Distribution.mobileprovision" \
  | plutil -extract TeamIdentifier.0 raw -o - -
```

На Windows можно открыть копию профиля в редакторе, который показывает текст внутри двоичных файлов. Найдите `<key>TeamIdentifier</key>` и скопируйте первую строку из следующего массива `<array>`. Если редактор не показывает XML, используйте локальную проверку выше.

Пример с вымышленными данными

```xml
<key>TeamIdentifier</key>
<array>
    <string>ABC123DE45</string>
</array>
```

Здесь надо скопировать только `ABC123DE45`. Не берите префикс из `application-identifier` наугад. [Apple объясняет](https://developer.apple.com/library/archive/technotes/tn2415/), почему он может отличаться от Team ID.

</details>

## 2. Соберите IPA в своём форке

1. Войдите в GitHub, откройте [aa-trsv/iAPS](https://github.com/aa-trsv/iAPS) и нажмите **Fork → Create fork**. Убедитесь, что копируете ветку `main` именно этого форка. Если у вас уже есть его копия, проверьте, что она содержит актуальный [workflow](../.github/workflows/build_unsigned_ipa.yml) с полем `team_id`.
2. В **своём** репозитории откройте **Actions**. Если GitHub предложит включить workflows, ознакомьтесь с ними и включите их. Для ручного запуска нужны права на запись в репозиторий.
3. Слева выберите **Build unsigned iAPS IPA** → **Run workflow**. Сборка **4. Build iAPS** относится к другому способу подписи. Настраивать Secrets, Fastlane и TestFlight для этого способа не нужно.
4. Выберите ветку **main**. В поле **Apple Team ID** вставьте свой идентификатор без пробелов. Оставьте галочку **Package only the iPhone app** для первой установки. Так в IPA не попадут Apple Watch и Live Activity, которым нужна отдельная подпись. Если Signulous поддерживает подпись обоих вложенных компонентов, галочку можно снять.
5. Нажмите **Run workflow**, откройте новый запуск и дождитесь зелёной отметки. В **Summary** сверьте идентификаторы и строку `iPhone only`. В разделе **Artifacts** скачайте **iAPS-unsigned-ipa**. Архив **build-log** нужен только для диагностики.
6. Распакуйте скачанный ZIP один раз. На iPhone для этого нажмите на архив в приложении «Файлы». Внутри должен быть **`iAPS-unsigned.ipa`**. Сам IPA оставьте целым.

Если кнопки запуска нет, проверьте владельца форка, права на запись, состояние Actions и наличие workflow в основной ветке. См. инструкции GitHub по [ручному запуску](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/manually-run-a-workflow) и [скачиванию артефактов](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts).

<details>
<summary>В старой версии есть Run workflow, но нет поля Team ID</summary>

В своём форке откройте файл `Config.xcconfig` в корне репозитория, нажмите на карандаш и замените `DEVELOPER_TEAM = ##TEAM_ID##` на `DEVELOPER_TEAM = ABC123DE45`, указав свой Team ID вместо примера. Сохраните изменение через **Commit changes** в своей ветке и выберите её при запуске **Build unsigned iAPS IPA**. В этой версии Team ID останется в истории Git, а IPA будет включать Apple Watch и Live Activity. При смене команды понадобится повторить правку. В новой версии достаточно заполнить форму запуска.

</details>

## 3. Подпишите и установите на iPhone

1. В Safari на зарегистрированном iPhone откройте [Signing Dashboard](https://www.signulous.com/dashboard). Выберите загрузку собственного IPA и укажите `iAPS-unsigned.ipa` из «Файлов».
2. Если доступен выбор сертификата, используйте вариант из шага 1. При обновлении сохраните прежние параметры подписи и итоговый Bundle ID. Не включайте создание дубликата.
3. Нажмите **Sign App**. Если сервис показывает новый Bundle ID или другую команду, до установки прочитайте раздел об обновлении ниже. После успешной подписи нажмите **Install App** и подтвердите установку в iOS. См. [инструкцию Signulous](https://www.signulous.com/sign-apps).
4. Проверьте, что открылась ожидаемая установка, сохранились настройки и история, приходят свежие данные CGM, в том числе в фоне, работают уведомления и нужные интеграции. Не подключайте к одной помпе две копии iAPS. При сбоях не полагайтесь на новую сборку для автоматического управления.

## 4. Что делать при смене сертификата

**Сначала заново проверьте Team ID.** Сертификат может обновиться внутри той же команды. Сохраните для следующего обновления Team ID, итоговый Bundle ID после подписи и параметры сборки.

| Что изменилось | Что делать |
| --- | --- |
| Только сертификат, команда и идентификаторы прежние | Тот же неподписанный IPA можно подписать повторно, если версия подходит. Перед установкой проверьте права нового профиля. |
| Team ID изменился | Снова выполните **Run workflow** с новым Team ID и подпишите новый IPA. Повтор старого запуска через **Re-run jobs** сохранит старые входные данные. |
| Итоговый Bundle ID или префикс App ID изменился | Возможна вторая установка, отказ iOS обновить приложение или потеря доступа к данным связки ключей. Остановитесь до установки и уточните у Signulous, доступна ли прежняя идентичность приложения. Сохранение данных не гарантировано. |
| Подпись или установка с расширениями не удалась | Проверьте регистрацию устройства и срок действия профиля. Повторите сборку с галочкой **Package only the iPhone app**. Она исключает Watch и Live Activity, но не добавляет прав основному приложению. |

## Что именно меняет Team ID

[Скрипт сборки](../scripts/build-unsigned-ipa.sh) передаёт Team ID в Xcode через `DEVELOPER_TEAM`. [Конфигурация проекта](../Config.xcconfig) использует его в именах. Для примера `ABC123DE45` перед подписью получатся такие значения.

| Компонент | Идентификатор |
| --- | --- |
| iPhone | `ru.artpancreas.ABC123DE45.FreeAPS` |
| Общая группа данных | `group.com.ABC123DE45.loopkit.LoopGroup` |
| Live Activity в полной версии | `ru.artpancreas.ABC123DE45.FreeAPS.LiveActivity` |
| Apple Watch в полной версии | `ru.artpancreas.ABC123DE45.FreeAPS.watchkitapp` |

**Team ID не выдаёт прав.** GitHub проверяет значения в `Info.plist` до подписи. Signulous выбирает фактический сертификат и профиль, может заменить Bundle ID и изменить набор разрешений. Если профиль разрешает только другой Bundle ID, сервис должен согласовать его с подписью. Самостоятельная подстановка Team ID этого не исправит.

Для обмена с xDrip4iOS или Glucose Direct через App Group обоим приложениям нужен доступ к одной и той же группе. Если локальная проверка показывает «нет» для нужной группы, такой обмен с данным профилем не подтверждён. Для HealthKit, фоновой доставки HealthKit и NFC также нужны соответствующие [права iAPS](../FreeAPS/Resources/FreeAPS.entitlements) в профиле и подписи. Запуск приложения сам по себе их не подтверждает.

Если Signulous позволяет скачать подписанный IPA, на Mac можно дополнительно проверить итоговые значения. Подставьте путь к нему и сравните `TeamIdentifier`, `Identifier`, `AppGroupID` и разрешения с ожидаемыми.

```bash
dir=$(mktemp -d)
ditto -x -k "$HOME/Downloads/signed.ipa" "$dir"
app=$(find "$dir/Payload" -maxdepth 1 -name '*.app' -print -quit)
codesign -dv "$app" 2>&1 | grep -E '^(TeamIdentifier|Identifier)='
plutil -extract AppGroupID raw -o - "$app/Info.plist"
codesign -d --entitlements - "$app"
```

Подробнее у Apple — [Team ID](https://developer.apple.com/help/glossary/team-id/), [профили подписи](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles) и [диагностика проблем с правами](https://developer.apple.com/documentation/bundleresources/diagnosing-issues-with-entitlements).
