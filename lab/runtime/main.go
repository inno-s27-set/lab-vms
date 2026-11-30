package main

import (
	"bufio"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"embed"
	"encoding/hex"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/signal"
	"strings"
	"sync/atomic"
	"time"

	unkernel "github.com/adrianliechti/go-unkernel"
)

//go:embed init/*
var initFiles embed.FS

// Keep the embedded kernel paired with the NixOS image's measured base initramfs.
const kernelSHA256 = "820bc1d4e6d38f09b4e258de42278f5e02d3bb4ab694961163f8dffc9e4e9f12"

func guestFiles(token string) (map[string][]byte, error) {
	files := map[string][]byte{"lab-token": []byte(token)}
	// newc extraction requires explicit parent directories. The pinned base
	// has /usr/local/bin but does not have /usr/local/sbin.
	for _, directory := range []string{"kw/", "kw/layer/", "kw/layer/usr/", "kw/layer/usr/local/", "kw/layer/usr/local/sbin/"} {
		files[directory] = nil
	}
	for source, destination := range map[string]string{
		"kw-init":             "kw/layer/usr/local/sbin/kw-init",
		"lab-session.sh":      "lab-session.sh",
		"lab-session.service": "lab-session.service",
	} {
		data, err := initFiles.ReadFile("init/" + source)
		if err != nil {
			return nil, err
		}
		files[destination] = data
	}
	return files, nil
}

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func control(instance []byte, token string, stopping *atomic.Bool, ready chan<- string) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		if subtle.ConstantTimeCompare([]byte(r.Header.Get("Authorization")), []byte("Bearer "+token)) != 1 {
			http.Error(w, "unauthorized", http.StatusUnauthorized)
			return
		}
		switch {
		case r.Method == "GET" && r.URL.Path == "/instance":
			w.Header().Set("Content-Type", "application/json")
			w.Write(instance)
		case r.Method == "POST" && r.URL.Path == "/ready":
			body, err := io.ReadAll(http.MaxBytesReader(w, r.Body, 1024))
			if err != nil || !strings.HasPrefix(strings.TrimSpace(string(body)), "ssh-ed25519 ") {
				http.Error(w, "invalid host key", http.StatusBadRequest)
				return
			}
			select {
			case ready <- strings.TrimSpace(string(body)):
			default:
			}
		case r.Method == "GET" && r.URL.Path == "/command":
			if stopping.Load() {
				io.WriteString(w, "poweroff")
			}
		default:
			http.NotFound(w, r)
		}
	})
}

func run() error {
	root := flag.String("root", "", "read-only NixOS root image")
	data := flag.String("data", "", "locked persistent data disk")
	cpus := flag.Int("cpus", 1, "number of guest CPUs")
	seed := flag.String("seed", "", "create a new disk from the embedded template, then exit")
	flag.Parse()
	if *cpus < 1 || *cpus > unkernel.MaxCPUs {
		return fmt.Errorf("CPU count must be between 1 and %d", unkernel.MaxCPUs)
	}
	if fmt.Sprintf("%x", sha256.Sum256(unkernel.Bundle)) != kernelSHA256 {
		return errors.New("embedded kernel differs from the lab pin")
	}
	if *seed != "" {
		file, err := os.OpenFile(*seed, os.O_RDWR|os.O_CREATE|os.O_EXCL, 0600)
		if err != nil {
			return err
		}
		defer file.Close()
		if err = file.Truncate(16 << 30); err != nil {
			return err
		}
		template, err := unkernel.Section(unkernel.Bundle, "unkernel.datadisk")
		if err != nil {
			return err
		}
		return unkernel.Seed(file, template)
	}
	if *root == "" || *data == "" {
		return errors.New("root and data are required")
	}
	// The Node parent owns the instance lock and refuses disk aliases before boot.
	// EOF requests normal shutdown if the parent goes away; a second interrupt
	// explicitly cancels the guest. The parent must wait for this process to exit.
	scanner := bufio.NewScanner(os.Stdin)
	if !scanner.Scan() {
		return errors.New("missing instance provisioning state")
	}
	instance := append([]byte(nil), scanner.Bytes()...)
	if !json.Valid(instance) {
		return errors.New("invalid provisioning JSON")
	}
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	var stopping atomic.Bool
	go func() {
		for scanner.Scan() {
			switch scanner.Text() {
			case "poweroff":
				stopping.Store(true)
			case "force":
				cancel()
			}
		}
		stopping.Store(true)
	}()
	signals := make(chan os.Signal, 2)
	signal.Notify(signals, os.Interrupt)
	defer signal.Stop(signals)
	go func() {
		for {
			select {
			case <-signals:
				// Windows may deliver the same console interrupt to the
				// parent and child. Only the parent's explicit "force"
				// command may turn a repeated request into cancellation.
				stopping.Store(true)
			case <-ctx.Done():
				return
			}
		}
	}()
	r, err := os.Open(*root)
	if err != nil {
		return err
	}
	defer r.Close()
	ri, err := r.Stat()
	if err != nil {
		return err
	}
	d, err := os.OpenFile(*data, os.O_RDWR, 0600)
	if err != nil {
		return err
	}
	defer d.Close()
	di, err := d.Stat()
	if err != nil {
		return err
	}
	if !di.Mode().IsRegular() || di.Size() != 16<<30 {
		return errors.New("unexpected data disk; left intact")
	}
	network, err := unkernel.NewNetwork(ctx)
	if err != nil {
		return err
	}
	defer network.Close()
	for host, guest := range map[string]uint16{"127.0.0.1:2222": 22, "127.0.0.1:8080": 80, "127.0.0.1:5080": 5080} {
		if err = network.Publish("tcp", host, guest); err != nil {
			return err
		}
	}
	tokenBytes := make([]byte, 32)
	if _, err = rand.Read(tokenBytes); err != nil {
		return err
	}
	token := hex.EncodeToString(tokenBytes)
	ready := make(chan string, 1)
	listener, err := network.Listen(17777)
	if err != nil {
		return err
	}
	server := &http.Server{Handler: control(instance, token, &stopping, ready), ReadHeaderTimeout: 10 * time.Second}
	defer server.Close()
	go server.Serve(listener)
	files, err := guestFiles(token)
	if err != nil {
		return err
	}
	go func() {
		select {
		case hostKey := <-ready:
			json.NewEncoder(os.Stdout).Encode(map[string]string{"event": "ready", "hostKey": hostKey})
		case <-ctx.Done():
		}
	}()
	err = unkernel.Run(ctx, unkernel.Config{
		Kernel: unkernel.Bundle, CPUs: *cpus, Console: os.Stderr, InitFiles: files, Network: network,
		Disks: []unkernel.Disk{{File: r, Size: ri.Size(), ReadOnly: true}, {File: d, Size: di.Size()}},
	})
	if err != nil {
		return err
	}
	if err = d.Sync(); err != nil {
		return err
	}
	return json.NewEncoder(os.Stdout).Encode(map[string]string{"event": "poweroff"})
}
