# Fn+F11 — проверка и подключение на Samsung NP350V5C

Понадобятся экспериментальная сборка с `CONFIG_NP350V5C_EC_PROFILE=y`, стандартный `samsung-galaxybook` и Python 3 на x86-64. Это не драйвер ядра. Не давайте пользователям произвольный доступ к `/dev/input` или записям в sysfs.

1. Подтвердите в Linux `cat /sys/class/platform-profile/*/name` → `samsung-galaxybook`, `cat /sys/firmware/acpi/platform_profile_choices` → `quiet balanced`. Не продолжайте при ошибке EC или несовпадении профилей. Загрузка самого драйвера запрашивает `balanced`.
2. Из каталога `hotkey` запустите `sudo python3 -I toggle.py --monitor`, нажмите Fn+F11 один раз. Ожидается одна строка `Fn+F11: detected, no change`. Обычная F11 не должна давать события. Завершите Ctrl+C. Убедитесь, что профиль не переключился сам и на эту клавишу нет другого обработчика.
3. После проверки охлаждения и при подключённом БП можно отдельно проверить `sudo python3 -I toggle.py --switch`. Контролируйте текущий профиль и температуру. Два нажатия с паузой должны вернуть исходный режим. При любых проблемах прекратите тест; для возврата к Normal через штатный драйвер: `echo balanced | sudo tee /sys/firmware/acpi/platform_profile` и затем `cat /sys/firmware/acpi/platform_profile`. Не полагайтесь только на результат записи.
4. Только после проверки, если нужен автозапуск:

```sh
sudo install -D -o root -g root -m 0755 toggle.py /usr/local/lib/np350-fn/toggle.py
sudo install -o root -g root -m 0644 np350-fn.service /etc/systemd/system/np350-fn.service
sudo systemctl daemon-reload
sudo systemctl enable --now np350-fn.service
sudo journalctl -u np350-fn.service -n 10 --no-pager
```

Отключить: `sudo systemctl disable --now np350-fn.service`. Остановка сама не меняет профиль. Никаких изменений DMI, `force=1`, загрузки `samsung-laptop`, DKMS или установки `acpi_call` не требуется.
