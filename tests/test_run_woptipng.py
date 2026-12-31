import pathlib
import subprocess
import sys
import tempfile
import unittest


RUNNER = pathlib.Path(__file__).resolve().parents[1] / "run-woptipng.py"


class WorkerOutputTest(unittest.TestCase):
    def test_worker_output_cannot_corrupt_parent_summary(self):
        with tempfile.TemporaryDirectory() as directory:
            script = pathlib.Path(directory) / "optimizer.py"
            script.write_text(
                "import os\n"
                "import sys\n"
                "pid = os.fork()\n"
                "if pid == 0:\n"
                "    print('imagemagick ', end='', flush=True)\n"
                "    os._exit(0)\n"
                "os.waitpid(pid, 0)\n"
                "print('Nothing optimized')\n"
                "print('arguments:', *sys.argv[1:])\n"
            )
            result = subprocess.run(
                [sys.executable, "-u", str(RUNNER), str(script), "-d", "path"],
                capture_output=True,
                text=True,
                check=True,
            )
            self.assertEqual(result.stdout, "Nothing optimized\narguments: -d path\n")
            self.assertEqual(result.stderr, "imagemagick ")

    def test_worker_message_cannot_imitate_a_success_summary(self):
        with tempfile.TemporaryDirectory() as directory:
            script = pathlib.Path(directory) / "optimizer.py"
            script.write_text(
                "import os\n"
                "pid = os.fork()\n"
                "if pid == 0:\n"
                "    print('Nothing optimized', flush=True)\n"
                "    os._exit(0)\n"
                "os.waitpid(pid, 0)\n"
                "print('1 of 1 files optimized')\n"
            )
            result = subprocess.run(
                [sys.executable, "-u", str(RUNNER), str(script)],
                capture_output=True,
                text=True,
                check=True,
            )
            self.assertEqual(result.stdout, "1 of 1 files optimized\n")
            self.assertEqual(result.stderr, "Nothing optimized\n")

    def test_optimizer_error_is_propagated(self):
        with tempfile.TemporaryDirectory() as directory:
            script = pathlib.Path(directory) / "optimizer.py"
            script.write_text("import sys\nprint('failed', file=sys.stderr)\nsys.exit(2)\n")
            result = subprocess.run(
                [sys.executable, "-u", str(RUNNER), str(script)],
                capture_output=True,
                text=True,
            )
            self.assertEqual(result.returncode, 2)
            self.assertEqual(result.stderr, "failed\n")


if __name__ == "__main__":
    unittest.main()
