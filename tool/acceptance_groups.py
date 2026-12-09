"""Выбрать сквозные проверки по изменённым файлам PoB II."""

from fnmatch import fnmatchcase
import os
import sys


SHARED = (
    '.github/workflows/ci.yml', '.github/workflows/acceptance.yml',
    '.github/actions/*', 'tool/acceptance_groups.py', 'pubspec.lock',
)

GROUPS = {
    'engine': (
        'tool/engine-release.txt', 'packages/pob2_engine_api/*',
        'lib/data/engine_*.dart', 'lib/data/bundled_engine.dart', 'lib/data/session_repository.dart',
        'lib/data/mcp_editor_gateway.dart', 'lib/data/pob_engine_bindings.dart', 'lib/data/pob_build_document.dart',
        'lib/data/pob_progression_loadout.dart', 'lib/data/workbench_client.dart', 'lib/data/pob_window_repository.dart',
        'lib/data/xml_file_service.dart', 'windows/runner/flutter_window.*', 'linux/runner/my_application.*',
        'lib/domain/engine_session.dart', 'lib/domain/build_report.dart', 'lib/ui/engine_*.dart',
        'lib/ui/mcp_*.dart', 'lib/main.dart', 'tool/smoke.dart',
        'tool/check_mcp_lifecycle.py', 'test/engine_session_process_test.dart',
        'integration_test/engine_session_desktop_test.dart', 'integration_test/fixtures/*',
    ),
    'migration': (
        'tool/components-lock.json', 'tool/prepare_legacy_profile.dart', 'tool/check_profile.py',
        'tool/check_installer.py', 'test/support/legacy/*', 'integration_test/profile_cleanup_test.dart',
        'lib/data/*profile*.dart', 'lib/data/*library*.dart', 'lib/data/component_*.dart',
        'lib/data/installation_store.dart', 'lib/data/managed_installation.dart', 'lib/data/text_draft_store.dart',
        'lib/data/pob_build_locations.dart', 'lib/data/pob_engine_bindings.dart', 'tool/fixtures/hold_profile.dart',
    ),
    'installer': (
        'installer/*', 'windows/*', 'linux/*', 'macos/*', 'tool/engine-release.txt',
        'tool/release.py', 'tool/launcher.dart', 'tool/check_launcher.py', 'tool/check_installer.py',
        'tool/check_windows_engine.py', 'tool/check_window_state.py', 'tool/fixtures/*candidate.dart',
        'lib/data/app_installer.dart', 'lib/data/app_release_service.dart', 'lib/data/launcher_versions.dart',
        'lib/data/bundled_engine.dart',
    ),
    'localization': (
        'lib/l10n/*', 'lib/domain/game_dictionary.dart', 'lib/data/game_dictionary_repository.dart',
        'lib/data/game_locale_catalog.dart', 'lib/data/language_preferences.dart', 'lib/ui/language_*.dart',
        'tool/localize_ui.py', 'tool/check_languages.dart', 'l10n.yaml',
        'test/language_test.dart', 'test/game_dictionary_test.dart', 'integration_test/item_names_test.dart',
    ),
}


def affected_groups(paths):
    paths = [path for path in paths if not path.endswith('.md')]
    groups = [
        group for group, patterns in GROUPS.items()
        if any(fnmatchcase(path, pattern) for path in paths for pattern in (*SHARED, *patterns))
    ]
    if 'engine' not in groups and 'tool/check_native_xml.py' in paths:
        groups.append('dialogs')
    return groups


if __name__ == '__main__':
    paths = os.fsdecode(sys.stdin.buffer.read()).split('\0')
    print(' '.join(affected_groups(paths)))
