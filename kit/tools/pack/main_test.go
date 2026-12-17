package main

import (
	"archive/zip"
	"bytes"
	"io/fs"
	"os"
	"path/filepath"
	"testing"
)

func TestRuntimeAssets(t *testing.T) {
	dir, out := t.TempDir(), t.TempDir()
	for name, body := range map[string]string{
		"application.json":     `{"id":"demo","version":"1.0.0"}`,
		"ui/main.js":           "// private comment\nexport default function activate() {}",
		"ui/vendor/vendor.js":  "// third-party notice",
		"skills/demo/SKILL.md": "# Example",
	} {
		path := filepath.Join(dir, name)
		if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, []byte(body), 0600); err != nil {
			t.Fatal(err)
		}
	}
	if err := pack("demo", "amd64", dir, out); err != nil {
		t.Fatal(err)
	}
	archive, err := zip.OpenReader(filepath.Join(out, "demo@1.0.0-linux-amd64.zip"))
	if err != nil {
		t.Fatal(err)
	}
	defer archive.Close()
	for name, expected := range map[string]string{"ui/main.js": "export", "ui/vendor/vendor.js": "// third-party notice", "skills/demo/SKILL.md": "# Example"} {
		b, err := fs.ReadFile(&archive.Reader, "demo/"+name)
		if err != nil || !bytes.Contains(b, []byte(expected)) || bytes.Contains(b, []byte("private comment")) {
			t.Fatal(name, err)
		}
	}
}
