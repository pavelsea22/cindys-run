extends GutHookScript
## Runs once before all tests: points GameSettings at a throwaway file, so tests never read
## or overwrite the settings saved on the developer's machine.

const TEST_SETTINGS := "user://test_settings.cfg"


func run() -> void:
	DirAccess.remove_absolute(TEST_SETTINGS)
	GameSettings.reset(TEST_SETTINGS)
