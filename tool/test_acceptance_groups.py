import unittest

from acceptance_groups import affected_groups


class AcceptanceGroupsTest(unittest.TestCase):
    def test_selects_scenarios_for_changed_contracts(self):
        for path, groups in {
            'lib/ui/tree_minimap.dart': [],
            'installer/README.md': [],
            'pubspec.yaml': [],
            'pubspec.lock': ['engine', 'migration', 'installer', 'localization'],
            'packages/pob2_engine_api/lib/pob2/v1/session.pb.dart': ['engine'],
            'lib/data/pob_build_document.dart': ['engine'],
            'lib/data/pob_build_library.dart': ['migration'],
            'lib/data/pob_engine_bindings.dart': ['engine', 'migration'],
            'tool/launcher.dart': ['installer'],
            'windows/runner/flutter_window.cpp': ['engine', 'installer'],
            'tool/engine-release.txt': ['engine', 'installer'],
            'tool/check_installer.py': ['migration', 'installer'],
            'tool/check_native_xml.py': ['dialogs'],
            'lib/l10n/arb/app_ru.arb': ['localization'],
            'integration_test/item_names_test.dart': ['localization'],
            '.github/actions/setup-desktop/action.yml': ['engine', 'migration', 'installer', 'localization'],
        }.items():
            with self.subTest(path=path):
                self.assertEqual(affected_groups([path]), groups)

    def test_combines_groups_without_duplicates(self):
        paths = ['tool/check_native_xml.py', 'tool/engine-release.txt', 'tool/components-lock.json']
        self.assertEqual(affected_groups(paths), ['engine', 'migration', 'installer'])

    def test_runs_dialogs_alongside_installer_changes(self):
        paths = ['tool/check_native_xml.py', 'tool/launcher.dart']
        self.assertEqual(affected_groups(paths), ['installer', 'dialogs'])
