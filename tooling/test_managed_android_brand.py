from pathlib import Path
import runpy
import unittest


brand_inputs = runpy.run_path(str(Path(__file__).with_name("build-managed-android.py")))["brand_inputs"]


class ManagedAndroidBrandTests(unittest.TestCase):
    def brand(self, project_id):
        return brand_inputs({
            "schema": "agent-mobile-build-v1",
            "projectId": project_id,
            "appName": "Demo",
            "clientApiUrl": "https://example.test/api/",
            "themeColor": "#123456",
        })

    def test_project_identity_is_preserved_for_managed_requests_and_updates(self):
        values = self.brand("test_brand")
        self.assertEqual(values["AGENT_PROJECT_ID"], "test_brand")
        self.assertEqual(
            values["AGENT_UPDATE_FEED"],
            "https://example.test/api/client/android-download/test_brand/update.json",
        )

    def test_application_ids_are_distinct_and_legacy_ids_are_stable(self):
        values = [self.brand(project)["AGENT_ANDROID_APPLICATION_ID"]
                  for project in ("test-brand-demo", "test_brand-demo", "test-brand_demo")]
        self.assertEqual(values[0], "cn.mengyunet.agent.mobile.p_test_brand_demo")
        self.assertEqual(len(set(values)), len(values))
        for value in values:
            self.assertRegex(value, r"^[a-z][a-z0-9_]*(?:\.[a-z][a-z0-9_]*)+$")

    def test_registered_application_id_is_used_without_changing_the_project_id(self):
        application_id = "cn.mengyunet.agent.mobile.managed.p_" + "a" * 64
        config = {
            "schema": "agent-mobile-build-v1",
            "projectId": "test_brand",
            "applicationId": application_id,
            "appName": "Demo",
            "clientApiUrl": "https://example.test/api/",
            "themeColor": "#123456",
        }
        values = brand_inputs(config)
        self.assertEqual(values["AGENT_ANDROID_APPLICATION_ID"], application_id)
        self.assertEqual(values["AGENT_PROJECT_ID"], "test_brand")
        with self.assertRaisesRegex(ValueError, "Invalid managed Android application ID"):
            brand_inputs({**config, "applicationId": "other.publisher.app"})

    def test_path_segments_and_untrusted_slug_formats_still_fail(self):
        for value in ("../test_brand", "a/b", "a\b", "%2e%2e", "A_B", "_test", "x" * 64):
            with self.subTest(value=value), self.assertRaisesRegex(ValueError, "Invalid project ID"):
                self.brand(value)


if __name__ == "__main__":
    unittest.main()
