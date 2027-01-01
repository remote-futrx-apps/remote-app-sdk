// Built under backend/cmd in a disposable copy of the SDK's pinned Core.
// Only the temporary store is writable here. No server, signing key or upload API.
package main

import (
	"archive/zip"
	"bytes"
	"crypto/rand"
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"io/fs"
	"log"
	"os"
	"path/filepath"
	"runtime"
	"strings"

	"github.com/futrx-com/remote.futrx.com/internal/modules/applications"
	"github.com/futrx-com/remote.futrx.com/internal/modules/applications/service"
)

func main() {
	log.SetFlags(0)
	if err := run(); err != nil {
		log.Fatal(err)
	}
}

func run() error {
	if len(os.Args) != 2 && len(os.Args) != 3 {
		return fmt.Errorf("expected an application ID and optional preview directory")
	}
	id := os.Args[1]
	if !applications.ValidApplicationID(id) {
		return fmt.Errorf("invalid application ID")
	}
	data, err := os.MkdirTemp("", "app-preview-store-*")
	if err != nil {
		return err
	}
	defer os.RemoveAll(data)
	catalog, err := service.OpenCatalog(service.EmbeddedCatalog(), data)
	if err != nil {
		return err
	}
	if len(os.Args) == 2 {
		app, ok := catalog.Get(id)
		if !ok {
			return fmt.Errorf("missing embedded preview")
		}
		fmt.Printf("Verified preview %s %s (%s/%s)\n", id, app.Version, runtime.GOOS, runtime.GOARCH)
		return nil
	}
	dir := os.Args[2]
	tree := os.DirFS(dir)
	var buf bytes.Buffer
	writer := zip.NewWriter(&buf)
	release := applications.BinaryRelease{Target: runtime.GOOS + "/" + runtime.GOARCH}
	err = fs.WalkDir(tree, ".", func(name string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() || name == "application.json" {
			return nil
		}
		if !d.Type().IsRegular() {
			return fmt.Errorf("unexpected file %s", name)
		}
		if name == "bin/host" {
			release.Host = true
		}
		if name == applications.FutrxAppBinary {
			release.FutrxApp = true
		}
		if cmd, ok := strings.CutPrefix(name, "bin/container/"); ok {
			release.Commands = append(release.Commands, cmd)
		}
		content, err := fs.ReadFile(tree, name)
		if err != nil {
			return err
		}
		return add(writer, id+"/"+name, content)
	})
	if err != nil {
		return err
	}
	if !release.Host && !release.FutrxApp && len(release.Commands) == 0 {
		return fmt.Errorf("Remote requires a compiled host backend, container command or FutrX app for a server preview")
	}
	raw, err := fs.ReadFile(tree, "application.json")
	if err != nil {
		return err
	}
	var fields map[string]json.RawMessage
	if err = json.Unmarshal(raw, &fields); err != nil {
		return err
	}
	var version string
	if err = json.Unmarshal(fields["version"], &version); err != nil || version == "" {
		return fmt.Errorf("invalid version")
	}
	// A new installation version for every push, even for script-only edits.
	// Never change the publisher's manifest or consume a release version.
	version = fmt.Sprintf("%.47s-dev.%s", version, rand.Text()[:12])
	fields["version"], err = json.Marshal(version)
	if err != nil {
		return err
	}
	raw, err = json.Marshal(fields)
	if err != nil {
		return err
	}
	if err = add(writer, id+"/application.json", raw); err != nil {
		return err
	}
	if err = writer.Close(); err != nil {
		return err
	}
	release.Size = int64(buf.Len())
	_, err = catalog.AddPackage(applications.PackageUpload{
		ReleaseID: id, ReleaseVersion: version, Filename: id + ".zip", Binary: &release,
		ExpectedSHA256: fmt.Sprintf("%x", sha256.Sum256(buf.Bytes())), Archive: &buf,
	})
	if err != nil {
		return err
	}
	if _, ok := catalog.Get(id); !ok {
		return fmt.Errorf("preview did not load")
	}
	// Only the admitted files are embedded. The metadata store stays temporary.
	return os.CopyFS(filepath.Join("..", "applications", id), os.DirFS(filepath.Join(data, applications.PackageStoreDir, applications.PackageApplicationsDir, id)))
}

func add(w *zip.Writer, name string, content []byte) error {
	f, err := w.Create(name)
	if err != nil {
		return err
	}
	_, err = f.Write(content)
	return err
}
