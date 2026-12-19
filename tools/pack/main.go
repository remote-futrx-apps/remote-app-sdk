// Command pack writes an unsigned, single-platform ZIP from the SDK's staged runtime files.
package main

import (
	"archive/zip"
	"encoding/json"
	"fmt"
	"io/fs"
	"log"
	"os"
	"path/filepath"
	"regexp"
	"strings"

	"github.com/evanw/esbuild/pkg/api"
)

func main() {
	if len(os.Args) != 5 {
		log.Fatal("use tools/build")
	}
	if err := pack(os.Args[1], os.Args[2], os.Args[3], os.Args[4]); err != nil {
		log.Fatal(err)
	}
}

func pack(id, arch, dir, out string) error {
	data, err := os.ReadFile(filepath.Join(dir, "application.json"))
	if err != nil {
		return err
	}
	var manifest struct{ ID, Version string }
	if json.Unmarshal(data, &manifest) != nil || manifest.ID != id || !regexp.MustCompile("^[a-z0-9][a-z0-9-]{0,63}$").MatchString(id) || !regexp.MustCompile("^[0-9A-Za-z._-]{1,64}$").MatchString(manifest.Version) || (arch != "amd64" && arch != "arm64") {
		return fmt.Errorf("invalid application identity or platform")
	}
	f, err := os.CreateTemp(out, ".build-*")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	defer f.Close()
	w := zip.NewWriter(f)
	total, count := 0, 0
	tree := os.DirFS(dir)
	err = fs.WalkDir(tree, ".", func(name string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() {
			return nil
		}
		if !d.Type().IsRegular() {
			return fmt.Errorf("unexpected file %s", name)
		}
		content, err := fs.ReadFile(tree, name)
		if err != nil {
			return err
		}
		// Keep module URLs and third-party code intact.
		if strings.HasPrefix(name, "ui/") && !strings.HasPrefix(name, "ui/vendor/") {
			if loader, ok := map[string]api.Loader{".js": api.LoaderJS, ".mjs": api.LoaderJS, ".css": api.LoaderCSS}[filepath.Ext(name)]; ok {
				result := api.Transform(string(content), api.TransformOptions{Loader: loader, Sourcefile: name, LegalComments: api.LegalCommentsInline, MinifyWhitespace: true, MinifySyntax: true, MinifyIdentifiers: true})
				if len(result.Errors) > 0 {
					return fmt.Errorf("%s: %s", name, result.Errors[0].Text)
				}
				content = result.Code
			}
		}
		count++
		total += len(content)
		if count > 8192 || total > 192<<20 {
			return fmt.Errorf("package exceeds Remote extraction limits")
		}
		h := &zip.FileHeader{Name: id + "/" + name, Method: zip.Deflate, ModifiedDate: 33}
		h.SetMode(0644)
		if strings.HasPrefix(name, "bin/") {
			h.SetMode(0755)
		}
		file, err := w.CreateHeader(h)
		if err != nil {
			return err
		}
		_, err = file.Write(content)
		return err
	})
	if err != nil {
		return err
	}
	if err = w.Close(); err != nil {
		return err
	}
	info, err := f.Stat()
	if err != nil {
		return err
	}
	if info.Size() > 64<<20 {
		return fmt.Errorf("ZIP exceeds 64 MiB")
	}
	if err = f.Close(); err != nil {
		return err
	}
	name := filepath.Join(out, id+"@"+manifest.Version+"-linux-"+arch+".zip")
	if err = os.Rename(f.Name(), name); err != nil {
		return err
	}
	fmt.Println(name)
	return nil
}
