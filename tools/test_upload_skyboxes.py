import os, tempfile, unittest
from unittest import mock
import upload_skyboxes as up

class UploadOnce(unittest.TestCase):
    def test_second_run_uploads_nothing(self):
        with tempfile.TemporaryDirectory() as tmp:
            old = os.getcwd(); os.chdir(tmp)
            try:
                os.makedirs("assets/skyboxes")
                open("assets/skyboxes/Meadow_Ft.png", "wb").write(b"png")
                with mock.patch.multiple(up, creator=mock.DEFAULT, start_upload=mock.DEFAULT,
                                         finish_upload=mock.DEFAULT, image_id=mock.DEFAULT) as m:
                    m["start_upload"].return_value = "operations/1"
                    m["finish_upload"].return_value = "11"
                    m["image_id"].return_value = "22"
                    up.main(); up.main()
                    self.assertEqual(m["start_upload"].call_count, 1)
                self.assertIn('Meadow = { Ft = "22" }', open(up.OUT).read())
            finally:
                os.chdir(old)

if __name__ == "__main__":
    unittest.main()
