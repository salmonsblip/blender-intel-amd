# Blender 5.3.1 Intel AMD · экспериментальная сборка

Ветка main запускает сборку при изменении файлов intel53 или .github/workflows/intel53.yml. Для ручного запуска откройте [Actions](https://github.com/salmonsblip/blender-intel-amd/actions/workflows/intel53.yml) и выберите Run workflow. Установщик в разделе Actions → Artifacts появляется после проверки запуска Blender и целостности образа.

Целевая ОС macOS 13+, архитектура x86_64. Используются [исходники 5.3.1](https://github.com/blender/blender/tree/6dba84d904e6d8ed72ba6c96396bd0417bf821b5), изменения из amd.patch и [библиотеки Intel 5.2 и адаптированные патчи lastowl](https://github.com/lastowl/intel-blender-5). Совместимость этих библиотек с 5.3.1 экспериментальная. Отключены Jolt, KTX, OpenTimelineIO, USD, Hydra и OSL. Для AMD отключены MetalRT, Light Tree и Shadow Caustics. Требуются Mac2 и argument buffers Tier 2. Сборка без подписи Developer ID и нотарификации.

На раннере нет подтверждённой Radeon. Успешная сборка не гарантирует работу GPU. Скопируйте Blender.app из образа в отдельную папку, сохранив установленный Blender. В каталоге распакованного артефакта выполните команду с фактическим путём приложения.

```bash
bash verify.command "/путь/к/Blender.app"
```

Тест сравнивает два рендера куба и проверяет подтверждение от Metal. Для второй Radeon используйте AMD_INDEX=1. Логи и изображения сохраняются в logs. Настройки пользователя не меняются.
