# nixrice — NixOS конфиг + райс

Декларативный NixOS-конфиг с райсом на niri. Один флейк — два таргета: тест-VM и реальное железо (NVIDIA RTX 2060 SUPER).

Рабочие доки (дизайн, решения, инвентарь, план) лежат локально в `docs/` — в git не входят.

## Структура

```
/storage/nixrice/
├── ref/            # библиотека референсов (24 репо, gitignored)
├── flake.nix       # входная точка: nixosConfigurations.vm / real
├── hosts/
│   ├── vm/         # virtio, тест-окружение, tiny-skia fallback
│   └── real/       # NVIDIA RTX 2060 SUPER (проприетарный драйвер + VRAM-фикс) — запланирован (Task 7)
├── modules/
│   ├── desktop/    # niri, ashell, fuzzel, локскрин, порталы, анимации
│   ├── themes/     # свитчер тем (matugen: палитры, стили, обои-паки) — запланирован (Task 6)
│   ├── programs/   # софт по категориям (см. SOFTWARE.md) — запланирован (Task 5)
│   └── home/       # home-manager: shell, git, бинды, dotfiles
├── install.sh      # установка/применение конфига: ./install.sh [--iso] [vm|real]
└── wallpapers/     # запланировано (Task 6)
```

## Обновление системы (fish-функции)
- `update` — обновить `flake.lock` + пересобрать и применить (`nixos-rebuild switch`)
- `update-flake` — только обновить `flake.lock`, без пересборки

## Установка
- на готовой NixOS: `./install.sh` (хост vm/real определяется по hostname, можно задать аргументом)
- с установочного ISO: раскладить диск, положить свой `hardware-configuration.nix`, затем `./install.sh --iso`

> Статус: готов скелет флейка + VM-сессия (niri, sddm, fish, бар, локскрин, порталы, бинды). Tasks 5–7 — софт, темы, real-хост. Прогресс — чекбоксы в `docs/flake-vm-plan.md`.

## Ключевые решения
- Композитор: **niri**, бар: **ashell** (Rust/iced — уведомления+OSD+tray+panel из коробки; fallback-бара нет — правило «без клонов»)
- Нативный стек (Rust/C), **без flatpak**, без web-движков в системных компонентах
- NVIDIA: проприетарный драйвер (mkDriver 590.48.01, №51) + фикс VRAM-утечки niri (GLvIdHeapReuseRatio=0)
- SSD (nvme) = система + nix store с auto-gc; HDD (/storage) = VM, обои, Steam, медиа
- Shell: **fish full** (login + скрипты), zsh убран; Telegram: AyuGram
- Свитчер тем: matugen + stylix референс, свои палитры/обои-паки хоткеем
