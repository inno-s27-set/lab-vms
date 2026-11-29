package main

import (
	"bytes"
	"context"
	"flag"
	"fmt"
	"io"
	"io/fs"
	"os"
	"os/signal"
	"path/filepath"
	"strings"
	"time"

	unkernel "github.com/adrianliechti/go-unkernel"
)

type console struct {
	start   time.Time
	line    []byte
	markers map[string]float64
}

func (c *console) Write(p []byte) (int, error) {
	n, err := os.Stdout.Write(p)
	c.line = append(c.line, p...)
	for {
		i := bytes.IndexByte(c.line, '\n')
		if i < 0 {
			break
		}
		line := string(c.line[:i])
		c.line = c.line[i+1:]
		for _, marker := range []string{"GO-PROBE-READY", "GO-PROBE-STACK-OK", "GO-PROBE-DONE", "GO-PROBE-FAILED"} {
			if strings.Contains(line, marker) {
				if _, ok := c.markers[marker]; !ok {
					c.markers[marker] = time.Since(c.start).Seconds()
				}
			}
		}
	}
	return n, err
}

var _ io.Writer = (*console)(nil)

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run() error {
	root := flag.String("root", "", "read-only root image")
	data := flag.String("data", "", "dedicated experiment data disk")
	init := flag.String("init", "", "extra initramfs files")
	limit := flag.Duration("timeout", 10*time.Minute, "maximum run duration; cancellation is not clean shutdown")
	publish := flag.Bool("publish", false, "publish SSH/HTTP/OpenObserve on host loopback 2222/8080/5080")
	flag.Parse()
	if *root == "" || *data == "" || *init == "" {
		return fmt.Errorf("root, data and init are required")
	}
	lockPath := filepath.Join(filepath.Dir(*data), "running.lock")
	lock, err := os.OpenFile(lockPath, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0600)
	if err != nil {
		return err
	}
	defer func() { lock.Close(); os.Remove(lockPath) }()
	const ownership = "go-unkernel experiment v1\n"
	if info, err := os.Lstat(*data); err == nil {
		if !info.Mode().IsRegular() {
			return fmt.Errorf("data disk must be a regular file")
		}
		marker, err := os.ReadFile(*data + ".go-probe")
		if err != nil || string(marker) != ownership {
			return fmt.Errorf("refusing a disk not created by this experiment")
		}
	} else if !os.IsNotExist(err) {
		return err
	}
	files := map[string][]byte{}
	err = filepath.WalkDir(*init, func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		name, err := filepath.Rel(*init, path)
		if err != nil || name == "." {
			return err
		}
		if entry.IsDir() {
			files[filepath.ToSlash(name)+"/"] = nil
			return nil
		}
		if !entry.Type().IsRegular() {
			return fmt.Errorf("not a regular file: %s", path)
		}
		files[filepath.ToSlash(name)], err = os.ReadFile(path)
		return err
	})
	if err != nil {
		return err
	}
	r, err := os.Open(*root)
	if err != nil {
		return err
	}
	defer r.Close()
	ri, err := r.Stat()
	if err != nil {
		return err
	}
	d, err := os.OpenFile(*data, os.O_RDWR|os.O_CREATE|os.O_EXCL, 0600)
	if os.IsExist(err) {
		d, err = os.OpenFile(*data, os.O_RDWR, 0600)
	} else if err == nil {
		var marker *os.File
		marker, err = os.OpenFile(*data+".go-probe", os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0600)
		if err == nil {
			_, err = marker.WriteString(ownership)
			marker.Close()
		}
		if err == nil {
			err = d.Truncate(16 << 30)
		}
		if err == nil {
			var seed []byte
			seed, err = unkernel.Section(unkernel.Bundle, "unkernel.datadisk")
			if err == nil {
				err = unkernel.Seed(d, seed)
			}
		}
	}
	if err != nil {
		if d != nil {
			d.Close()
		}
		return err
	}
	defer d.Close()
	di, err := d.Stat()
	if err != nil {
		return err
	}
	if di.Size() != 16<<30 {
		return fmt.Errorf("unexpected data disk size; left intact")
	}
	parent, stop := signal.NotifyContext(context.Background(), os.Interrupt)
	defer stop()
	ctx, cancel := context.WithTimeout(parent, *limit)
	defer cancel()
	net, err := unkernel.NewNetwork(ctx)
	if err != nil {
		return err
	}
	defer net.Close()
	if *publish {
		for host, guest := range map[string]uint16{"127.0.0.1:2222": 22, "127.0.0.1:8080": 80, "127.0.0.1:5080": 5080} {
			if err := net.Publish("tcp", host, guest); err != nil {
				return err
			}
		}
	}
	start := time.Now()
	output := &console{start: start, markers: map[string]float64{}}
	err = unkernel.Run(ctx, unkernel.Config{
		Kernel: unkernel.Bundle, Console: output, InitFiles: files, Network: net,
		Disks: []unkernel.Disk{{File: r, Size: ri.Size(), ReadOnly: true}, {File: d, Size: di.Size()}},
	})
	fmt.Printf("GO-PROBE returned elapsed=%.3fs error=%v\n", time.Since(start).Seconds(), err)
	fmt.Printf("GO-PROBE markers=%v\n", output.markers)
	if err == nil {
		if _, failed := output.markers["GO-PROBE-FAILED"]; failed {
			return fmt.Errorf("guest probe failed before clean poweroff")
		}
		for _, marker := range []string{"GO-PROBE-READY", "GO-PROBE-STACK-OK", "GO-PROBE-DONE"} {
			if _, ok := output.markers[marker]; !ok {
				return fmt.Errorf("missing guest assertion %s", marker)
			}
		}
	}
	return err
}
